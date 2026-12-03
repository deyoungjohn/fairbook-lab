# Fairbook Lab — Agent Hard Rules (`AGENTS.md`)

All agents (cloud or local) working on Fairbook MUST read this file before taking any action. These are hard rules with zero exceptions.

---

## 1. Repository Split & Branch Policy

There are two repositories:
- **Code Repo (Public):** `https://github.com/deyoungjohn/fairbook` (local: `fairbook-lab/fairbook/`)
- **Lab Repo (Docs/Ops):** `https://github.com/deyoungjohn/fairbook-lab` (local: `fairbook-lab/`)

### Rule 1 — Protected `main` on `fairbook` (HARD RULE)
- **ONLY the Orchestrator may push to `main` on `fairbook`.**
- All other agents MUST create a descriptive feature branch off `main` (e.g., `feat/phase-1-foundation`, `feat/phase-2-valuation-engine`), push that branch to `origin`, and open a Pull Request targeting `main` for the Orchestrator to review and merge.
- NEVER force-push, rewrite history on `main`, or merge your own PR on `fairbook`.

### Rule 2 — Direct Push Allowed on `fairbook-lab`
- Agents MAY push directly to `main` on `fairbook-lab` because it stores internal documentation (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/`, `prompts/`, etc.).
- Always run `git pull --rebase origin main` before pushing to `fairbook-lab`.
- NEVER commit application source code, `node_modules/`, build artifacts, or the nested `fairbook/` directory into `fairbook-lab`.

---

## 2. Security & Secret Hygiene (DISQUALIFIER GUARDRAIL)

- **ZERO secrets in git.** NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, wallet private keys, or `.env.local` to either `fairbook` or `fairbook-lab`.
- All CoinGecko (`x-cg-pro-api-key`) and Helius API calls MUST run strictly server-side inside Next.js Route Handlers (`src/app/api/*`) or server-only modules (`src/lib/*`). NEVER expose API keys via `NEXT_PUBLIC_*` or client components.
- Before pushing any branch to `fairbook`, run a secret scan (e.g., `git diff origin/main | grep -iE "CG-|api_key|secret|private_key"`) and verify `.env.local` is gitignored.
- **Zero Fund Custody:** Fairbook only requests wallet signatures for read-only `spl-memo` transactions (~0.000005 SOL fee). NEVER add code that requests SPL token approvals, delegate authority, or fund transfers.

---

## 3. Scope Lock & Blueprint Guardrails

Follow [`fairbook_engineering_blueprint.md`](./fairbook_engineering_blueprint.md) strictly. Do NOT introduce P2 features into P1:
- **Strict DEX/Date Gate for `/liquidity_events`:** Call CoinGecko `/onchain/networks/solana/pools/{pool}/liquidity_events` ONLY when `dex_id` is `meteora-damm-v2` or `pumpswap` AND `timestamp >= 2026-05-01T00:00:00Z`. All Raydium, Orca, Meteora DLMM v1, and pre-May 2026 LP positions MUST fall back to Helius Enhanced Transactions / Solana RPC + CoinGecko historical pricing (`/coins/{id}/market_chart/range` or `/coins/{id}/history`).
- **Zero Webhooks in P1:** All workflows run on-demand via CoinGecko Analyst REST endpoints with SQLite caching (`better-sqlite3`).
- **Zero Anchor / Rust in P1:** Onchain attestation uses `@solana/spl-memo` directly on mainnet.
- **Zero Streamflow SDK / x402 in P1:** Lockups use the UI `"Mark as Locked/Vesting (Level 3)"` toggle.
- **Off-Hours Tokenized Equity Rule:** Tokenized US equities (`TSLAx`, `SPYx`, etc.) MUST downgrade from ASC 820 Level 1 -> Level 2 outside 09:30–16:00 ET, on weekends, and on 2026 NYSE holidays.

---

## 4. Required Context & Handoff Protocol

### Before Starting Work
1. Pull latest `main` on both `fairbook-lab` and `fairbook`.
2. Read in `fairbook-lab`:
   - `AGENTS.md` (this file)
   - `BUILD_PLAN.md`
   - `ORCHESTRATOR.md`
   - `MEMORY.md`
   - `FRICTION_LOG.md`
   - Your assigned prompt in `prompts/`

### Before Opening a PR
1. Run typecheck (`npx tsc --noEmit`), tests (`npm test`), and build (`npm run build`) in `fairbook` — all MUST pass with zero errors.
2. Verify no secrets or `.env.local` files are staged or tracked.
3. Open a PR on `deyoungjohn/fairbook` targeting `main` with a clear summary, files changed, and test results.

### After Opening a PR
1. Append a concise entry to `fairbook-lab/MEMORY.md` (what was built, key decisions, PR link).
2. Log any bugs, wrong assumptions, API quirks, or workarounds in `fairbook-lab/FRICTION_LOG.md`.
3. Write a handoff file at `fairbook-lab/handoffs/agent-<N>-handoff.md` detailing status, PR link, verification commands, and open items for the next phase.
4. Push those doc updates to `fairbook-lab` `main`.
