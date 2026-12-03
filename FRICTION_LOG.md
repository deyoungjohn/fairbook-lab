# Fairbook — Friction Log (`FRICTION_LOG.md`)

Log every bug, wrong assumption, API quirk, build error, or unexpected constraint encountered during the build—along with the root cause and exact fix—so subsequent agents never hit the same issue twice.

---

## Entry Template (`Order.md` Standard)

```markdown
### FL-XXX — Short Descriptive Title
- **Date / Agent:** YYYY-MM-DD / <Agent>
- **Category:** Bug | Wrong Assumption | API Quirk | Tooling | Env
- **Symptom / Wrong Assumption:** What failed or what we assumed incorrectly.
- **Root Cause:** Why it happened.
- **Fix / Guardrail:** Exact fix applied and how to prevent recurrence.
```

---

## Pre-Logged Known API & Environment Guardrails

### FL-001 — CoinGecko `/liquidity_events` Returns HTTP 400 on Unsupported DEXes & Pre-May 2026 Pools
- **Date / Agent:** 2026-12-03 / Orchestrator
- **Category:** API Quirk
- **Symptom / Wrong Assumption:** Assuming `/onchain/networks/solana/pools/{pool}/liquidity_events` works for all Solana DEX pools (Raydium, Orca, etc.) or historical dates before May 2026.
- **Root Cause:** CoinGecko's Solana `/liquidity_events` endpoint only covers `meteora-damm-v2` and `pumpswap` starting `2026-05-01T00:00:00Z`. Calling it outside that scope returns HTTP 400.
- **Fix / Guardrail:** Strictly gate `/liquidity_events` behind `dex_id ∈ {'meteora-damm-v2', 'pumpswap'} && timestamp >= 2026-05-01T00:00:00Z`. Route all other LP positions through Helius Enhanced Transactions + CoinGecko historical pricing (`/coins/{id}/market_chart/range` or `/coins/{id}/history`).

### FL-002 — CoinGecko Webhooks Disabled on Free Analyst Key
- **Date / Agent:** 2026-12-03 / Orchestrator
- **Category:** API Quirk
- **Symptom / Wrong Assumption:** Relying on `cg.coin.price.moved` webhooks for live updates.
- **Root Cause:** Webhooks are disabled by default on the hackathon Analyst API tier.
- **Fix / Guardrail:** Zero webhooks in P1. Use on-demand Analyst REST endpoints backed by SQLite caching (`cg_cache` + `leaderboard_snapshots`).

### FL-003 — Nested `fairbook/` Git Repository, `.worktrees/`, and `.bundles/` Inside `fairbook-lab/`
- **Date / Agent:** 2026-12-03 / Orchestrator
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Running `git add .` in `fairbook-lab/` could accidentally add `fairbook/` as an embedded gitlink/submodule or commit worktree/bundle artifacts.
- **Root Cause:** `fairbook/`, `.worktrees/`, and `.bundles/` live inside `fairbook-lab/` locally.
- **Fix / Guardrail:** Added `fairbook/`, `.worktrees/`, and `.bundles/` to `fairbook-lab/.gitignore`.
