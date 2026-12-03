# Cloud Agent 1 — Phase 3: DEX-Gated LP Cost-Basis Reconciler

You are **Agent 1**, a cloud engineering agent working on **Fairbook** (a Solana DAO & digital-asset treasury fair-value & LARV analytics platform for the Long Tail: CoinGecko API Hackathon on Solana).

---

## 1. Mandatory Reading (Read First!)

Clone or pull both repositories:
- **Lab Repo (Docs/Memory/Handoffs):** `https://github.com/deyoungjohn/fairbook-lab` (branch: `main`)
- **Code Repo (Public App):** `https://github.com/deyoungjohn/fairbook` (branch: `main`, base SHA: `b13286e`)

Before writing any code, read these files in `fairbook-lab`:
1. `AGENTS.md` — **Hard rules (MUST follow without exception)**
2. `ORCHESTRATOR.md` — Architectural & stack decisions (`DEC-XXX`)
3. `BUILD_PLAN.md` — Phased roadmap
4. `MEMORY.md` — Current state and Phase 1–2 exported contracts
5. `FRICTION_LOG.md` — Known pitfalls and API guardrails (especially **`FL-001`**)
6. `fairbook_engineering_blueprint.md` — Full P1 technical specification (especially §1 & §4.1)
7. `handoffs/agent-2-phase-2.md` — Phase 2 handoff notes

---

## 2. Hard Rules Reminder

- **Rule 1 (CRITICAL):** NEVER push directly to `main` on `deyoungjohn/fairbook`. Work on branch `feat/phase-3-lp-reconciler` branched off `main` (`b13286e`).
- **Governance Files Are Orchestrator-Only:** NEVER edit `AGENTS.md`, `ORCHESTRATOR.md`, or `Order.md`.
- **Zero Secrets:** NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, or `.env.local`. All CoinGecko & Helius calls remain strictly server-side.
- **Strict Scope Lock (CRITICAL — `FL-001`):**
  - Call CoinGecko `/onchain/networks/solana/pools/{pool}/liquidity_events` **ONLY** when `dexId ∈ {'meteora-damm-v2', 'pumpswap'}` **AND** `firstDepositTs >= 2026-05-01T00:00:00Z` (`1777593600`).
  - All Raydium, Orca, Meteora DLMM v1, and ANY pre-2026-05-01 LP positions MUST route through Helius Enhanced Transactions (`parseHeliusLpTransactions`) + CoinGecko historical pricing (`fetchHistoricalPriceUsd`).
  - Do NOT build Phase 4 UI components or Phase 5 Merkle/Memo yet. Keep all 23 existing tests passing!

---

## 3. Phase 3 Deliverables (in `deyoungjohn/fairbook`, branch `feat/phase-3-lp-reconciler`)

### 3.1 Complete `parseHeliusLpTransactions` in `src/lib/helius.ts`
Replace the Phase 1 stub `parseHeliusLpTransactions(walletAddress, poolAddress, options)` with a real, testable Helius Enhanced Transactions parser:
- Endpoint: `GET https://api.helius.xyz/v0/addresses/${encodeURIComponent(walletAddress)}/transactions?api-key=${encodeURIComponent(apiKey)}&limit=100` (using server-only `HELIUS_API_KEY`, with pluggable `fetchFn` for offline unit tests).
- Filter transactions interacting with `poolAddress` (check `accountData`, `tokenTransfers`, or `instructions` accounts) and classify liquidity events:
  - Support Helius transaction `type` values such as `ADD_LIQUIDITY`, `REMOVE_LIQUIDITY`, `WITHDRAW_LIQUIDITY`, or fallback detection from `tokenTransfers` (wallet sends two pool tokens -> `'add'`; wallet receives two pool tokens -> `'remove'`).
  - Extract `txHash` (`signature`), `timestamp` (Unix seconds), `kind: 'add' | 'remove'`, `tokenASymbol`, `tokenAAmount`, `tokenBSymbol`, `tokenBAmount`, plus `tokenACgId` and `tokenBCgId` (using a clean mint-to-CoinGecko-ID lookup table for core Solana tokens like SOL/USDC/USDT/mSOL/JitoSOL/JUP/BONK + tokenized equities from `data/tokenized-equities.json`, falling back gracefully if unknown).
  - Throw `MissingProviderKeyError('Helius', ...)` if key is missing and `HeliusApiError` on non-OK HTTP responses.
  - Sort returned events chronologically ascending by `timestamp`.

### 3.2 DEX-Gated LP Cost-Basis Reconciler (`src/lib/lp-reconciler.ts`)
Implement the blueprint's §4.1 reconciler and accounting engine:
1. **Strict DEX/Date Gate Helpers:**
   - Export `CG_LIQUIDITY_EVENTS_DEXES = new Set(['meteora-damm-v2', 'pumpswap'])`.
   - Export `CG_LIQUIDITY_EVENTS_MIN_TS = Math.floor(Date.parse('2026-05-01T00:00:00Z') / 1000)` (`1777593600`).
   - Export `supportsCoinGeckoLiquidityEvents(dexId: string, firstDepositTs: number): boolean` (normalizes `dexId.trim().toLowerCase()`, enforces exact set membership + `firstDepositTs >= CG_LIQUIDITY_EVENTS_MIN_TS`).
2. **`reconcileLpPosition(pos: LpPositionInput, options?)`**
   - Validates `pos.walletAddress` and `pos.poolAddress` as Solana `PublicKey`s.
   - If `supportsCoinGeckoLiquidityEvents(pos.dexId, pos.firstDepositTs)` is `true`:
     - Calls `fetchPoolLiquidityEvents(pos.poolAddress, cgOptions)`.
     - Optionally filters by `walletAddress` if event payload carries a maker/sender address (keep all pool events if raw CoinGecko payload omits maker, or match case-sensitively when present).
     - Maps every event to `NormalizedLpEvent` with `pricingSource: 'coingecko_liquidity_events'`.
   - Otherwise (Raydium, Orca, Meteora DLMM v1, or ANY `firstDepositTs < 2026-05-01T00:00:00Z`):
     - **NEVER calls `fetchPoolLiquidityEvents`** (zero HTTP 400 guarantee!).
     - Calls `parseHeliusLpTransactions(pos.walletAddress, pos.poolAddress, heliusOptions)`.
     - Prices each event's `tokenAAmount` and `tokenBAmount` at `ev.timestamp` via `fetchHistoricalPriceUsd(ev.tokenACgId, ev.timestamp, cgOptions)` and `fetchHistoricalPriceUsd(ev.tokenBCgId, ev.timestamp, cgOptions)` (which caches permanently with `ttl_seconds = 0`).
     - Computes `totalUsdValue = ev.tokenAAmount * priceA + ev.tokenBAmount * priceB` and sets `pricingSource: 'helius_rpc_plus_cg_history'`.
   - Sorts normalized events chronologically ascending by `timestamp`.
3. **Cost-Basis Accounting Engine (`calculateLpCostBasis(events, method, currentPositionValueUsd?)`)**
   - Support `CostBasisMethod = 'fifo' | 'weighted_avg'`.
   - Process chronologically sorted `'add'` and `'remove'` events:
     - Each `'add'` adds a deposit lot (track USD basis & share/unit proxy; if LP units aren't explicitly provided, track proportional fraction of cumulative deposited USD or token-pair units cleanly and deterministically).
     - **FIFO (`'fifo'`):** On `'remove'`, consume oldest deposit lots first to compute `realizedCostBasisUsd`, `realizedProceedsUsd`, `realizedPnlUsd`, and `remainingCostBasisUsd`.
     - **Weighted Average (`'weighted_avg'`):** On `'remove'`, consume cost basis proportionally at the running weighted-average cost ratio across active lots.
   - Return a structured `LpCostBasisSummary` (add cleanly to `src/lib/types.ts`):
     - `method: CostBasisMethod`
     - `events: NormalizedLpEvent[]`
     - `pricingSource: LpPricingSource`
     - `totalAddedUsd: number`
     - `totalRemovedUsd: number`
     - `remainingCostBasisUsd: number`
     - `realizedPnlUsd: number`
     - `unrealizedPnlUsd: number | null` (when `currentPositionValueUsd` is provided: `currentPositionValueUsd - remainingCostBasisUsd`)
     - `eventCount: number`
     - `scopeNote: string` (explaining whether `CG Liquidity Events` or `Helius RPC + CG History` was used and why).

### 3.3 LP Basis API Route (`src/app/api/lp-basis/route.ts`)
Implement `GET /api/lp-basis`:
- Query parameters:
  - `wallet` (required, valid Solana `PublicKey`)
  - `pool` (required, valid Solana `PublicKey`)
  - `dex` (required, non-empty string, e.g. `meteora-damm-v2`, `pumpswap`, `raydium`, `orca`)
  - `firstDepositTs` (optional Unix seconds integer or ISO date string; defaults to `0` so unknown dates safely take the Helius + CG History fallback and never trigger HTTP 400!)
  - `method` (optional: `'fifo' | 'weighted_avg'`, default `'fifo'`; return `400` if invalid)
  - `currentValueUsd` (optional non-negative number for unrealized PnL)
- Validation & error handling:
  - Missing/invalid `wallet`, `pool`, `dex`, `firstDepositTs`, or `method` -> HTTP `400` JSON error.
  - Missing `COINGECKO_API_KEY` or `HELIUS_API_KEY` -> HTTP `503` JSON error.
  - Upstream API error -> HTTP `502` JSON error.
- Returns `200` JSON with `{ walletAddress, poolAddress, dexId, firstDepositTs, ...LpCostBasisSummary }`.

### 3.4 Unit & Integration Tests (`tests/lp-reconciler.test.ts`)
Write comprehensive offline Vitest tests (using `:memory:` SQLite and mocked `fetch`):
1. **Strict DEX/Date Gate Tests (Zero HTTP 400 Guarantee):**
   - `meteora-damm-v2` with `2026-05-01T00:00:00Z` -> calls `/liquidity_events`, badges `'coingecko_liquidity_events'`.
   - `pumpswap` with `2026-06-15T12:00:00Z` -> calls `/liquidity_events`, badges `'coingecko_liquidity_events'`.
   - `meteora-damm-v2` with `2026-04-30T23:59:59Z` (1 second before cutoff!) -> does **NOT** call `/liquidity_events`; uses Helius + CG History, badges `'helius_rpc_plus_cg_history'`.
   - `raydium` with `2026-08-01T00:00:00Z` -> does **NOT** call `/liquidity_events`; uses Helius + CG History.
   - `orca` with `2026-08-01T00:00:00Z` -> does **NOT** call `/liquidity_events`; uses Helius + CG History.
   - `meteora-dlmm-v1` with `2026-08-01T00:00:00Z` -> does **NOT** call `/liquidity_events`; uses Helius + CG History.
2. **Helius Enhanced Transactions Parser (`parseHeliusLpTransactions`):**
   - Correctly parses `ADD_LIQUIDITY` and `REMOVE_LIQUIDITY` transactions for the target pool and ignores unrelated transactions.
   - Prices historical deposits/withdrawals via `fetchHistoricalPriceUsd` and caches permanently (`ttl_seconds = 0`).
3. **FIFO vs Weighted Average Cost-Basis Math:**
   - Multi-lot add/add/partial-remove scenario proving FIFO and Weighted Average produce distinct, mathematically exact `remainingCostBasisUsd`, `realizedPnlUsd`, and `unrealizedPnlUsd`.
4. **`GET /api/lp-basis` Route Integration:**
   - Returns `400` on missing/invalid `wallet`, `pool`, `dex`, or `method`.
   - Returns `200` with `pricingSource: 'coingecko_liquidity_events'` for eligible `pumpswap` post-May 2026 pool.
   - Returns `200` with `pricingSource: 'helius_rpc_plus_cg_history'` for `raydium` pool (asserting zero calls to `/liquidity_events`).

---

## 4. Verification Checklist (Run Before Handoff)

1. In `fairbook` (on branch `feat/phase-3-lp-reconciler`):
   - `npx tsc --noEmit` passes with 0 errors
   - `npm test` passes with 0 failures (ALL 3 test files: `cache-and-proxy.test.ts`, `valuation.test.ts`, `lp-reconciler.test.ts`)
   - `npm run lint` passes with 0 warnings/errors
   - `npm run build` passes with 0 errors
   - Secret scan (`git diff main | grep -iE "CG-|api_key|secret|private_key"`) confirms zero leaked secrets
2. In `fairbook-lab` (on `main`):
   - Append your Phase 3 entry to `MEMORY.md`
   - Log any bugs/quirks/wrong assumptions in `FRICTION_LOG.md` (`FL-XXX` format)
   - Write `handoffs/agent-1-phase-3.md` with exact verification commands/outputs, files changed, exported contracts, and notes for Phase 4.

---

## 5. Cloud Agent Bundle Handoff Protocol

1. **In `deyoungjohn/fairbook`:**
   - Commit cleanly on `feat/phase-3-lp-reconciler` (branched off latest `main` `b13286e`).
   - Export bundle: `git bundle create fairbook-phase-3.bundle main..HEAD`
2. **In `deyoungjohn/fairbook-lab`:**
   - Commit updates locally on `main` (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/agent-1-phase-3.md`).
   - Export bundle: `git bundle create fairbook-lab-agent-1-phase-3.bundle origin/main..HEAD`
3. Package `fairbook-phase-3.bundle`, `fairbook-lab-agent-1-phase-3.bundle`, and `agent-1-phase-3-handoff.md` into `fairbook-phase-3-handoff.zip`.
