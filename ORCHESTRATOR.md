# Fairbook — Orchestrator Decision Log (`ORCHESTRATOR.md`)

This document records architectural, process, and scope decisions made by the Orchestrator throughout the Fairbook P1 hackathon build (Dec 2 – Dec 15, 2026).

---

## Decision Log

### D-001: Dual-Repository Structure (`fairbook-lab` vs `fairbook`)
- **Date:** 2026-12-03
- **Decision:** Keep internal coordination docs (`AGENTS.md`, `BUILD_PLAN.md`, `ORCHESTRATOR.md`, `MEMORY.md`, `FRICTION_LOG.md`, `prompts/`, `handoffs/`, `fairbook_engineering_blueprint.md`) in `deyoungjohn/fairbook-lab`, and keep all production application code strictly in `deyoungjohn/fairbook`. Locally, `fairbook/` is nested inside `fairbook-lab/` and gitignored by `fairbook-lab/.gitignore`.
- **Rationale:** Keeps the public hackathon submission repo (`fairbook`) clean and auditor-friendly while allowing agents to share prompts, memory, and handoffs freely in `fairbook-lab`.

### D-002: Branch Protection & Merge Model
- **Date:** 2026-12-03
- **Decision:** Both repos use `main` as their default branch (`master` deleted). On `fairbook`, ONLY the Orchestrator pushes/merges to `main`; all worker agents push to feature branches and open PRs. On `fairbook-lab`, agents may push directly to `main` (with `git pull --rebase`).
- **Rationale:** Prevents conflicting code pushes and ensures every phase passes Orchestrator review and secret/scope checks before landing on `fairbook/main`.

### D-003: Stack & Testing Harness Lock-In
- **Date:** 2026-12-03
- **Decision:**
  - Next.js 15 (App Router, TypeScript, Tailwind CSS)
  - `better-sqlite3` for local/server SQLite caching (`cg_cache` + `leaderboard_snapshots`)
  - Vitest (`vitest`) for fast TypeScript unit testing (`tests/valuation.test.ts`, `tests/lp-reconciler.test.ts`, `tests/merkle.test.ts`, plus Phase 1 proxy/cache tests)
  - `@solana/web3.js`, `@solana/spl-memo`, `@solana/wallet-adapter-react`
- **Rationale:** Matches the blueprint's zero-Rust single-repo architecture and provides fast deterministic test execution in both local and cloud agent environments without requiring live API keys for unit tests.

### D-004: Phase 1 Delegation to Cloud Agent 1
- **Date:** 2026-12-03
- **Decision:** Assign Phase 1 (Next.js 15 scaffold, SQLite cache, CoinGecko Analyst server-only proxy, Helius DAS scanner, watchlist/tokenized-equities data files, and `GET /api/treasury/[address]` base enrichment route) to Cloud Agent 1 via `prompts/agent-1.md`.
- **Rationale:** Establishes the complete typed foundation and caching layer early on Day 2 (Dec 3), unblocking parallel or sequential work on Phase 2 (Valuation/Market Hours) and Phase 3 (LP Reconciler).
