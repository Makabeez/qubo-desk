#!/usr/bin/env bash
# One-command rebuild after a QMS testnet reset (chain state wiped, same chain id 19480):
#   preflight → deploy+verify QuboMarket → post examples/job-1.json → 2 independent solvers → settle → book → README table.
#
#   ./scripts/redeploy.sh              # full run
#   FEE=0.2 ./scripts/redeploy.sh      # cheaper job (default 1 QMS)
#   SKIP_SOLVERS=1 ./scripts/redeploy.sh   # you start the solver bots yourself (no pm2)
#
# Needs in .env: PRIVATE_KEY (client burner). Needs .env.solver1 / .env.solver2 (python -m qubodesk.wallets new solverN).
# A reset zeroes every balance: fund client + solvers from the faucet first — the script stops and tells you if they're empty.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.foundry/bin:$HOME/.cargo/bin:$PATH"; hash -r

PY=${PY:-$( [ -x .venv/bin/python ] && echo .venv/bin/python || echo python3 )}
FEE=${FEE:-1}
JOB=${JOB:-examples/job-1.json}
MIN_CLIENT=${MIN_CLIENT:-3}     # QMS: fee + deploy gas + settle gas headroom
MIN_SOLVER=${MIN_SOLVER:-0.5}
LOG=redeploy-$(date +%Y%m%d-%H%M).log
exec > >(tee -a "$LOG") 2>&1

command -v cast >/dev/null || { echo "Foundry not found — curl -L https://foundry.paradigm.xyz | bash && foundryup"; exit 1; }
[ -f .env ] || { echo "no .env"; exit 1; }
[ -f "$JOB" ] || { echo "$JOB missing"; exit 1; }
set -a; source <(tr -d '\r' < .env); set +a
RPC=${QMS_RPC:-https://rpc.testnet.qms.finance}

echo "── 1/6 preflight"
CHAIN=$(cast chain-id --rpc-url "$RPC"); HEAD=$(cast block-number --rpc-url "$RPC")
[ "$CHAIN" = "19480" ] || { echo "chain id $CHAIN ≠ 19480 — wrong RPC or new network id"; exit 1; }
echo "chain $CHAIN, head #$HEAD"
if [ -n "${MARKET_ADDRESS:-}" ] && [ "$MARKET_ADDRESS" != "0x..." ]; then
  if [ "$(cast code "$MARKET_ADDRESS" --rpc-url "$RPC" 2>/dev/null || echo 0x)" != "0x" ]; then
    echo "old market $MARKET_ADDRESS still has code → chain NOT reset. Nothing to redeploy (use --force in deploy_qms.sh if you really want a new one)."; exit 1
  fi
  echo "old market $MARKET_ADDRESS has no code → reset confirmed"
fi

addr_of() { cast wallet address --private-key "$(tr -d '\r' < "$1" | awk -F= '/^PRIVATE_KEY=/{print $2}')"; }
check_bal() {  # name address min
  local b; b=$(cast balance --ether "$2" --rpc-url "$RPC")
  echo "  $1 $2  $b QMS"
  awk -v b="$b" -v m="$3" 'BEGIN{exit !(b+0>=m+0)}' || { echo "  ✗ $1 needs ≥ $3 QMS — claim at https://faucet.testnet.qms.finance then re-run"; NEED=1; }
}
NEED=0
CLIENT=$(cast wallet address --private-key "$PRIVATE_KEY")
check_bal client "$CLIENT" "$MIN_CLIENT"
if [ "${SKIP_SOLVERS:-0}" != "1" ]; then
  for n in 1 2; do
    [ -f ".env.solver$n" ] || { echo "missing .env.solver$n — python -m qubodesk.wallets new solver$n"; exit 1; }
    check_bal "solver$n" "$(addr_of .env.solver$n)" "$MIN_SOLVER"
  done
fi
[ "$NEED" = 0 ] || exit 2

echo "── 2/6 deploy + verify"
./scripts/deploy_qms.sh --force | tee deploy.out
TX_DEPLOY=$(awk '/^tx:/{print $2}' deploy.out | sed 's#.*/tx/##'); rm -f deploy.out
set -a; source <(tr -d '\r' < .env); set +a   # pick up new MARKET_ADDRESS / MARKET_DEPLOY_BLOCK
echo "market $MARKET_ADDRESS from block $MARKET_DEPLOY_BLOCK"

echo "── 3/6 post job"
POST=$("$PY" -m qubodesk post "$JOB" --fee "$FEE" --commit-blocks 40 --reveal-blocks 30 --accept beat-baseline)
echo "$POST"
JID=$(echo "$POST" | sed -n 's/^job \([0-9]*\) posted.*/\1/p')
TX_POST=$(echo "$POST" | sed -n 's#^tx .*/tx/\(0x[0-9a-fA-F]*\).*#\1#p')
[ -n "$JID" ] || { echo "could not parse job id"; exit 1; }

echo "── 4/6 solvers"
if [ "${SKIP_SOLVERS:-0}" != "1" ]; then
  command -v pm2 >/dev/null || { echo "pm2 missing — run the bots yourself and re-run with SKIP_SOLVERS=1"; exit 1; }
  pm2 delete qubodesk-solver >/dev/null 2>&1 || true            # client must not solve its own job
  # restart so bots drop stale state from the old chain
  rm -f solver1-state.json solver2-state.json solver-state.json
  pm2 delete qubodesk-solver-1 qubodesk-solver-2 >/dev/null 2>&1 || true
  pm2 start ecosystem.config.js --only qubodesk-solver-1,qubodesk-solver-2 >/dev/null && pm2 save >/dev/null
  echo "solver-1 + solver-2 running under pm2 (logs: pm2 logs qubodesk-solver-1)"
else
  echo "SKIP_SOLVERS=1 — start your own bots now"
fi

echo "── 5/6 wait for reveal window to close"
"$PY" - "$JID" <<'PY'
import sys, time
from qubodesk.chain import Chain
jid = int(sys.argv[1]); c = Chain()
while True:
    j = c.job(jid); head = c.head()
    left = j["revealEnd"] - head
    best = "-" if int(j["bestSolver"], 16) == 0 else f"E={j['bestEnergy']}"
    print(f"  head #{head}, reveal ends #{j['revealEnd']} ({max(left,0)} blocks), best {best}", flush=True)
    if head > j["revealEnd"] + c.confirmations: break
    time.sleep(20)
PY

echo "── 6/6 settle + book"
# Settling is tolerant on purpose: the public RPC load-balances over nodes that can lag a few blocks, and the solver
# bots may settle first (anyone can). So: retry on NotSettleable, and if the job is already settled, report that tx.
SET=$("$PY" - "$JID" <<'PY'
import sys, time
from qubodesk.chain import Chain
jid = int(sys.argv[1]); c = Chain()

def settled_tx():
    after = c.job(jid)["revealEnd"] + 1  # a settle can only land after the reveal window
    ev = c.chunked_logs(c.market.events.Settled(), after, c.head(), {"jobId": jid})
    return ev[-1] if ev else None

for attempt in range(12):
    if c.job(jid)["settled"]:
        ev = settled_tx()
        print(f"job {jid} already settled (by a solver bot or an earlier try): winner {ev.args.winner if ev else '?'} E={ev.args.energy if ev else '?'}")
        if ev: print(f"tx {c.tx_url(ev.transactionHash)}")
        break
    try:
        rcpt = c.send(c.market.functions.settle(jid))
        ev = c.market.events.Settled().process_receipt(rcpt)[0].args
        print(f"job {jid} settled -> winner {ev.winner} E={ev.energy} payout {ev.payout}")
        print(f"tx {c.tx_url(rcpt.transactionHash)}")
        break
    except Exception as e:  # NotSettleable (0xb2f71223) on a lagging node: wait and retry
        print(f"  settle attempt {attempt + 1} failed ({str(e)[:60]}); head #{c.head()}, retrying in 15s", flush=True)
        time.sleep(15)
else:
    sys.exit("could not settle after 12 tries")
PY
); echo "$SET"
TX_SETTLE=$(echo "$SET" | sed -n 's#^tx .*/tx/\(0x[0-9a-fA-F]*\).*#\1#p')
"$PY" -m qubodesk book "$JID" "$JOB" --out book-redeploy.json
[ "${SKIP_SOLVERS:-0}" = "1" ] || pm2 stop qubodesk-solver-1 qubodesk-solver-2 >/dev/null 2>&1 || true

X=https://testnet.qmsscan.io
cat <<TABLE

════ paste into README ════
New testnet (post-reset) — market [\`$MARKET_ADDRESS\`]($X/address/$MARKET_ADDRESS), deploy [tx]($X/tx/$TX_DEPLOY)
| Job $JID | post tx | settle tx |
|---|---|---|
| ${JOB##*/} (fee $FEE QMS) | [${TX_POST:0:10}…]($X/tx/$TX_POST) | [${TX_SETTLE:0:10}…]($X/tx/$TX_SETTLE) |
Also update: badge address in the README header, MARKET_ADDRESS in docs, ecosystem.config.js is unchanged.
════════════════════════════
log: $LOG
TABLE
