# Fairbook — Permanent Agent Memory (`MEMORY.md`)

This file is the permanent, append-only-by-phase memory log for all agents working on Fairbook. Record all major changes, merged PRs, crucial build decisions, bugs fixed, and current project status here.

---

## Current Project State
- **Active Phase:** Phase 1 (Foundation, SQLite Cache & Data Proxies) — Ready for Cloud Agent 1
- **Code Repo:** `https://github.com/deyoungjohn/fairbook` (default branch: `main`)
- **Lab Repo:** `https://github.com/deyoungjohn/fairbook-lab` (default branch: `main`)
- **Build Window:** Dec 2 – Dec 15, 2026

---

## Change & Decision Log

### 2026-12-03 — Workspace Setup & Governance Initialized (Orchestrator)
- **What changed:**
  - Read `fairbook_engineering_blueprint.md` and locked P1 scope.
  - Created `fairbook-lab` governance & planning docs: `AGENTS.md`, `BUILD_PLAN.md`, `ORCHESTRATOR.md`, `MEMORY.md`, `FRICTION_LOG.md`, and `prompts/agent-1.md`.
  - Configured `fairbook-lab/.gitignore` to exclude the nested `fairbook/` code repo and `.env*` files.
  - Migrated both `fairbook-lab` and `fairbook` default branches from `master` to `main` and deleted `master`.
  - Initialized `fairbook` `main` with baseline `.gitignore`, `.env.example`, and `README.md` so Agent 1 can branch off `main` and open PR #1.
- **Crucial Decisions:**
  - Only Orchestrator pushes/merges to `fairbook` `main`; all agents branch and PR.
  - Agents may push docs/handoffs directly to `fairbook-lab` `main`.
  - Testing framework locked to Vitest (`vitest`) for fast TypeScript unit tests.
- **Next Action:** Cloud Agent 1 executes `prompts/agent-1.md` on branch `feat/phase-1-foundation`.
