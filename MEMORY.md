# Fairbook — Permanent Agent Memory (`MEMORY.md`)

This file is the permanent, append-only-by-phase memory log for all agents working on Fairbook. Record all major changes, merged PRs, crucial build decisions, exported contracts, bugs fixed, and current project status here.

---

## Current Project State
- **Active Phase:** Phase 7 (QA, README Polish, Secret Guard & Submission Readiness) — Ready for Cloud Agent 1
- **Code Repo:** `https://github.com/deyoungjohn/fairbook` (default branch: `main`, HEAD: `0cd543d`)
- **Lab Repo:** `https://github.com/deyoungjohn/fairbook-lab` (default branch: `main`)
- **Build Window:** Dec 2 – Dec 15, 2026
- **Orchestration Playbook:** [`Order.md`](./Order.md)

---

## Change & Decision Log

### 2026-12-03 — Phase 0: Workspace Setup & Governance Initialized (Orchestrator)
- **PR / Commit:** `fairbook@af20277`, `fairbook-lab@9dc4834`
- **Summary:**
  - Read `fairbook_engineering_blueprint.md` and locked P1 scope.
  - Created `fairbook-lab` governance & planning docs: `AGENTS.md`, `BUILD_PLAN.md`, `ORCHESTRATOR.md`, `MEMORY.md`, `FRICTION_LOG.md`, and initial Agent 1 prompt.
  - Migrated both `fairbook-lab` and `fairbook` default branches from `master` to `main` and deleted `master`.
  - Initialized `fairbook` `main` (`af20277`) with baseline `.gitignore`, `.env.example`, and `README.md`.
- **Verification:** `gh repo view` confirmed `defaultBranchRef: main` on both repos; `git branch -a` confirmed zero `master` branches.
- **Next:** Align with `Order.md` and dispatch Cloud Agent 1.

### 2026-12-03 — Phase 0b: Adopted `Order.md` Multi-Agent Orchestration Playbook (Orchestrator)
- **PR / Commit:** `fairbook-lab` `main` (see commit history)
- **Summary:**
  - Adopted [`Order.md`](./Order.md) (`DEC-005`) as the official multi-agent operating manual.
  - Pinned the 4 Mandatory Orchestrator Standing Rules in `ORCHESTRATOR.md`: (1) always auto-write next prompt after merging a phase PR, (2) always output a copy-pasteable chat nudge after writing a prompt, (3) always `mv` (never `cp`) cloud handoff zips from Downloads into `.bundles/phase-<N>/`, (4) always review/verify each agent bundle in a dedicated git worktree (`.worktrees/<agent>-phase-<N>`).
  - Updated `AGENTS.md` to enforce all `Order.md` rules (including Orchestrator-only governance files and strict scope discipline).
  - Added `.worktrees/` and `.bundles/` to `fairbook-lab/.gitignore`.
  - Standardized `FRICTION_LOG.md` to `FL-XXX` IDs and `ORCHESTRATOR.md` to `DEC-XXX` IDs.
  - Renamed Agent 1 prompt to `prompts/agent-1-phase-1.md` and appended the **Cloud Agent Bundle Handoff Protocol** targeting `fairbook` `main` (`af20277`).
- **Verification:** All governance files, `.gitignore`, and `prompts/agent-1-phase-1.md` verified and pushed to `fairbook-lab` `main`.
- **Next:** Dispatch Cloud Agent 1 with `prompts/agent-1-phase-1.md` (via chat nudge).

### 2026-12-03 — Phase 1: Foundation, SQLite Cache & Data Proxies (Agent 1)
- **PR / Commit:** `fairbook@129ec03` (branch `feat/phase-1-foundation`, branched off `af20277`)
- **Summary:**
  - Scaffolded Next.js 15 App Router (TypeScript strict mode, Tailwind CSS, ESLint, Vitest) with `serverExternalPackages: ['better-sqlite3']` in `next.config.ts` and minimal placeholder `src/app/layout.tsx` + `src/app/page.tsx` (including accounting disclaimer footer).
  - Defined shared domain interfaces in `src/lib/types.ts` (`TokenHoldingRaw`, `PoolDepthSummary`, `EnrichedHolding`, `TreasuryApiResponse`, `ValuationPolicy`, `ValuedHolding`, `LpPositionInput`, `NormalizedLpEvent`, `FairbookMemoCert`).
  - Implemented `src/lib/db.ts` (`better-sqlite3` with `cg_cache` and `leaderboard_snapshots` tables, `FAIRBOOK_DB_PATH` / `:memory:` support, `getDb`, `getCached`, `setCached`, `withCache`, `withCacheMeta`, and permanent `ttl_seconds = 0` semantics).
  - Implemented server-only CoinGecko Analyst REST client (`src/lib/coingecko.ts`) with `x-cg-pro-api-key`, retry/backoff on 429/5xx, 30-mint batching (`fetchSolanaTokensMulti`), `fetchCoinsMarkets`, `fetchTokenPools`, `fetchPoolAnomalousRatio`, `fetchHistoricalPriceUsd`, `fetchPublicTreasuries`, and DEX/date-gate-documented `fetchPoolLiquidityEvents`.
  - Implemented Helius DAS scanner (`src/lib/helius.ts`) for native SOL, SPL, and Token-2022 balances (`fetchWalletHoldings`) with tokenized equity tagging against `data/tokenized-equities.json`, plus typed Phase 3 stub `parseHeliusLpTransactions`.
  - Added static registries: `data/dao-watchlist.json` (12 verified public Solana DAO/protocol addresses) and `data/tokenized-equities.json` (9 verified Solana tokenized US equity mints across xStocks and Backpack).
  - Implemented `src/lib/treasury.ts` (`buildTreasuryReport`) and `GET /api/treasury/[address]` (`src/app/api/treasury/[address]/route.ts`) with Solana `PublicKey` validation (`400`), missing-key handling (`503`), and dust-threshold (`> $100`) pool/anomalous-trade query discipline.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (10/10 passed in `tests/cache-and-proxy.test.ts`), `npm run lint` (0 warnings/errors), `npm run build` (clean production build). Secret scan confirmed zero leaked API keys.
- **Next:** Phase 2 (`feat/phase-2-valuation-engine`) should implement `src/lib/market-hours.ts` and `src/lib/valuation.ts`, wire them into `buildTreasuryReport` / `GET /api/treasury/[address]` with `?at=` and `?locked=`, and add `tests/valuation.test.ts`.

### 2026-12-03 — Phase 1 Merge Confirmed & Phase 2 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/fairbook/pull/1` merged to `main` (`c09d0e5`)
- **Summary:**
  - Verified Agent 1 bundle in dedicated worktree `.worktrees/agent-1-phase-1`: `npx tsc --noEmit` (0 errors), `npm test` (10/10 passed), `npm run lint` (0 warnings/errors), `npm run build` (Next.js 15.5.29 production build passed), secret scan CLEAN.
  - Opened and merged PR #1 into `deyoungjohn/fairbook` `main` (`c09d0e5`), fast-forwarded local `fairbook/`, and merged Agent 1's lab docs bundle (`1ea7e83`).
  - Authored `prompts/agent-2-phase-2.md` for Cloud Agent 2.
- **Next:** Dispatch Cloud Agent 2 on `feat/phase-2-valuation-engine` off `c09d0e5`.

### 2026-12-03 — Phase 2: ASC 820 Valuation Engine & Market Hours (Agent 2)
- **PR / Commit:** `fairbook@23705cb` (branch `feat/phase-2-valuation-engine`, branched off `c09d0e5`)
- **Summary:**
  - Implemented `src/lib/market-hours.ts` with `NYSE_HOLIDAYS_2026` (10 holidays), `getUsEquityMarketStatus`, and `isUsEquityMarketClosed` (normalized `America/New_York` 09:30–16:00 ET window).
  - Implemented pure, client-safe `src/lib/valuation.ts` (`DEFAULT_VALUATION_POLICY`, canonical sorted-key SHA-256 `computePolicyHash` returning 16 lowercase hex chars, 6-step deterministic `classifyAndValueHolding`, and `valueTreasuryHoldings` with conserved `LarvWaterfallBreakdown` and ASC 820 L1/L2/L3 totals).
  - Extended `src/lib/types.ts` (`ValuationPolicy.offHoursEquitySpreadHaircut`, `LarvWaterfallBreakdown`, `TreasuryValuationSummary`, `TreasuryApiResponse` extended backwards-compatibly).
  - Wired `valueTreasuryHoldings` into `buildTreasuryReport` (`src/lib/treasury.ts`) and added `?at=<ISO>` (`400` on invalid) and `?locked=<mint1,mint2>` query support to `GET /api/treasury/[address]`.
  - Added 13 unit/integration tests in `tests/valuation.test.ts` covering market hours, all 6 ASC 820 priority steps, `policyHash` determinism, waterfall conservation, and route handler `?at=`/`?locked=` behavior.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (23/23 passed across `tests/valuation.test.ts` and `tests/cache-and-proxy.test.ts`), `npm run lint` (0 warnings/errors), `npm run build` (clean production build). Secret scan CLEAN.
- **Next:** Phase 3 (`feat/phase-3-lp-reconciler`) should implement `src/lib/lp-reconciler.ts` (strict `meteora-damm-v2`/`pumpswap` + `>= 2026-05-01T00:00:00Z` gate), complete `parseHeliusLpTransactions` in `src/lib/helius.ts`, add `GET /api/lp-basis`, and write `tests/lp-reconciler.test.ts`.

### 2026-12-03 — Phase 2 Merge Confirmed & Phase 3 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/fairbook/pull/2` merged to `main` (`b13286e`)
- **Summary:**
  - Verified Phase 2 bundle in dedicated worktree `.worktrees/agent-1-phase-2` (with hardlinked `node_modules`): `npx tsc --noEmit` (0 errors), `npm test` (23/23 passed), `npm run lint` (0 warnings/errors), `npm run build` (Next.js 15.5.29 production build passed), secret scan CLEAN.
  - Opened and merged PR #2 into `deyoungjohn/fairbook` `main` (`b13286e`), fast-forwarded local `fairbook/`, and merged Phase 2 lab docs bundle (`1756869`).
  - Noted Agent 1 is the sole active cloud agent for now (`DEC-007`); authored `prompts/agent-1-phase-3.md`.
- **Next:** Dispatch Cloud Agent 1 on `feat/phase-3-lp-reconciler` off `b13286e`.

### 2026-12-03 — Phase 3: DEX-Gated LP Cost-Basis Reconciler (Agent 1)
- **PR / Commit:** `fairbook@24fd5cf` (branch `feat/phase-3-lp-reconciler`, branched off `b13286e`)
- **Summary:**
  - Completed `parseHeliusLpTransactions` in `src/lib/helius.ts` against Helius Enhanced Transactions (`GET /v0/addresses/{wallet}/transactions`), filtering by `poolAddress`, classifying `ADD_LIQUIDITY`/`REMOVE_LIQUIDITY`/`WITHDRAW_LIQUIDITY` and `tokenTransfers` fallbacks, resolving core Solana mints + `data/tokenized-equities.json` to CoinGecko IDs, and sorting chronologically.
  - Implemented `src/lib/lp-reconciler.ts` with `CG_LIQUIDITY_EVENTS_DEXES` (`meteora-damm-v2`, `pumpswap`), `CG_LIQUIDITY_EVENTS_MIN_TS` (`2026-05-01T00:00:00Z` = `1777593600`), `supportsCoinGeckoLiquidityEvents`, `reconcileLpPosition`, `calculateLpCostBasis` (FIFO & Weighted Average via constant-product $\sqrt{A \times B}$ LP unit proxy), and `reconcileAndCalculateLpBasis`.
  - Extended `src/lib/types.ts` with `CostBasisMethod` and `LpCostBasisSummary`, and added optional `maker_address` / `tx_from_address` fields to `CoinGeckoLiquidityEventRaw` in `src/lib/coingecko.ts`.
  - Implemented `GET /api/lp-basis` (`src/app/api/lp-basis/route.ts`) with `wallet`, `pool`, `dex`, `firstDepositTs` (defaults to `0` for safe fallback), `method`, and `currentValueUsd` validation.
  - Added 8 unit/integration tests in `tests/lp-reconciler.test.ts` verifying strict DEX/date gate enforcement, zero `/liquidity_events` calls on Raydium/Orca/Meteora-DLMM-v1/pre-May-2026, permanent `ttl_seconds = 0` historical price caching, FIFO vs Weighted Average math, and `GET /api/lp-basis`.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (31/31 passed across all 3 test files), `npm run lint` (0 warnings/errors), `npm run build` (clean production build). Secret scan CLEAN.
- **Next:** Phase 4 (`feat/phase-4-workstation-ui`) can consume `GET /api/treasury/[address]`, `GET /api/lp-basis`, `valueTreasuryHoldings`, `isUsEquityMarketClosed`, and `LpCostBasisSummary` to build `/treasury/[address]`, `LarvWaterfallChart`, `HoldingsAsc820Table`, `LpCostBasisTable`, and `src/lib/export.ts`.

### 2026-12-03 — Phase 3 Merge Confirmed & Phase 4 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/fairbook/pull/3` merged to `main` (`dadcc45`)
- **Summary:**
  - Verified Phase 3 bundle in dedicated worktree `.worktrees/agent-1-phase-3` (with hardlinked `node_modules`): `npx tsc --noEmit` (0 errors), `npm test` (31/31 passed), `npm run lint` (0 warnings/errors), `npm run build` (Next.js 15.5.29 production build passed), secret scan CLEAN.
  - Opened and merged PR #3 into `deyoungjohn/fairbook` `main` (`dadcc45`), fast-forwarded local `fairbook/`, and merged Phase 3 lab docs bundle (`90ba188`).
  - Authored `prompts/agent-1-phase-4.md` for Cloud Agent 1 (`DEC-008`).
- **Next:** Dispatch Cloud Agent 1 on `feat/phase-4-workstation-ui` off `dadcc45`.

### 2026-12-03 — Phase 4: Treasury Workstation UI & Audit Pack Export (Agent 1)
- **PR / Commit:** `fairbook@027aae6` (branch `feat/phase-4-workstation-ui`, branched off `dadcc45`)
- **Summary:**
  - Implemented `src/lib/export.ts` with `ACCOUNTING_DISCLAIMER`, RFC-4180 `generateGaapCsv`, `generateAuditProofJson`, XSS-safe `generatePrintableAuditHtml` (`@media print` PDF), `downloadFile`, and `openPrintableAuditReport`.
  - Extracted pure `calculateLpCostBasis` into `src/lib/lp-cost-basis.ts` (re-exported from `src/lib/lp-reconciler.ts`) so client components compute FIFO/Weighted Avg cost basis without pulling server-only `better-sqlite3`.
  - Created `src/lib/demo-treasury.ts` (`DEMO_HOLDINGS`, `DEMO_LP_FIXTURES`, `buildDemoTreasuryReport`) for deterministic offline fallback when server API keys are not configured.
  - Built `src/components/LarvWaterfallChart.tsx` (responsive SVG + Tailwind waterfall bridge), `src/components/HoldingsAsc820Table.tsx` (Active vs. Quarantined Spam/Dust tabs + live Level 3 lock toggle), `src/components/LpCostBasisTable.tsx` (emerald `CG Liquidity Events` vs. slate `Helius RPC + CG History` pills, FIFO/Weighted Avg toggle, and `/api/lp-basis` form), and `src/components/TreasuryWorkstation.tsx` (`<50ms` client-side recomputation on lock toggle, timestamp picker, and *"Test Weekend Close"* button).
  - Created `/treasury/[address]` (`src/app/treasury/[address]/page.tsx`) and updated `src/app/layout.tsx` navigation links.
  - Added 4 tests in `tests/export.test.ts` covering CSV RFC-4180 escaping, JSON Proof structure, HTML XSS escaping, and `TSLAx`/`SPYx` weekend close Level 1 -> Level 2 downgrade.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (35/35 passed across all 4 test files), `npm run lint` (0 warnings/errors), `npm run build` (clean production build). Secret scan CLEAN.
- **Next:** Phase 5 (`feat/phase-5-merkle-memo-verify`) can wire `src/lib/merkle.ts`, `src/lib/memo.ts`, `AttestMemoButton` (replacing the disabled Phase 5 placeholder in `TreasuryWorkstation.tsx`), `GET /api/verify/[txSig]`, and `/verify/[txSig]`.

### 2026-12-03 — Phase 4 Merge Confirmed & Phase 5 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/fairbook/pull/4` merged to `main` (`ba6834d`)
- **Summary:**
  - Verified Phase 4 bundle in dedicated worktree `.worktrees/agent-1-phase-4` (with hardlinked `node_modules`): `npx tsc --noEmit` (0 errors), `npm test` (35/35 passed), `npm run lint` (0 warnings/errors), `npm run build` (Next.js 15.5.29 production build passed; `/treasury/[address]` 15.1 kB), secret scan CLEAN.
  - Opened and merged PR #4 into `deyoungjohn/fairbook` `main` (`ba6834d`), fast-forwarded local `fairbook/`, and merged Phase 4 lab docs bundle (`9d21d39`).
  - Authored `prompts/agent-1-phase-5.md` for Cloud Agent 1 (`DEC-009`).
- **Next:** Dispatch Cloud Agent 1 on `feat/phase-5-merkle-memo-verify` off `ba6834d`.

### 2026-12-03 — Phase 5: Salted Merkle Tree, Mainnet Solana Memo & Verifier (Agent 1)
- **PR / Commit:** `fairbook@55684c8` (branch `feat/phase-5-merkle-memo-verify`, branched off `ba6834d`)
- **Summary:**
  - Implemented pure Web Crypto salted Merkle tree engine (`src/lib/merkle.ts`) with `canonicalStringify`, `generateSaltHex` / `generateSaltHexAsync`, `sha256Hex` (with Node 18 `webcrypto` fallback), `buildSaltedMerkleTree`, `verifySaltedMerkleProof`, and `buildAuditProofPackage`.
  - Implemented read-only Solana Memo v2 builder & parser (`src/lib/memo.ts`) targeting `MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr` with `<260`-byte `FairbookMemoCert` validation, zero fund-custody/approval instructions, and `extractFairbookMemoFromTransaction` (supporting both `spl-memo` parsed instructions and `logMessages` fallback).
  - Implemented React 19-safe `WalletProvider` & `WalletHeaderButton` (`src/components/WalletProvider.tsx`) supporting Phantom, Solflare, and Backpack without React 18 peer-dep conflicts (`DEC-009`), plus `AttestMemoButton` (`src/components/AttestMemoButton.tsx`) wired into `TreasuryWorkstation.tsx`.
  - Added deterministic `buildDemoAuditProofAndCert` (`src/lib/demo-proof.ts`), `GET /api/verify/[txSig]` (`src/app/api/verify/[txSig]/route.ts`), and `/verify/[txSig]` (`src/app/verify/[txSig]/page.tsx` + `src/components/AuditVerifier.tsx`) with drag-and-drop proof verification, browser Web Crypto recomputation, and **"Simulate 1-Byte Tamper (+$0.01)"** toggle.
  - Updated `src/lib/export.ts` (`generateSaltedAuditProofJson`), `TreasuryWorkstation.tsx`, and `src/app/layout.tsx` (`<WalletProvider>` + `/verify/demo` nav link).
  - Added 9 tests in `tests/merkle.test.ts` covering canonical serialization, deterministic vs. random nonces, 1-byte tamper rejection, empty/odd/even trees, `<260`-byte memo certs, `spl-memo` instruction & log parsing, and `/api/verify/demo`.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (44/44 passed across all 5 test files), `npm run lint` (0 warnings/errors), `npm run build` (clean production build). Secret scan CLEAN.
- **Next:** Phase 6 (`feat/phase-6-leaderboard`) can implement `GET /api/leaderboard`, pre-cached `leaderboard_snapshots` + CoinGecko Public Treasuries benchmark, `LeaderboardTable`, and the `/` landing page.

### 2026-12-03 — Phase 5 Merge Confirmed & Phase 6 Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/fairbook/pull/5` merged to `main` (`fd9f5fe`)
- **Summary:**
  - Verified Phase 5 bundle in dedicated worktree `.worktrees/agent-1-phase-5` (with hardlinked `node_modules`): `npx tsc --noEmit` (0 errors), `npm test` (44/44 passed), `npm run lint` (0 warnings/errors), `npm run build` (Next.js 15.5.29 production build passed), secret scan & zero-fund-custody audit CLEAN.
  - Opened and merged PR #5 into `deyoungjohn/fairbook` `main` (`fd9f5fe`), fast-forwarded local `fairbook/`, and merged Phase 5 lab docs bundle (`345918c`).
  - Authored `prompts/agent-1-phase-6.md` for Cloud Agent 1 (`DEC-010`).
- **Next:** Dispatch Cloud Agent 1 on `feat/phase-6-leaderboard` off `fd9f5fe`.

### 2026-12-03 — Phase 6: Public Solana DAO Spot-vs.-LARV Leaderboard & Corporate Benchmark (Agent 1)
- **PR / Commit:** `fairbook@766e61e` (branch `feat/phase-6-leaderboard`, branched off `fd9f5fe`)
- **Summary:**
  - Extended `src/lib/types.ts` with `LeaderboardDaoRow`, `LeaderboardAggregates`, `CorporateTreasuryBenchmark`, `LeaderboardApiResponse`, `LeaderboardDataSource`, and `CorporateBenchmarkSource`.
  - Implemented `src/lib/leaderboard.ts` backed by SQLite `leaderboard_snapshots` (`upsertLeaderboardSnapshot`, `getLeaderboardSnapshots`) and `data/dao-watchlist.json`, with deterministic 12-DAO seeded fallback (`buildSeededLeaderboardSnapshots`), CoinGecko Public Treasuries corporate benchmark (`fetchPublicTreasuries('solana' | 'bitcoin')` with `getSeededCorporateBenchmarks` fallback), `computeLeaderboardAggregates`, `refreshLeaderboardSnapshots`, and `getLeaderboardData`.
  - Added `GET /api/leaderboard` (`src/app/api/leaderboard/route.ts`, supporting `?refresh=1` when keys are configured) and CLI script `scripts/refresh-leaderboard.ts`.
  - Built `src/components/LeaderboardTable.tsx` (hero wallet search with base58 validation, 3 sample DAO buttons, `/verify/demo` link, headline Spot-vs.-LARV insight banner + **"Copy Insight Card"** clipboard button, sortable Solana DAO table with Realizable Ratio & ASC 820 L1/L2/L3 bars, and Corporate Public Treasuries Benchmark tab) and server-rendered `src/app/page.tsx` (`force-dynamic`).
  - Added 4 tests in `tests/leaderboard.test.ts` covering SQLite snapshot CRUD & conflict updates, 12-DAO seeded completeness & L1/L2/L3 sum, aggregate math, and `GET /api/leaderboard` HTTP `200` offline fallback.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (48/48 passed across all 6 test files), `npm run lint` (0 warnings/errors), `npm run build` (clean production build). Secret scan CLEAN.
- **Next:** Phase 7 (`chore/phase-7-qa-submission` by Orchestrator) — fresh-clone verification, full `git log -p` secret scan, README polish, mainnet live `spl-memo` test, 3-minute demo video, and Superteam submission.

### 2026-12-03 — Phase 6 Merge Confirmed & Phase 7 QA/Polish Dispatched (Orchestrator)
- **PR / Commit:** `https://github.com/deyoungjohn/fairbook/pull/6` merged to `main` (`0cd543d`)
- **Summary:**
  - Verified Phase 6 bundle in dedicated worktree `.worktrees/agent-1-phase-6` (with hardlinked `node_modules`): `npx tsc --noEmit` (0 errors), `npm test` (48/48 passed across 6 test files), `npm run lint` (0 warnings/errors), `npm run build` (Next.js 15.5.29 production build succeeded across all 7 routes), secret scan CLEAN.
  - Opened and merged PR #6 into `deyoungjohn/fairbook` `main` (`0cd543d`), fast-forwarded local `fairbook/`, and merged Phase 6 lab docs bundle (`dcf830a`).
  - Authored `prompts/agent-1-phase-7.md` for Cloud Agent 1 (`DEC-011`) to polish `README.md` (CoinGecko endpoint map, DEX coverage note, verification guide, P2 roadmap), add a secret-scan npm script, and run final QA smoke tests.
- **Next:** Dispatch Cloud Agent 1 on `chore/phase-7-qa-submission` off `0cd543d`.

### 2026-12-03 — Phase 7: QA, Judge-Ready README, Secret Guard & Submission Polish (Agent 1)
- **PR / Commit:** `fairbook@696908e` (branch `chore/phase-7-qa-submission`, branched off `0cd543d`)
- **Summary:**
  - Replaced minimal `README.md` with a judge-ready guide covering overview, fresh-clone quickstart (Zero-Key Demo Mode + Live Mode), CoinGecko Analyst API endpoint map & SQLite TTL discipline table, Solana DEX coverage note (`FL-001` strict `meteora-damm-v2`/`pumpswap` + `>= 2026-05-01T00:00:00Z` gate), 6-step ASC 820 & LARV methodology + off-hours tokenized equity rule, mainnet Solana Memo & 1-byte tamper verification guide, security / zero-fund-custody / accounting disclaimer, and P2 roadmap.
  - Added zero-dependency secret-scan script `scripts/secret-scan.mjs` and `"check:secrets": "node scripts/secret-scan.mjs"` in `package.json`, scanning all tracked git files for `.env*`, real `CG-...` keys, hardcoded Helius URL keys, PEM/64-byte keypair arrays, and `NEXT_PUBLIC_COINGECKO`/`NEXT_PUBLIC_HELIUS` leaks.
  - Added `tests/e2e-smoke.test.ts` (5 end-to-end offline smoke tests covering `/api/leaderboard`, weekday vs. Saturday weekend close + lock toggle + waterfall conservation, salted Merkle proof -> `<260`-byte read-only `spl-memo` tx -> clean verify & `+$0.01` tamper rejection, `/api/verify/demo`, and `ACCOUNTING_DISCLAIMER` in CSV/HTML exports).
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (53/53 passed across all 7 test files), `npm run lint` (0 warnings/errors), `npm run check:secrets` (`OK: zero secrets detected across 54 tracked files.`), `npm run build` (clean Next.js 15 production build).
- **Next:** Orchestrator PR #7 merge, final deployment / live mainnet `spl-memo` test, 3-minute demo video recording, and Superteam Earn submission.

### 2026-12-04 — Cloud-Mode Adoption & GitHub Actions CI Added (Agent 1)
- **PR / Commit:** `fairbook@f6b666a` (branch `chore/phase-7-qa-submission`), `fairbook-lab` branch `chore/phase-7-cloud-mode`
- **Summary:**
  - Adopted `Cloud-Mode` workflow with human operator as Orchestrator (`~/Projects/fairbook-lab`, `~/Projects/fairbook-lab/fairbook`, `/mnt/c/users/dell/downloads`).
  - Added `.github/workflows/ci.yml` to `fairbook` (Node 20 CI: `npm ci`, `tsc --noEmit`, `npm test`, `npm run lint`, `npm run check:secrets`, `npm run build`) so `apply-fairbook-bundles.sh` automatically gates and merges PRs on green CI.
  - Added `scripts/fetch-fairbook-bundles.sh` and `scripts/apply-fairbook-bundles.sh` to `fairbook-lab/scripts/`.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (53/53 passed), `npm run lint` (0 warnings/errors), `npm run check:secrets` (0 secrets across 55 tracked files), `npm run build` (clean production build).

### 2026-12-04 — Live CoinGecko Analyst + Helius Smoke Test CLI (Agent 1)
- **PR / Commit:** `fairbook` branch `feat/live-coingecko-smoke-test` (off `c2e56e6`), `fairbook-lab` branch `chore/live-smoke-memory` (off `8dd6e19`)
- **Summary:**
  - Added zero-dependency `scripts/live-smoke-test.mjs` (`npm run smoke:live`) to exercise all 6 live CoinGecko Analyst endpoints plus optional Helius DAS `getAssetsByOwner` against local `.env.local` (never printing secrets).
  - Updated `scripts/refresh-leaderboard.ts` to auto-load `.env.local` for standalone CLI runs.
- **Verification:** `npx tsc --noEmit` (0 errors), `npm test` (53/53 passed), `npm run lint` (0 warnings/errors), `npm run check:secrets` (0 secrets across 56 tracked files), `npm run build` (clean).

## UI Overhaul & Design System (`feat/ui-overhaul-design-system`)
- Extracted `DESIGN.md` from `UI/ref/landing-page.webp` (Light-first `#f9f9f9` / `#ffffff` / `#f5f8ff` with `#057bfc` → `#2467fd` azure-cobalt accents, `Inter` + `Instrument Serif` italic display accents, and dark counterpart `#0b0f17` / `#111827`).
- Restructured routes into external (`/`, `/user-guide`, `/docs`) and in-app (`/app`, `/app/workstation`, `/app/verifier`) while keeping `/treasury/[address]` and `/verify/[txSig]` working.
- Wired rectangle bottom-up View Transitions `ThemeToggle` (`src/components/motion/ThemeToggle.tsx`) and official `fairbook-black.svg` / `fairbook-white.svg` brand marks.
- Verified: `tsc --noEmit`, 53/53 Vitest tests, `next lint`, `check:secrets`, `next build`, and HTTP 200 SSR across all 6 routes.

## Bundle Push Guardrail (`FL-007` — Never Repeat)
- **Root Cause:** `git push -u origin "$BRANCH" --force-with-lease` fails with `(stale info)` whenever `origin/$BRANCH` already exists on GitHub and `apply-fairbook-bundles.sh` only ran `git fetch origin main` instead of fetching the target branch.
- **Permanent Fix (2 layers):**
  1. `scripts/apply-fairbook-bundles.sh` now runs `git fetch origin --prune` and `git fetch origin "$BRANCH" 2>/dev/null || true` before `--force-with-lease`.
  2. When shipping a follow-up bundle after a previous branch was already applied/pushed, ALWAYS cut a new unique branch name (e.g. `fix/ui-overhaul-v2`) instead of reusing a previously pushed branch ref.
