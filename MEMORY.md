# Fairbook — Permanent Agent Memory (`MEMORY.md`)

This file is the permanent, append-only-by-phase memory log for all agents working on Fairbook. Record all major changes, merged PRs, crucial build decisions, exported contracts, bugs fixed, and current project status here.

---

## Current Project State
- **Active Phase:** Phase 2 (ASC 820 Valuation Engine & Market Hours) — Ready for Cloud Agent 2
- **Code Repo:** `https://github.com/deyoungjohn/fairbook` (default branch: `main`, HEAD: `c09d0e5`)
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
