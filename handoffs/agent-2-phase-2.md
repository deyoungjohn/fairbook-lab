# Handoff Report — Agent 2 (Phase 2: ASC 820 Valuation Engine & Market Hours)

- **Date:** 2026-12-03
- **Agent:** Cloud Agent 2
- **Code Repo Branch:** `feat/phase-2-valuation-engine` (`23705cb`, branched off `main` `c09d0e5`)
- **Lab Repo Branch:** `main` (updated `MEMORY.md`, `handoffs/agent-2-phase-2.md`)

---

## 1. Deliverables Implemented

1. **US Equity Market Hours & 2026 NYSE Holidays (`src/lib/market-hours.ts`)**
   - `NYSE_HOLIDAYS_2026` `Set<string>` with all 10 2026 NYSE holidays.
   - `getUsEquityMarketStatus(valuationDate: Date)` returning `{ isClosed, reason: 'open' | 'weekend' | 'nyse_holiday' | 'after_hours', isoDateEt, timeEt }` with `Number(parts.hour) % 24` normalization for ICU midnight `24` handling.
   - `isUsEquityMarketClosed(valuationDate: Date)`.
2. **ASC 820 Classification & LARV Haircut Engine (`src/lib/valuation.ts`)**
   - Pure TypeScript module (zero `better-sqlite3`, `fs`, or `node:*` imports) so Phase 4 client components can import it directly for `<50ms` live recomputations.
   - `DEFAULT_VALUATION_POLICY` with all 10 blueprint thresholds (`offHoursEquitySpreadHaircut: 0.03`, `maxHaircut: 0.95`, etc.).
   - `computePolicyHash(policy)` using canonical sorted-key JSON serialization + synchronous FIPS 180-4 SHA-256 (verified identical to `node:crypto` SHA-256), returning 16 lowercase hex chars.
   - `classifyAndValueHolding(holding, options)` implementing the strict 6-step priority order:
     1. Spam/Dust Quarantine (`!whitelisted && spotUsd < 100 && usableDepthUsd < 5000`)
     2. Locked/Vesting Override (`markedLocked === true` -> Level 3, ASU 2023-08 disclosure note)
     3. Illiquid Long-Tail Floor (`priceUsd === null || usableDepthUsd < 10000` -> Level 3, 85% haircut or 0 LARV if unpriced)
     4. Weekend/After-Hours Tokenized Equity Rule (`isTokenizedEquity && isUsEquityMarketClosed(valuationDate)` -> Level 2, off-hours spread + depth + anomalous haircut)
     5. Thin Depth or Anomalous Print Rule (`anomalousTradeRatio > 0.05 || spot/depth > 0.20 || spot/cleanVol > 0.10` -> Level 2, capped at `0.95`)
     6. Active Principal Market (Level 1, 0% haircut)
   - `valueTreasuryHoldings(holdings, options)` producing `valuedHoldings`, `quarantinedDust`, and `TreasuryValuationSummary` with conserved `LarvWaterfallBreakdown` (`grossSpotUsd - sum(deductions) === finalLarvUsd`).
3. **Types & API Route Integration (`src/lib/types.ts`, `src/lib/treasury.ts`, `src/app/api/treasury/[address]/route.ts`)**
   - Extended `TreasuryApiResponse` backwards-compatibly (`holdings` and `totalSpotUsd` preserved; added `valuedHoldings`, `quarantinedDust`, `valuation`, `policyHash`).
   - Added `?at=<ISO timestamp>` (`400` on invalid timestamp) and `?locked=<mint1,mint2>` query parameter handling to `GET /api/treasury/[address]`.
4. **Unit & Integration Tests (`tests/valuation.test.ts`)**
   - 13 new tests covering market hours boundaries, weekends, 2026 NYSE holidays, all 6 ASC 820 priority rules, `computePolicyHash` determinism + `node:crypto` parity, waterfall conservation, and `GET /api/treasury/[address]` `?at=`/`?locked=` integration.

---

## 2. Verification Commands & Outputs

All checks run inside `fairbook/` on branch `feat/phase-2-valuation-engine` (`23705cb`):

- **`npx tsc --noEmit`**: Passed (exit code `0`, 0 errors).
- **`npm test`**: Passed (`Test Files 2 passed (2)`, `Tests 23 passed (23)` — 13 in `tests/valuation.test.ts`, 10 in `tests/cache-and-proxy.test.ts`).
- **`npm run lint`**: Passed (`✔ No ESLint warnings or errors`).
- **`npm run build`**: Passed (`next build` compiled cleanly; routes `/` and `/api/treasury/[address]` built).
- **Secret Scan (`git diff main | grep -iE "CG-|api_key|secret|private_key"`)**: Zero leaked secrets; only test key placeholders (`test-cg-key`, `test-helius-key`) and `process.env.*` references.

---

## 3. Notes for Phase 3 (`feat/phase-3-lp-reconciler`) & Phase 4

- `src/lib/valuation.ts` and `src/lib/market-hours.ts` are 100% browser-safe and synchronous, ready for Phase 4's `"Mark as Locked/Vesting (Level 3)"` and `"Test Weekend Close"` UI toggles.
- `TreasuryApiResponse.totalSpotUsd` continues to reflect gross spot NAV (`sum(holdings.spotUsd)`), while `TreasuryApiResponse.valuation.totalSpotUsd` reflects non-quarantined Spot NAV and `valuation.quarantinedDustSpotUsd` tracks quarantined dust.
