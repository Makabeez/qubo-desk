<div align="center">

<img src="assets/banner.svg" alt="QuboDesk" width="100%"/>

**A reference trading client for the QMS useful-work marketplace — post a portfolio problem, let PoUW solvers compete, verify the winner on-chain.**

[![Live](https://img.shields.io/badge/Live_site-qubo--desk--site.vercel.app-6ee7f9?style=for-the-badge)](https://qubo-desk-site.vercel.app)
[![Contract](https://img.shields.io/badge/QMS_Testnet-contract_verified-6ee7f9?style=for-the-badge)](https://testnet.qmsscan.io/address/0xC86ce1f0193942Bd32854077B2a58A1B03eD948C)
[![Jobs](https://img.shields.io/badge/Jobs-4_settled_on--chain-7c6cf0?style=for-the-badge)](https://testnet.qmsscan.io/address/0xC86ce1f0193942Bd32854077B2a58A1B03eD948C)
[![Built on QMS](https://img.shields.io/badge/Built_on-QMS_Network-7c6cf0?style=for-the-badge)](https://qms.finance)
[![License](https://img.shields.io/badge/License-MIT-b9a7ff?style=for-the-badge)](LICENSE)

![Solidity](https://img.shields.io/badge/Solidity-0.8.30-363636?style=flat-square&logo=solidity)
![Foundry](https://img.shields.io/badge/Foundry-forge_|_anvil-orange?style=flat-square)
![Rust](https://img.shields.io/badge/Rust-zero--dep_solver-b7410e?style=flat-square&logo=rust)
![Python](https://img.shields.io/badge/Python-web3.py-3776ab?style=flat-square&logo=python)
![Chain](https://img.shields.io/badge/chain_id-19480-2a2150?style=flat-square)

</div>

> QMS v1 (Testnet 2) mines blocks by solving *randomly generated* QUBO instances. The client-facing half of the design — clients posting real problems, locking a fee, getting ranked solutions back — is scheduled for QMS v2. QuboDesk builds that half today, from the client's side, for the persona the QMS docs name explicitly: *a trading firm using QUBO for portfolio optimization that needs the solver wired to wallets and exchanges.*

## Live on QMS testnet

### Testnet 2 (current)

QMS Testnet 2 started from a fresh chain state (same chain id 19480, same RPC and explorer). `QuboMarket` was redeployed unchanged and source-verified at [`0xC86ce1f0193942Bd32854077B2a58A1B03eD948C`](https://testnet.qmsscan.io/address/0xC86ce1f0193942Bd32854077B2a58A1B03eD948C) (block 20180). The post-reset rebuild is scripted (`./scripts/redeploy.sh`, see below), and the same three wallets run it: one client and two independent solvers.

**Job 0 on Testnet 2: the Testnet 1 job 1 instance, re-run.** Same instance (`examples/job-1.json`: top-48 Hyperliquid perps, pick 10 legs), 1 QMS fee, paid only for strictly beating greedy (greedy E −5509963). Solver2 committed first; solver1 had the bigger compute budget (25 s vs 6 s) and found the better answer, so it took the job. Solver1's bot also settled the job, since anyone may call `settle`.

| Step | Who | Block | Tx | What happened |
|---|---|---|---|---|
| Deploy | client | 20180 | [`0xa4642825732d45899091b6a1e086d6fd2575f1673135b9d55ce62d8100808e9a`](https://testnet.qmsscan.io/tx/0xa4642825732d45899091b6a1e086d6fd2575f1673135b9d55ce62d8100808e9a) | `QuboMarket`, verified on Blockscout |
| Post | client | 20183 | [`0x6563fc3f4360b760367a06cfbb1203d03b7d3a60639b4be4a4362eecf7c32e4d`](https://testnet.qmsscan.io/tx/0x6563fc3f4360b760367a06cfbb1203d03b7d3a60639b4be4a4362eecf7c32e4d) | 1 QMS locked, accept bar E ≤ −5509964 |
| Commit | solver2 | 20190 | [`0xe8c14eefee2309460d52785ccdd06912768feac9153d0b44070a40ad4bcce56e`](https://testnet.qmsscan.io/tx/0xe8c14eefee2309460d52785ccdd06912768feac9153d0b44070a40ad4bcce56e) | hash of its answer, first in the queue |
| Commit | solver1 | 20192 | [`0x6ed3dbfb2641904ba67f43cc309db258a7abe0b0440130a995dcbc3bae4c7cf6`](https://testnet.qmsscan.io/tx/0x6ed3dbfb2641904ba67f43cc309db258a7abe0b0440130a995dcbc3bae4c7cf6) | two blocks later |
| Reveal | solver2 | 20225 | [`0xa37f41f24beb9d62de559fd2fce0cec334c3e5ed07e6c6268ce8b669be9c0a29`](https://testnet.qmsscan.io/tx/0xa37f41f24beb9d62de559fd2fce0cec334c3e5ed07e6c6268ce8b669be9c0a29) | E −5519055 |
| Reveal | solver1 | 20225 | [`0x87275aabdff3c5c73273473ba28fe6a0ea954c98a4857f822d6f532624b30c9b`](https://testnet.qmsscan.io/tx/0x87275aabdff3c5c73273473ba28fe6a0ea954c98a4857f822d6f532624b30c9b) | E −5519072, **strictly lower** → best |
| Settle | solver1 (bot) | 20256 | [`0xab058ca2cea1d9f94a16ac3fd91c3c9cfee292a5c607d741016ad6d51eb14560`](https://testnet.qmsscan.io/tx/0xab058ca2cea1d9f94a16ac3fd91c3c9cfee292a5c607d741016ad6d51eb14560) | 1 QMS credited to solver1 |
| Withdraw | solver1 | 20257 | [`0x82d88f5ffc3ba33aa2fc4464da775d22709d41f9495c8c43aaf0c8a29cb0d1b5`](https://testnet.qmsscan.io/tx/0x82d88f5ffc3ba33aa2fc4464da775d22709d41f9495c8c43aaf0c8a29cb0d1b5) | pull payment |

The winning book is identical to Testnet 1's job 1 (E −5519072, 10 short-perp legs, 221.4 % APR carry, carry/√risk 3.71 against 1.01 for greedy), so the result reproduces across chains. Both solvers and the client are burners run by the author, so this is a reproduction run and not a demand signal.

**What Testnet 2 changed for the client**
- The public RPC is now run by dRPC's free plan, which rejects `eth_getLogs` ranges over 100 blocks. All log scans are chunked to 100 blocks (`Chain.chunked_logs`); before this, a solver offline for a few minutes or a `book` call on an older job would fail with HTTP 400.
- Blocks target 10 s and `finalized` now returns a real finalized block (about 20 s). QuboDesk now acts only on the `finalized` block (`FINALITY=tag`, default); `FINALITY=depth` with `CONFIRMATIONS` is the fallback for local chains.

### Testnet 1 (archived, chain reset)

The history below is from the first public testnet, whose state was wiped when Testnet 2 started. The addresses and tx links here no longer resolve on the live explorer; they are kept as the record of the first three jobs.

`QuboMarket` was deployed and source-verified at `0x3865C6d9A678b74E7bBDA6d3Ad862B864C7eb0b9` (chain 19480, block 52068).



**Job 1: two independent solvers compete.** The instance is the top-48 Hyperliquid perps, pick 10 legs, 1 QMS fee, paid only for strictly beating greedy. The client and both solvers are three different wallets. The solvers run different compute budgets: 25 s for solver1, 6 s for solver2.

| Wallet | Role | Address |
|---|---|---|
| client | posts and pays | [`0xc72d2708C1A6Cd11E3167839c7576f1f402c3104`](https://testnet.qmsscan.io/address/0xc72d2708C1A6Cd11E3167839c7576f1f402c3104) |
| solver1 | 25 s budget | [`0xA6dBF47efd84Badc6EB6Df8005cECD8BDcF7cECD`](https://testnet.qmsscan.io/address/0xA6dBF47efd84Badc6EB6Df8005cECD8BDcF7cECD) |
| solver2 | 6 s budget | [`0xA083b04A0fE1AADc73892A7Dd1709035B05ECA0D`](https://testnet.qmsscan.io/address/0xA083b04A0fE1AADc73892A7Dd1709035B05ECA0D) |

| Step | Who | Block | Tx | What happened |
|---|---|---|---|---|
| Post | client | 55610 | [`0x33d185dcbb1bc8360f97af1337581b9b906f13719e5e2f42f780a6ac1402245c`](https://testnet.qmsscan.io/tx/0x33d185dcbb1bc8360f97af1337581b9b906f13719e5e2f42f780a6ac1402245c) | 1176-term QUBO on-chain, 1 QMS locked, bar E ≤ −5509964 |
| Commit | solver2 | 55615 | [`0xb11b2bdc1585990ba6b171165749115b2cf657c5cb593c4d7e5347513d0e902e`](https://testnet.qmsscan.io/tx/0xb11b2bdc1585990ba6b171165749115b2cf657c5cb593c4d7e5347513d0e902e) | 6 s solve, E −5519055, **committed first** |
| Commit | solver1 | 55617 | [`0x61b19fb91cd0b6da590d437ab1ffb343b9fe76c3beb2c7ee244df5e68bcd6dc1`](https://testnet.qmsscan.io/tx/0x61b19fb91cd0b6da590d437ab1ffb343b9fe76c3beb2c7ee244df5e68bcd6dc1) | 25 s solve, E −5519072 |
| Reveal | solver2 | 55642 | [`0x60f2d7a692938226720bfd2b4b4bff7368c009584813f3ad8e20083dbe60abd5`](https://testnet.qmsscan.io/tx/0x60f2d7a692938226720bfd2b4b4bff7368c009584813f3ad8e20083dbe60abd5) | contract verifies x = `0x408009290490` (10 legs), E −5519055 → current best |
| Reveal | solver1 | 55642 | [`0xe34f896feda316e988e33e3fa1f0e18eb4e5eb2d3507499ce7f909238c2beda1`](https://testnet.qmsscan.io/tx/0xe34f896feda316e988e33e3fa1f0e18eb4e5eb2d3507499ce7f909238c2beda1) | same block; x = `0x8101290c82` (10 legs), E −5519072 is **strictly lower** → takes the job |
| Settle | solver1 | — | [`0x135ff6c70fed6cce70123a78ccae272ce6ebc9a3322459dbbff1b6bee06e7a35`](https://testnet.qmsscan.io/tx/0x135ff6c70fed6cce70123a78ccae272ce6ebc9a3322459dbbff1b6bee06e7a35) | 1 QMS credited to solver1 |
| Withdraw | solver1 | — | [`0xca172946660692460bb1fdc33dbaef8a98a743bc9b6ba902b83a05b9a2a4a418`](https://testnet.qmsscan.io/tx/0xca172946660692460bb1fdc33dbaef8a98a743bc9b6ba902b83a05b9a2a4a418) | pull payment |

Committing first didn't save solver2: a strictly better answer always wins, and commit order only breaks exact ties. Solver2's whole cost of competing and losing was about 0.00003 QMS in gas.

| Job 1 | Legs | Carry Σ | Risk | Carry/√risk |
|---|---|---|---|---|
| Greedy top-10 by carry | ZRO WLD MON PONS SKY NIL FET **SAND (long, 163 % APR)** GRASS CASHCAT | 417.2 % APR | 17.08 | 1.01 |
| **Winner (solver1, on-chain)** | ETH PUMP ZRO LIT FARTCOIN MON VVV PONS NIL GRASS | 221.4 % APR | **0.356** | **3.71** |

Greedy chased a single funding spike (SAND), so most of its headline carry is one unstable leg. The winner keeps about half the carry with 2 % of the carry variance.

```bash
python -m qubodesk book 1 examples/job-1.json
```

**Job 2: posted by an outside wallet.** About 16 hours after QuboDesk was announced, a wallet the author does not control posted its own 32-variable instance (different from job 0's), 0.01 QMS, accepting any solution. Both solver bots picked it up and found the **same** optimum, so the contract's tie-break decided it: the earlier commit wins.

| Step | Who | Block | Tx | What happened |
|---|---|---|---|---|
| Post | outside client [`0x59d83D811A292fd184f67f9ecDbbD002fE0b5799`](https://testnet.qmsscan.io/address/0x59d83D811A292fd184f67f9ecDbbD002fE0b5799) | 56445 | [`0x0da26c50e77805c4b6cd43fc6af69372af0be2f9a2a978c92072d169edcf3ccd`](https://testnet.qmsscan.io/tx/0x0da26c50e77805c4b6cd43fc6af69372af0be2f9a2a978c92072d169edcf3ccd) | n = 32, 0.01 QMS locked |
| Commit | solver2 | 56451 | [`0xa7b38de044e09deff301c9fba131249b903a6b900ec61671d9919314f82bac81`](https://testnet.qmsscan.io/tx/0xa7b38de044e09deff301c9fba131249b903a6b900ec61671d9919314f82bac81) | committed first |
| Commit | solver1 | 56452 | [`0x1316b78c272df575e40e5a6af711904f2bc81d93dde95dcabc788f5a2fe0b8ef`](https://testnet.qmsscan.io/tx/0x1316b78c272df575e40e5a6af711904f2bc81d93dde95dcabc788f5a2fe0b8ef) | one block later |
| Reveal | both | 56477 | [`0x3986bc14…`](https://testnet.qmsscan.io/tx/0x3986bc143a5bf70eaf691b8dfce627e026e9606e393dd25c41a5e9bf09fc1784) · [`0x5f92d617…`](https://testnet.qmsscan.io/tx/0x5f92d617373d6eac6f3fd1cb18d42488cb0be39a374293abebf74e9d1b0bc541) | identical x = `805328020`, E −4474131 → tie, solver2 keeps the job |
| Settle | solver2 | 56508 | [`0x472207b15c233dfaa5569b8f2ab0a4a5f8dca71dcdc49677993b61eae23b6236`](https://testnet.qmsscan.io/tx/0x472207b15c233dfaa5569b8f2ab0a4a5f8dca71dcdc49677993b61eae23b6236) | 0.01 QMS credited, withdrawn in block 56509 |

**Job 0** — a real portfolio: top-32 Hyperliquid perps by volume, 14 days of hourly funding, pick 8 basis legs. The client only pays for a solution **strictly better** than greedy top-8-by-carry.

| Step | Block | Tx | What happened |
|---|---|---|---|
| Post | — | [`0x759ae4960f06e857f6c57fbc0f43f3308ffddb7bbad028eb5a20cd9343752d57`](https://testnet.qmsscan.io/tx/0x759ae4960f06e857f6c57fbc0f43f3308ffddb7bbad028eb5a20cd9343752d57) | 528-term QUBO emitted on-chain, 0.5 QMS locked, bar E ≤ −4472568 |
| Commit | 52104 | [`0xeb9b51722bae6af0d8fb9f62f23627d091f18fbcf5943dc4b5194f720c5ef162`](https://testnet.qmsscan.io/tx/0xeb9b51722bae6af0d8fb9f62f23627d091f18fbcf5943dc4b5194f720c5ef162) | solver bot solved in 20 s (230k SA restarts), committed `keccak(job, solver, x, salt)` |
| Reveal | 52129 | [`0x0bbca45dc83c39fb887063023e1398115426a889c5b04f0056c3acda7de15e18`](https://testnet.qmsscan.io/tx/0x0bbca45dc83c39fb887063023e1398115426a889c5b04f0056c3acda7de15e18) | contract recomputed `xᵀQx` = **−4485505** for x = `0x83384040` (8 legs) |
| Settle | 52161 | [`0x284ab204b16c7ad6f7b10c72a5497074b34bc9db7958d393b0112b464e661229`](https://testnet.qmsscan.io/tx/0x284ab204b16c7ad6f7b10c72a5497074b34bc9db7958d393b0112b464e661229) | beat the bar by 12 938 → solver credited 0.5 QMS |
| Withdraw | — | [`0x159c1f1a5c3ed7473bef94d663892a47356ac65d4e0c8dba83c6f820df7cd50a`](https://testnet.qmsscan.io/tx/0x159c1f1a5c3ed7473bef94d663892a47356ac65d4e0c8dba83c6f820df7cd50a) | pull payment |

**The winning book**, decoded from the on-chain bitstring:

| | Legs (all short-perp) | Carry Σ | Risk | Carry/√risk |
|---|---|---|---|---|
| Greedy top-8 by carry | WLD ZRO PONS XPL MON NIL XMR FET | 211.4 % APR | 0.926 | 2.20 |
| **QuboDesk winner (on-chain)** | PUMP ZRO PONS XPL ONDO MON VVV FET | 187.3 % APR | **0.209** | **4.09** |

It gives up 11 % of headline carry to cut carry instability by 77 %. It does this by swapping WLD, NIL and XMR for PUMP, ONDO and VVV: legs with lower carry, but whose daily funding moves less in step with the rest of the book over the 14-day window. The market pays on the client's objective, E = −carry + λ·risk with λ = 1, not on the ratio. A 2-second local solve found a book with a higher ratio (4.55) but a worse E, so it would have lost this job. The client's λ defines "best", and the contract enforces it.

Reproduce it — `book` refuses to decode unless the job file's bytes hash to the instance posted on-chain:

```bash
python -m qubodesk book 0 examples/job-0.json
```

> Job 0's client and solver are the same burner wallet; it proved the loop end to end. Job 1 separates the client from two competing solvers. Both solvers in every job are burners run by the author. Jobs 0 and 1 were posted by the author too, so they are not a demand signal; job 2 is the one client the author does not control.

## Why

The QMS flywheel only turns if paying clients show up. Miners are easy to imagine; a client actually posting a job is not, and nobody has shown one yet.

QuboDesk is that client, end to end:

1. **A real problem.** Pick *k* funding-rate basis legs out of *N* perps, maximising carry while penalising legs whose funding swings together. That is a cardinality-constrained mean-variance problem — a textbook QUBO.
2. **A trustless market.** The contract never trusts a solver's claimed score. It recomputes `E(x) = xᵀQx` on-chain from the instance's hash-committed bytes, so *verification is the consensus rule*, not an oracle.
3. **Back to the book.** The winning bitstring decodes into legs and sides, ready for an executor.

On the synthetic 32-coin demo, greedy top-8-by-carry gets **141% APR at risk 13.0 (carry/√risk 0.39)**; the market's winning solution gets **98% APR at risk 0.12 (carry/√risk 2.84)** — about 7× more carry per unit of carry instability.

## Architecture

```
  ┌──────────── client (trader) ────────────┐        ┌────────── solvers (useful-work miners) ──────────┐
  │                                         │        │                                                   │
  │  funding history ─► encoder.py          │        │  bot.py  ─ watch JobPosted logs                   │
  │  (HL / CSV / synthetic)   │ μ, Σ, k, λ  │        │     │                                             │
  │                           ▼             │        │     ▼                                             │
  │         QUBO (int32, upper-triangular)  │        │  qsa (Rust SA, multi-thread) ─► best x            │
  │                           │             │        │     │                                             │
  │   qubodesk post ──────────┼─────────────┼──┐  ┌──┼─ commit keccak(job, solver, x, salt)            │
  │   (fee locked, quality bar)             │  │  │  │  … commit window closes …                         │
  │                                         │  │  │  └─ reveal(x, salt, Q) ─────────────────┐          │
  └─────────────────────────────────────────┘  │  │                                           │          │
                                               ▼  ▼                                           ▼          │
                           ┌────────────────────── QuboMarket.sol · QMS testnet ──────────────────────┐ │
                           │ stores keccak(Q) only · emits Q in JobPosted (chain = data availability) │ │
                           │ reveal: hash(Q) ✓ · commitment ✓ · E(x) computed on-chain · best kept    │ │
                           │ settle: best ≤ quality bar → solver credited, else client refunded       │ │
                           └──────────────────────────────────────┬───────────────────────────────────┘ │
                                                                  ▼                                      │
                                       qubodesk book ─► book.json ─► exec.py (dry run / HL testnet perps)
```

## Tech stack

| Layer | Choice | Why |
|---|---|---|
| Market | `QuboMarket.sol`, Solidity 0.8.30, via-IR | On-chain `xᵀQx` in assembly over calldata; pull payments |
| Wire format | 6-byte entries `[i:u8][j:u8][w:i32]`, ≤256 vars, ≤8192 terms | Cheap calldata, exact integer energy |
| Encoder | Python + numpy | Funding streams → μ, Σ → QUBO with provably sufficient penalty |
| Solver | `qsa`, Rust, zero dependencies | SA + 1-flip polish, all cores, time-budgeted |
| Bot | web3.py, JSON state file, PM2 | Salt persisted *before* commit; survives restarts |
| Tests | Foundry (19, incl. 1000-run fuzz) · pytest (15) · anvil e2e (normal + tie race) | Contract energy == Python energy == solver energy |

## Flow

1. `qubodesk encode` builds the instance and a **greedy baseline** (top-k by carry).
2. `qubodesk post --accept beat-baseline` locks the fee and sets the quality bar to *strictly better than greedy* — the client only pays for improvement.
3. Solver bots read `Q` straight from the `JobPosted` log, solve for half the remaining commit window, and commit `keccak256(jobId, solver, x, salt)`.
4. After `commitEnd`, each bot checks the current on-chain best and reveals only if it would win under the contract's rule (lower energy, then earlier commit block), so hopeless reveals don't burn gas.
5. After `revealEnd`, anyone calls `settle`. The winner is credited if `bestEnergy ≤ acceptEnergy`, otherwise the client is refunded. `withdraw` pulls funds.
6. `qubodesk book` checks the local job file against the on-chain instance bytes and decodes the winning legs; `exec.py` turns them into orders.

## Smart contract

The whole trust model is this loop — the instance is hash-checked, then evaluated from calldata:

```solidity
function reveal(uint256 jobId, uint256 x, bytes32 salt, bytes calldata q) external returns (int256 e) {
    ...
    if (c != commitmentFor(jobId, msg.sender, x, salt)) revert CommitmentMismatch();
    if (keccak256(q) != job.qHash) revert InstanceMismatch();
    if (n < 256 && (x >> n) != 0) revert SolutionOutOfRange();
    e = energy(q, x);                        // xᵀQx, on-chain
    bool isBest = e < job.bestEnergy         // lower energy wins
        || (e == job.bestEnergy && c.blockNumber < job.bestCommitBlock);   // tie → first to COMMIT
    ...
}

function energy(bytes calldata q, uint256 x) public pure returns (int256 e) {
    uint256 entries = q.length / 6;
    assembly ("memory-safe") {
        let end := add(q.offset, mul(entries, 6))
        for { let p := q.offset } lt(p, end) { p := add(p, 6) } {
            let word := calldataload(p)
            if and(and(shr(byte(0, word), x), shr(byte(1, word), x)), 1) {
                e := add(e, signextend(3, shr(224, shl(16, word))))   // int32 weight
            }
        }
    }
}
```

| Guard | Covered by |
|---|---|
| Copying someone's commitment from the mempool is useless — the solver address is inside the hash | `test_copiedCommitmentIsUseless` |
| A forged, easier instance can't be revealed against | `test_wrongInstanceRejected` |
| Bits above `n` rejected; one reveal per commitment; one settlement per job | `test_outOfRangeBitsRejected`, `test_doubleRevealAndDoubleSettleBlocked` |
| Below the client's bar → refund, never a payout | `test_acceptEnergyRefundsClient` |
| Equal energy → earliest **commit** wins, even if it reveals last (the reveal race is RPC latency, not merit) | `test_tieGoesToEarlierCommit_evenIfRevealedLater`, e2e `TIE=1` |
| Re-committing resets your commit block — a placeholder commit can't reserve tie priority | `test_recommitResetsPriority` |
| Assembly energy == naive reference on random instances up to n=256 | `testFuzz_energyMatchesReference` (1000 runs) |

**Gas:** job 0's reveal (n=32, 528 terms) is in the table above; a dense n=64 instance (2,080 terms, 12.5 KB) costs ~267k gas of execution to reveal, plus calldata.

**QMS specifics handled:** windows are in **blocks** (PoUW block times are probabilistic, 10 s target); nothing uses `PREVRANDAO` (it returns 0); log scans are chunked to 100 blocks (public RPC limit); the bot still acts on **confirmation depth**. Testnet 2 added real finality (the `finalized` tag, about 20 s), so switching to it is the next change.

## Encoder math

With x_i = 1 meaning "hold the basis leg on coin i":

```
E(x) = −Σ μᵢxᵢ + λ·xᵀΣx + A(Σxᵢ − k)²
     → Q_ii = −μᵢ + λΣᵢᵢ + A(1 − 2k),   Q_ij = 2λΣᵢⱼ + 2A  (i<j)
```

μ is the mean annualised carry (direction = sign of mean funding), Σ the covariance of **daily-averaged** carry, so risk means "how much the carry regime swings and how legs swing together". `A = 1.5 × max single-flip objective gain`, which makes **every 1-flip local minimum feasible** — checked exhaustively in `test_every_one_flip_local_min_is_feasible`.

## Local dev

```bash
# prerequisites: Foundry, Rust, Python 3.11+
pip install -r requirements.txt
cargo build --release --manifest-path solver/Cargo.toml

forge test -vv                      # contract
python -m pytest -q tests           # encoder / solver / wire format
./scripts/demo_local.sh             # anvil: deploy → post → 2 competing bots → settle → book
TIE=1 ./scripts/demo_local.sh       # both bots hit the optimum; the later committer reveals first and still loses
```

Offline only:

```bash
python -m qubodesk encode --source synthetic --n 20 --k 5 --out job.json
python -m qubodesk solve job.json --exact            # brute-force check for n ≤ 22
python -m qubodesk encode --source hl --n 32 --k 8 --days 14 --out job.json   # live Hyperliquid funding
```

## Solve an open job (no deploy needed)

Job #1 on Testnet 2 is open: same 48-variable instance as job 0, 1 QMS fee, paid only if you beat the greedy baseline and every other solver. Commit window ends at block #97909 (about Dec 11, 13:00 UTC), reveal window at #102229.

```bash
git clone https://github.com/Makabeez/qubo-desk && cd qubo-desk
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt
cp .env.example .env     # set PRIVATE_KEY (burner), MARKET_ADDRESS=0xC86ce1f0193942Bd32854077B2a58A1B03eD948C, MARKET_DEPLOY_BLOCK=20180
                         # fund the burner at https://faucet.testnet.qms.finance
python -m qubodesk jobs                                   # job 1 should show as `commit`
(cd solver && cargo build --release)                      # optional: Rust annealer, much faster than the numpy fallback
python -m qubodesk.bot --state my-state.json --max-solve 60   # commits, then reveals only if it would win
```

The bot reads the instance from the chain, commits a hash of your answer, and reveals after the commit window closes. Lowest energy wins; an exact tie goes to the earlier commit. After `revealEnd`, anyone can call `settle`, and the winner calls `withdraw`.

## Deployment (QMS testnet)

```bash
python3 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt
cp .env.example .env                 # or just PRIVATE_KEY=… (burner); fund it at faucet.testnet.qms.finance
./scripts/deploy_qms.sh              # deploys, writes MARKET_ADDRESS + MARKET_DEPLOY_BLOCK, verifies on Blockscout
                                     # refuses to overwrite a live MARKET_ADDRESS unless --force

# client
python -m qubodesk encode --source hl --n 32 --k 8 --out job.json
python -m qubodesk post job.json --fee 0.5 --commit-blocks 30 --reveal-blocks 30 --accept beat-baseline
python -m qubodesk jobs

# solver (PM2)
pm2 start ecosystem.config.js && pm2 save

# after revealEnd
python -m qubodesk book 0 job.json && python -m qubodesk.exec book.json            # dry run
```

### After a testnet reset

QMS wipes the chain at each new testnet (next: early Dec 2026, same chain id). One command rebuilds the whole demo on the fresh chain: preflight (balances, reset detected), deploy + verify, post `examples/job-1.json`, run both solver wallets, wait out the windows, settle, decode the book, and print the README table with the new tx links.

```bash
# fund client + solver wallets from the faucet first (balances reset to 0), then:
./scripts/redeploy.sh              # FEE=0.2 for a cheaper job, SKIP_SOLVERS=1 to run bots yourself
```

### Independent solver wallets

A client paying itself proves the plumbing, not the market. Create burner solver wallets funded from the main `.env` wallet. Each key goes to its own `.env.<name>` file (mode 600, gitignored) and is never printed:

```bash
python -m qubodesk.wallets new solver1 --fund 3
python -m qubodesk.wallets new solver2 --fund 3
python -m qubodesk.wallets list                     # addresses + balances, flags duplicate keys

pm2 stop qubodesk-solver                            # the client must not solve its own job
pm2 start ecosystem.config.js --only qubodesk-solver-1,qubodesk-solver-2 && pm2 save
```

`--env-file` overrides `PRIVATE_KEY` even if one is exported in the shell, so a solver can never run with the client's key by accident. The two PM2 solvers get different compute budgets (25 s vs 6 s) and really compete.

`exec.py --hl-testnet` places the **perp legs only** on Hyperliquid testnet (needs `hyperliquid-python-sdk`). On its own a perp leg is directional — it's a plumbing demo, and mainnet is deliberately unsupported.

### Benchmark against the chain's own miners

Every QMS block page links the QUBO instance that was mined (`.mtx.gz`) and the winning solution. The objective convention isn't published yet, so `bench` supports both readings — the one that reproduces the explorer's number is the right one:

```bash
python -m qubodesk bench block-123.mtx.gz --convention full  --block-x 0x… --block-energy -1234.5
python -m qubodesk bench block-123.mtx.gz --convention upper --block-x 0x… --block-energy -1234.5
```

## Scope and roadmap

- **Today:** client-side reference market on QMS testnet, settled in native QMS. Solvers run *outside* consensus.
- **How it maps to QMS:** in the protocol's marketplace, solutions come from miners as part of block production, and the client reward is their second revenue stream (confirmed by the QMS CTO). QuboDesk's solver bots are a stand-in for that until mining opens. The durable part is the client side: encoding a trading problem into a QUBO, posting it with a reward and a quality bar, verifying the result, and decoding it back into a book.
- **Next testnet (early Dec 2026):** the chain resets; `QuboMarket` and both jobs get redeployed and re-run.
- **When QMS v2 ships its marketplace:** keep the encoder and executor; swap `QuboMarket` for the canonical contract and post jobs in its format. Happy to align with an interface spec.
- **When mining opens:** run a QMS miner with the `qsa` solver core.
- **Not done here:** a hedged executor (spot/other-venue leg), problem classes beyond QUBO, partial payouts across ranked solutions.

## Attribution

QMS Network design (PoUW, QUBO, marketplace, finality) per the [QMS docs](https://docs.qms.finance) and white paper. Temperature schedule in `qsa` follows the common heuristic used by D-Wave's `neal`. Built by [@Makabeez](https://github.com/Makabeez).

## License

MIT
