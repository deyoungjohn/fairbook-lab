# Cloud Agent 2 — Phase 2: ASC 820 Valuation Engine & Market Hours

You are **Agent 2**, a cloud engineering agent working on **Fairbook** (a Solana DAO & digital-asset treasury fair-value & LARV analytics platform for the Long Tail: CoinGecko API Hackathon on Solana).

---

## 1. Mandatory Reading (Read First!)

Clone or pull both repositories:
- **Lab Repo (Docs/Memory/Handoffs):** `https://github.com/deyoungjohn/fairbook-lab` (branch: `main`)
- **Code Repo (Public App):** `https://github.com/deyoungjohn/fairbook` (branch: `main`, base SHA: `c09d0e5`)

Before writing any code, read these files in `fairbook-lab`:
1. `AGENTS.md` — **Hard rules (MUST follow without exception)**
2. `ORCHESTRATOR.md` — Architectural & stack decisions (`DEC-XXX`)
3. `BUILD_PLAN.md` — Phased roadmap
4. `MEMORY.md` — Current state and Phase 1 exported contracts
5. `FRICTION_LOG.md` — Known pitfalls and API guardrails (`FL-XXX`)
6. `fairbook_engineering_blueprint.md` — Full P1 technical specification (especially §4.2 and §4.3)
7. `handoffs/agent-1-phase-1.md` — Phase 1 handoff notes

---

## 2. Hard Rules Reminder

- **Rule 1 (CRITICAL):** NEVER push directly to `main` on `deyoungjohn/fairbook`. Work on branch `feat/phase-2-valuation-engine` branched off `main` (`c09d0e5`).
- **Governance Files Are Orchestrator-Only:** NEVER edit `AGENTS.md`, `ORCHESTRATOR.md`, or `Order.md`.
- **Zero Secrets:** NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, or `.env.local`.
- **Strict Scope Lock:** Implement ONLY Phase 2 deliverables below (no Phase 3 LP reconciler, no Phase 4 UI components, no Phase 5 Merkle/Memo yet). Keep all existing Phase 1 tests (`tests/cache-and-proxy.test.ts`) passing.

---

## 3. Phase 2 Deliverables (in `deyoungjohn/fairbook`, branch `feat/phase-2-valuation-engine`)

### 3.1 US Equity Market Hours & 2026 NYSE Holidays (`src/lib/market-hours.ts`)
Implement the blueprint's §4.2 US equity market-hours module:
- `NYSE_HOLIDAYS_2026`: `Set` containing the 10 2026 NYSE holidays (`YYYY-MM-DD` in `America/New_York`):
  `'2026-01-01'`, `'2026-01-19'`, `'2026-02-16'`, `'2026-04-03'`, `'2026-05-25'`, `'2026-06-19'`, `'2026-07-03'`, `'2026-09-07'`, `'2026-11-26'`, `'2026-12-25'`.
- `isUsEquityMarketClosed(valuationDate: Date): boolean`
  - Uses `Intl.DateTimeFormat('en-US', { timeZone: 'America/New_York', ... })`.
  - Normalize `hour = Number(parts.hour) % 24` so midnight (`24` in some ICU builds) is handled safely.
  - Closed on `Sat`, `Sun`, any date in `NYSE_HOLIDAYS_2026`, or outside `09:30`–`16:00` ET (`minutesEt < 570 || minutesEt >= 960`).
- `getUsEquityMarketStatus(valuationDate: Date)` returning `{ isClosed: boolean; reason: 'open' | 'weekend' | 'nyse_holiday' | 'after_hours'; isoDateEt: string; timeEt: string }`.

### 3.2 ASC 820 Classification & LARV Haircut Engine (`src/lib/valuation.ts`)
Build on `ValuationPolicy`, `ValuedHolding`, `Asc820Level`, and `EnrichedHolding` in `src/lib/types.ts` (extend `ValuationPolicy` / `TreasuryApiResponse` cleanly if needed while keeping all existing Phase 1 fields backwards-compatible):

1. **`DEFAULT_VALUATION_POLICY: ValuationPolicy`**
   - `dustSpotUsdThreshold: 100`
   - `dustDepthUsdThreshold: 5_000`
   - `illiquidDepthUsdThreshold: 10_000`
   - `illiquidHaircutFloor: 0.85` (meaning `larvUsd = spotUsd * 0.15`)
   - `lockedDefaultHaircut: 0.35` (configurable 30–50% illiquidity discount)
   - `anomalousRatioThreshold: 0.05`
   - `spotToDepthThreshold: 0.20`
   - `spotToVolumeThreshold: 0.10`
   - `offHoursEquitySpreadHaircut: 0.03` (3% baseline off-hours spread widening for tokenized equities)
   - `maxHaircut: 0.95`
2. **`computePolicyHash(policy: ValuationPolicy): string`**
   - Canonical sorted-key JSON serialization of `policy` hashed with SHA-256 (`node:crypto`), returning the first **16 lowercase hex characters** (matches `FairbookMemoCert.policy_hash`).
3. **`classifyAndValueHolding(holding: EnrichedHolding, options)`** — **STRICT 6-step deterministic priority order** (per blueprint §4.3):
   1. **Spam / Dust Quarantine:** If `!whitelisted && holding.spotUsd < policy.dustSpotUsdThreshold && holding.usableDepthUsd < policy.dustDepthUsdThreshold` -> `isDustQuarantined: true`, `asc820Level: 3`, `larvUsd: 0`, `haircutPct: 1`, note explaining spam/dust quarantine.
   2. **Locked / Vesting Override (UI Toggle):** If `markedLocked === true` -> `asc820Level: 3`, `markedLockedInUi: true`, `haircutPct: policy.lockedDefaultHaircut`, `larvUsd: spotUsd * (1 - policy.lockedDefaultHaircut)`, `classificationNote: "Contractually locked/vesting (ASU 2023-08 sale-restriction disclosure)"`.
   3. **Illiquid Long-Tail Floor:** If `holding.priceUsd === null || holding.usableDepthUsd < policy.illiquidDepthUsdThreshold` -> `asc820Level: 3`, if `priceUsd === null` then `larvUsd = 0, haircutPct = 1`, else `haircutPct = policy.illiquidHaircutFloor` (`0.85`), `larvUsd = spotUsd * (1 - policy.illiquidHaircutFloor)` (`0.15 * spotUsd`).
   4. **Weekend / After-Hours Tokenized Equity Rule:** If `holding.isTokenizedEquity && isUsEquityMarketClosed(valuationDate)` -> `asc820Level: 2`, `classificationNote: "Off-hours US equity downgrade (Level 1 -> Level 2; weekend/after-hours spread widening)"`. Compute haircut combining off-hours spread + pool-depth/anomalous slippage:
      `haircut = Math.min(policy.maxHaircut, policy.offHoursEquitySpreadHaircut + spotUsd / (2 * effectiveDepthUsd) + 0.5 * holding.anomalousTradeRatio)`
      where `effectiveDepthUsd = Math.max(holding.usableDepthUsd, 1)`, and `larvUsd = spotUsd * (1 - haircut)`.
   5. **Thin Depth or Anomalous Print Rule:** Let `cleanVol24hUsd = holding.volume24hUsd * (1 - holding.anomalousTradeRatio)`. If `holding.anomalousTradeRatio > policy.anomalousRatioThreshold || holding.spotUsd / holding.usableDepthUsd > policy.spotToDepthThreshold || (cleanVol24hUsd > 0 && holding.spotUsd / cleanVol24hUsd > policy.spotToVolumeThreshold)` -> `asc820Level: 2`, `isAnomalous: holding.anomalousTradeRatio > policy.anomalousRatioThreshold`:
      `haircut = Math.min(policy.maxHaircut, holding.spotUsd / (2 * effectiveDepthUsd) + 0.5 * holding.anomalousTradeRatio)`
      `larvUsd = holding.spotUsd * (1 - haircut)`.
   6. **Active Principal Market:** Otherwise -> `asc820Level: 1`, `haircutPct: 0`, `larvUsd: holding.spotUsd`, `isAnomalous: false`.
4. **`valueTreasuryHoldings(holdings: EnrichedHolding[], options)`**
   - Splits into `valuedHoldings` (non-quarantined) and `quarantinedDust` (spam/dust).
   - Computes `TreasuryValuationSummary`:
     - `totalSpotUsd` (non-quarantined holdings spot NAV)
     - `quarantinedDustSpotUsd` (spot value of quarantined dust)
     - `totalLarvUsd`
     - `totalHaircutUsd` (`totalSpotUsd - totalLarvUsd`)
     - `totalHaircutPct`
     - `realizableRatio` (`totalSpotUsd > 0 ? totalLarvUsd / totalSpotUsd : 1`)
     - `level1Usd`, `level2Usd`, `level3Usd`, `level1Pct`, `level2Pct`, `level3Pct`
     - `anomalousCount`, `offHoursDowngradeCount`
     - `policyHash`, `policy`
     - `waterfall`: structured Spot-vs.-LARV waterfall breakdown (`grossSpotUsd`, `dustQuarantineDeductionUsd`, `anomalousDeductionUsd`, `thinDepthDeductionUsd`, `offHoursEquityDeductionUsd`, `lockedDeductionUsd`, `illiquidFloorDeductionUsd`, `finalLarvUsd`) that sums cleanly (`grossSpotUsd - sum(all deductions) ≈ finalLarvUsd`).
   - Ensure `valuation.ts` and `market-hours.ts` are pure (no `better-sqlite3` or `fs` imports) so Phase 4 client components can also run instant `<50ms` live recomputations on toggle! (For `computePolicyHash`, you may use `node:crypto` on server or a pure sync helper / export a separate client-safe valuation core if needed; make sure `npm run build` is happy.)

### 3.3 Wire Valuation Engine into `src/lib/treasury.ts` & `GET /api/treasury/[address]`
- Update `TreasuryEnrichmentOptions` in `src/lib/treasury.ts` to accept `lockedMints?: string[]`, `whitelistedMints?: string[]`, and `policy?: Partial<ValuationPolicy>`.
- Run `valueTreasuryHoldings` inside `buildTreasuryReport` using `new Date(valuationTimestamp)`.
- Extend `TreasuryApiResponse` (backwards-compatibly: keep `holdings`, `totalSpotUsd`, `meta` intact) with `valuedHoldings`, `quarantinedDust`, `valuation: TreasuryValuationSummary`, and `policyHash`.
- Update `src/app/api/treasury/[address]/route.ts`:
  - Parse `?at=<ISO timestamp>`: if provided and invalid (`Number.isNaN(Date.parse(at))`), return HTTP `400` with `{ error: 'Invalid valuation timestamp (?at=).' }`.
  - Parse `?locked=<mint1,mint2>`: split on commas, trim empty values, pass as `lockedMints`.

### 3.4 Unit Tests (`tests/valuation.test.ts`)
Write thorough Vitest unit tests covering:
- `market-hours.ts`:
  - Weekday open (`2026-06-10T14:00:00Z` = 10:00 ET -> open), boundary `09:30` ET open, `09:29` ET closed, `15:59` ET open, `16:00` ET closed.
  - Weekend closed (Saturday & Sunday).
  - 2026 NYSE holidays (`2026-07-03`, `2026-11-26`, `2026-12-25` -> closed with `reason: 'nyse_holiday'`).
- `valuation.ts`:
  - Priority 1: Spam/dust quarantine (`spotUsd < 100 && usableDepthUsd < 5000`), and whitelisted override bypasses quarantine.
  - Priority 2: Locked/vesting override forces Level 3 with ASU 2023-08 disclosure note even for deep liquid SOL/USDC.
  - Priority 3: Illiquid long-tail floor (`usableDepthUsd < 10000` -> 85% haircut / 15% LARV; `priceUsd === null` -> 0 LARV).
  - Priority 4: `TSLAx` / `SPYx` is Level 1 (0% haircut) during weekday NYSE hours and automatically downgrades to Level 2 with off-hours note + haircut on Saturday, after-hours, and NYSE holiday.
  - Priority 5: Thin depth (`spot/depth > 0.20`), anomalous trade ratio (`> 0.05`), and thin clean 24h volume (`spot/cleanVol > 0.10`) -> Level 2 with exact LARV formula and `0.95` haircut cap.
  - Priority 6: Active principal market -> Level 1, 0% haircut.
  - Deterministic `computePolicyHash` (identical hash regardless of key order; changes when any threshold changes).
  - `valueTreasuryHoldings` waterfall conservation (`grossSpotUsd - totalDeductions` equals `finalLarvUsd` within floating-point epsilon).
- Route handler integration:
  - `GET /api/treasury/[address]?at=not-a-date` returns `400`.
  - `GET /api/treasury/[address]?at=2026-06-13T16:00:00Z&locked=<mint>` applies weekend downgrade and locked Level 3 override.

---

## 4. Verification Checklist (Run Before Handoff)

1. In `fairbook` (on branch `feat/phase-2-valuation-engine`):
   - `npx tsc --noEmit` passes with 0 errors
   - `npm test` passes with 0 failures (BOTH `tests/cache-and-proxy.test.ts` AND `tests/valuation.test.ts`)
   - `npm run lint` passes with 0 warnings/errors
   - `npm run build` passes with 0 errors
   - Secret scan (`git diff main | grep -iE "CG-|api_key|secret|private_key"`) confirms zero leaked secrets
2. In `fairbook-lab` (on `main`):
   - Append your Phase 2 entry to `MEMORY.md`
   - Log any bugs/quirks/wrong assumptions in `FRICTION_LOG.md` (`FL-XXX` format)
   - Write `handoffs/agent-2-phase-2.md` with exact verification commands/outputs, files changed, exported contracts, and notes for Phase 3.

---

## 5. Cloud Agent Bundle Handoff Protocol

1. **In `deyoungjohn/fairbook`:**
   - Commit cleanly on `feat/phase-2-valuation-engine` (branched off latest `main` `c09d0e5`).
   - Export bundle: `git bundle create fairbook-phase-2.bundle main..HEAD`
2. **In `deyoungjohn/fairbook-lab`:**
   - Commit updates locally on `main` (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/agent-2-phase-2.md`).
   - Export bundle: `git bundle create fairbook-lab-agent-2-phase-2.bundle origin/main..HEAD`
3. Package `fairbook-phase-2.bundle`, `fairbook-lab-agent-2-phase-2.bundle`, and `agent-2-phase-2-handoff.md` into `fairbook-phase-2-handoff.zip`.
