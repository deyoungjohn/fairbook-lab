# Cloud Agent 1 — Phase 6: Public Solana DAO Spot-vs.-LARV Leaderboard & Corporate Benchmark

You are **Agent 1**, a cloud engineering agent working on **Fairbook** (a Solana DAO & digital-asset treasury fair-value & LARV analytics platform for the Long Tail: CoinGecko API Hackathon on Solana).

---

## 1. Mandatory Reading (Read First!)

Clone or pull both repositories:
- **Lab Repo (Docs/Memory/Handoffs):** `https://github.com/deyoungjohn/fairbook-lab` (branch: `main`)
- **Code Repo (Public App):** `https://github.com/deyoungjohn/fairbook` (branch: `main`, base SHA: `fd9f5fe`)

Before writing any code, read these files in `fairbook-lab`:
1. `AGENTS.md` — **Hard rules (MUST follow without exception)**
2. `ORCHESTRATOR.md` — Architectural & stack decisions (`DEC-001`–`DEC-010`)
3. `BUILD_PLAN.md` — Phased roadmap
4. `MEMORY.md` — Current state and Phase 1–5 exported contracts
5. `FRICTION_LOG.md` — Known pitfalls and API guardrails (`FL-XXX`)
6. `fairbook_engineering_blueprint.md` — Full P1 technical specification (especially §5.1 Landing Page & §3 Public Treasuries)
7. `handoffs/agent-1-phase-5.md` — Phase 5 handoff notes

---

## 2. Hard Rules Reminder

- **Rule 1 (CRITICAL):** NEVER push directly to `main` on `deyoungjohn/fairbook`. Work on branch `feat/phase-6-leaderboard` branched off `main` (`fd9f5fe`).
- **Governance Files Are Orchestrator-Only:** NEVER edit `AGENTS.md`, `ORCHESTRATOR.md`, or `Order.md`.
- **Zero Secrets:** NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, private keys, or `.env.local`. All CoinGecko & Helius calls remain strictly server-side (`src/lib/*`, `src/app/api/*`).
- **Zero New Dependencies:** Use existing packages (`better-sqlite3`, `@solana/web3.js`, Tailwind CSS, Next.js 15) so `package-lock.json` stays unchanged. Keep all 44 existing tests passing!
- **Strict Scope Lock:** Implement ONLY Phase 6 deliverables below (Phase 7 QA/submission is handled by the Orchestrator).

---

## 3. Phase 6 Deliverables (in `deyoungjohn/fairbook`, branch `feat/phase-6-leaderboard`)

### 3.1 Leaderboard Data Engine & SQLite Persistence (`src/lib/leaderboard.ts`)
Server-only module backed by `src/lib/db.ts` (`leaderboard_snapshots` table) and `data/dao-watchlist.json`:
1. **Types** (export from `src/lib/types.ts` or `src/lib/leaderboard.ts`):
   - `LeaderboardDaoRow`: `{ address, label, category, spotUsd, larvUsd, haircutUsd, haircutPct, realizableRatio, level1Pct, level2Pct, level3Pct, anomalousFlags, offHoursDowngrades, updatedAt, dataSource: 'sqlite_live' | 'seeded_demo' }`
   - `LeaderboardAggregates`: `{ treasuryCount, totalSpotUsd, totalLarvUsd, totalHaircutUsd, aggregateHaircutPct, aggregateRealizableRatio, totalAnomalousFlags }`
   - `CorporateTreasuryBenchmark`: `{ name, symbol, country, coinId: 'solana' | 'bitcoin', totalHoldings, totalEntryValueUsd, totalCurrentValueUsd, percentageOfTotalSupply }`
   - `LeaderboardApiResponse`: `{ daos: LeaderboardDaoRow[], aggregates: LeaderboardAggregates, corporateBenchmarks: CorporateTreasuryBenchmark[], dataSource: 'sqlite_live' | 'seeded_demo', corporateSource: 'coingecko_live' | 'seeded_benchmark', updatedAt: string, warnings: string[] }`
2. **SQLite `leaderboard_snapshots` CRUD:**
   - `upsertLeaderboardSnapshot(row: LeaderboardDaoRow, snapshotPayload: unknown, dbPath?: string): void`
   - `getLeaderboardSnapshots(dbPath?: string): LeaderboardDaoRow[]`
3. **Deterministic Seeded Fallback (`buildSeededLeaderboardSnapshots()` & `getSeededCorporateBenchmarks()`):**
   - Covers all **12 verified public Solana treasuries** in `data/dao-watchlist.json` with realistic, differentiated Spot NAV vs. LARV haircuts, ASC 820 L1/L2/L3 percentages summing to 100%, and Anomalous Flags so `/` renders an authentic, compelling Analytics-track story in `<500ms` even when `.env.local` has no live API keys!
   - Deterministic corporate public-treasury benchmark fallback (`solana` & `bitcoin` public companies) when `COINGECKO_API_KEY` is unset.
4. **Live Refresh (`refreshLeaderboardSnapshots(options?)`):**
   - Iterates `data/dao-watchlist.json`, calls `buildTreasuryReport(entry.address, options)`, maps valuation summary into `LeaderboardDaoRow`, and upserts into `leaderboard_snapshots`. Collects per-address errors as non-fatal `warnings` so one upstream hiccup never breaks the batch.
5. **Main Read Function (`getLeaderboardData(options?)`):**
   - Reads `leaderboard_snapshots` from SQLite; if empty, falls back to `buildSeededLeaderboardSnapshots()`.
   - Fetches CoinGecko Public Treasuries (`fetchPublicTreasuries('solana')` and `fetchPublicTreasuries('bitcoin')`, cached 6 hours in `cg_cache`), falling back gracefully to `getSeededCorporateBenchmarks()` if `COINGECKO_API_KEY` is missing or upstream fails.
   - Computes `computeLeaderboardAggregates(daos)` and returns `LeaderboardApiResponse`.

### 3.2 Leaderboard API Route (`src/app/api/leaderboard/route.ts`) & Refresh Script (`scripts/refresh-leaderboard.ts`)
1. `GET /api/leaderboard`:
   - Calls `getLeaderboardData()`.
   - If `?refresh=1` is passed and `COINGECKO_API_KEY` + `HELIUS_API_KEY` are configured, triggers `refreshLeaderboardSnapshots()` before reading; otherwise appends a friendly warning and serves cached/seeded data cleanly with HTTP `200`.
2. `scripts/refresh-leaderboard.ts`:
   - Standalone CLI script that calls `refreshLeaderboardSnapshots()` and logs refreshed count, total Spot NAV, total LARV, and aggregate haircut %.

### 3.3 Public Solana DAO Spot-vs.-LARV Leaderboard UI (`src/components/LeaderboardTable.tsx` & `src/app/page.tsx`)
1. `src/components/LeaderboardTable.tsx` (`'use client'`):
   - **Hero Search Strip:**
     - Single clean input: *"Paste any Solana treasury or Squads multisig address"* with inline Solana base58 validation and **"Audit Treasury"** button navigating to `/treasury/[address]`.
     - **1-click sample buttons** for 3 featured treasuries from `data/dao-watchlist.json` (e.g., *Marinade Treasury Reserve*, *Jupiter JupUSD Reserves*, *Jito Restaking Vault*) plus a direct link to the **1-Byte Tamper Verifier (`/verify/demo`)**.
   - **Headline Insight Banner (Analytics Track Polish):**
     - *"Across {N} public Solana treasuries, ${X}M in headline Spot NAV shrinks to ${Y}M in Liquidity-Adjusted Realizable Value ({Z}% haircut)."*
     - **"Copy Insight Card"** button that copies a concise, shareable X/Twitter-ready summary (headline stats + top haircut callout + Fairbook link) to the clipboard with instant `"Copied Insight Card!"` confirmation state.
     - Displays clean data-source pill (`Live SQLite Cache` vs. `Seeded Demo Snapshot`).
   - **Two Interactive Tabs:**
     - **Tab 1 — Solana DAO Treasuries (12):**
       - Sort controls (click column headers or sort pills): **Spot NAV**, **Realizable LARV**, **Haircut (%)**, **Realizable Ratio**, **Anomalous Flags** (default sorted by Spot NAV desc).
       - Columns: **Treasury** (label, category pill, truncated address), **Spot NAV**, **Realizable LARV**, **Haircut (%)**, **Realizable Ratio Bar** (visual emerald/amber/rose bar), **ASC 820 L1 / L2 / L3 Bar** (stacked emerald/amber/rose bar with tooltip/legend), **Anomalous Flags**, and **Open Audit** button linking to `/treasury/[address]`.
     - **Tab 2 — Corporate Public Treasuries Benchmark (CoinGecko):**
       - Side-by-side comparison card contrasting Aggregate Solana DAO Realizable Ratio against CoinGecko Public Treasuries (`SOL` & `BTC` public corporate treasuries) + clean table of public companies (Company, Ticker, Country, Asset, Total Holdings, Current Value USD, % Supply).
2. `src/app/page.tsx`:
   - Server Component (`export const dynamic = 'force-dynamic'`) calling `getLeaderboardData()` directly on the server and passing `initialData` to `<LeaderboardTable initialData={data} />` so `/` loads in `<500ms` with zero client loading flash!

### 3.4 Unit & Integration Tests (`tests/leaderboard.test.ts`)
Write offline Vitest tests (using `:memory:` SQLite and mocked `fetch`):
- `upsertLeaderboardSnapshot` & `getLeaderboardSnapshots`: verifies round-trip SQLite persistence and update-on-conflict.
- `buildSeededLeaderboardSnapshots`: verifies all 12 `data/dao-watchlist.json` addresses are present, `larvUsd <= spotUsd`, `0 <= realizableRatio <= 1`, and `level1Pct + level2Pct + level3Pct` sums to `100` (within 0.2 rounding tolerance).
- `computeLeaderboardAggregates`: verifies exact Spot, LARV, Haircut USD/%, and Realizable Ratio math.
- `GET /api/leaderboard`: verifies HTTP `200`, 12 DAO rows, aggregate stats, and corporate benchmarks returned cleanly even when API keys are unset.

---

## 4. Verification Checklist (Run Before Handoff)

1. In `fairbook` (on branch `feat/phase-6-leaderboard`):
   - `npx tsc --noEmit` passes with 0 errors
   - `npm test` passes with 0 failures (ALL 6 test files: `cache-and-proxy.test.ts`, `valuation.test.ts`, `lp-reconciler.test.ts`, `export.test.ts`, `merkle.test.ts`, `leaderboard.test.ts`)
   - `npm run lint` passes with 0 warnings/errors
   - `npm run build` passes with 0 errors (all routes `/`, `/treasury/[address]`, `/verify/[txSig]`, `/api/leaderboard`, `/api/treasury/[address]`, `/api/lp-basis`, `/api/verify/[txSig]` build cleanly)
   - Secret scan (`git diff main | grep -iE "CG-|api_key|secret|private_key"`) confirms zero leaked secrets
2. In `fairbook-lab` (on `main`):
   - Append your Phase 6 entry to `MEMORY.md`
   - Log any bugs/quirks/wrong assumptions in `FRICTION_LOG.md` (`FL-XXX` format)
   - Write `handoffs/agent-1-phase-6.md` with exact verification commands/outputs, files changed, exported contracts, and notes for Phase 7 QA & submission.

---

## 5. Cloud Agent Bundle Handoff Protocol

1. **In `deyoungjohn/fairbook`:**
   - Commit cleanly on `feat/phase-6-leaderboard` (branched off latest `main` `fd9f5fe`).
   - Export bundle: `git bundle create fairbook-phase-6.bundle main..HEAD`
2. **In `deyoungjohn/fairbook-lab`:**
   - Commit updates locally on `main` (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/agent-1-phase-6.md`).
   - Export bundle: `git bundle create fairbook-lab-agent-1-phase-6.bundle origin/main..HEAD`
3. Package `fairbook-phase-6.bundle`, `fairbook-lab-agent-1-phase-6.bundle`, and `agent-1-phase-6-handoff.md` into `fairbook-phase-6-handoff.zip`.
