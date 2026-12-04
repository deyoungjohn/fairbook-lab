#!/usr/bin/env bash
set -euo pipefail

LAB_DIR="${LAB_DIR:-$HOME/Projects/fairbook-lab}"
FAIRBOOK_DIR="${FAIRBOOK_DIR:-$HOME/Projects/fairbook-lab/fairbook}"
WORKTREE_ROOT="${WORKTREE_ROOT:-$LAB_DIR/worktrees}"
STATE_FILE="${STATE_FILE:-$HOME/.fairbook-applied-bundles.tsv}"

LAB_BUNDLES="$LAB_DIR/bundles"
FAIRBOOK_BUNDLES="$FAIRBOOK_DIR/bundles"

mkdir -p "$LAB_BUNDLES/applied" "$FAIRBOOK_BUNDLES/applied" "$WORKTREE_ROOT"
touch "$STATE_FILE"

hash_file() {
  sha256sum "$1" | awk '{print $1}'
}

is_applied() {
  local sha="$1"
  awk -F'\t' -v h="$sha" '$1 == h { found=1 } END { exit !found }' "$STATE_FILE"
}

record_applied() {
  local sha="$1"
  local repo="$2"
  local filename="$3"
  local head_ref="$4"
  local ts
  ts="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
  printf '%s\t%s\t%s\t%s\t%s\n' "$sha" "$repo" "$filename" "$head_ref" "$ts" >> "$STATE_FILE"
}

wait_and_watch_pr_checks() {
  local branch="$1"
  local max_wait="${CI_WAIT_SEC:-300}"
  local elapsed=0
  echo "[fairbook] Waiting for GitHub Actions checks to register on $branch (up to ${max_wait}s)..."
  while [ "$elapsed" -lt "$max_wait" ]; do
    local count
    count="$(gh pr view "$branch" --json statusCheckRollup --jq '.statusCheckRollup | length' 2>/dev/null || echo 0)"
    if [ "${count:-0}" -gt 0 ]; then
      echo "[fairbook] Found $count check(s). Watching until completion..."
      gh pr checks "$branch" --watch --interval 5
      return $?
    fi
    sleep 5
    elapsed=$((elapsed + 5))
  done
  echo "[fairbook] No checks appeared within ${max_wait}s. Re-run: gh pr checks $branch --watch"
  return 1
}

wait_and_watch_main_run() {
  local max_wait="${CI_WAIT_SEC:-300}"
  local elapsed=0
  local run_id=""
  echo "[fairbook] Waiting for GitHub Actions workflow run on main (up to ${max_wait}s)..."
  while [ "$elapsed" -lt "$max_wait" ]; do
    run_id="$(gh run list --branch main --limit 1 --json databaseId --jq '.[0].databaseId' 2>/dev/null || true)"
    if [ -n "$run_id" ]; then
      gh run watch "$run_id" --exit-status
      return $?
    fi
    sleep 5
    elapsed=$((elapsed + 5))
  done
  echo "[fairbook] No workflow run detected within ${max_wait}s; check GitHub Actions tab."
  return 0
}

archive_bundle() {
  local bundle="$1"
  local applied_dir
  applied_dir="$(dirname "$bundle")/applied"
  mkdir -p "$applied_dir"
  mv -f "$bundle" "$applied_dir/$(basename "$bundle")"
}

# Collects unapplied bundles (newest first), auto-skipping any already in STATE_FILE.
# Pauses and asks which bundle to apply whenever >1 pending bundle exists for a repo.
SELECTED_BUNDLE=""
select_pending_bundle() {
  local repo_label="$1"
  local bundle_dir="$2"
  SELECTED_BUNDLE=""

  local -a pending=()
  local f sha
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    sha="$(hash_file "$f")"
    if is_applied "$sha"; then
      echo "[$repo_label] Skipping already-applied bundle: $(basename "$f") (${sha:0:12})"
      archive_bundle "$f"
    else
      pending+=("$f")
    fi
  done < <(ls -1t "$bundle_dir"/*.bundle 2>/dev/null || true)

  local count="${#pending[@]}"
  if [ "$count" -eq 0 ]; then
    echo "=== [$repo_label] No new unapplied bundles in $bundle_dir ==="
    return 0
  elif [ "$count" -eq 1 ]; then
    SELECTED_BUNDLE="${pending[0]}"
    return 0
  fi

  echo ""
  echo "=== [$repo_label] Found $count unapplied bundles ==="
  local i=1 ref mtime size
  for f in "${pending[@]}"; do
    ref="$(git bundle list-heads "$f" 2>/dev/null | awk '{print $2}' | head -n 1 || echo "unknown")"
    mtime="$(date -r "$f" "+%Y-%m-%d %H:%M")"
    size="$(du -h "$f" | awk '{print $1}')"
    printf "  [%d] %s  (ref: %s | %s | %s)\n" "$i" "$(basename "$f")" "$ref" "$size" "$mtime"
    i=$((i + 1))
  done
  echo "  [s] Skip $repo_label for now"

  local choice
  while true; do
    read -r -p "Select bundle to apply for $repo_label [1-$count or s]: " choice
    if [[ "${choice,,}" == "s" ]]; then
      echo "[$repo_label] Skipped by user."
      SELECTED_BUNDLE=""
      return 0
    elif [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "$count" ]; then
      SELECTED_BUNDLE="${pending[$((choice - 1))]}"
      return 0
    else
      echo "Invalid selection. Enter a number from 1 to $count, or 's' to skip."
    fi
  done
}

# ==========================================
# 1. Apply fairbook-lab bundle & push to main
# ==========================================
select_pending_bundle "fairbook-lab" "$LAB_BUNDLES"
LAB_BUNDLE="$SELECTED_BUNDLE"
if [ -n "$LAB_BUNDLE" ]; then
  LAB_SHA="$(hash_file "$LAB_BUNDLE")"
  LAB_NAME="$(basename "$LAB_BUNDLE")"
  echo "=== [fairbook-lab] Applying $LAB_NAME (${LAB_SHA:0:12}) ==="
  cd "$LAB_DIR"
  git checkout main
  git pull --ff-only origin main

  HEAD_REF="$(git bundle list-heads "$LAB_BUNDLE" | awk '{print $2}' | head -n 1)"
  BRANCH="${HEAD_REF#refs/heads/}"
  echo "[fairbook-lab] Bundle ref: $HEAD_REF (branch: $BRANCH)"

  git fetch "$LAB_BUNDLE" "$HEAD_REF:refs/heads/$BRANCH" --force
  if [ "$BRANCH" != "main" ]; then
    git merge --no-edit "$BRANCH"
    git branch -d "$BRANCH" || true
  fi
  git push origin main

  record_applied "$LAB_SHA" "fairbook-lab" "$LAB_NAME" "$HEAD_REF"
  archive_bundle "$LAB_BUNDLE"
  echo "[fairbook-lab] Pushed to origin/main, recorded in state, and archived bundle."
fi

# ==============================================================================
# 2. Apply fairbook bundle in $LAB_DIR/worktrees, open PR, watch CI & auto-merge
# ==============================================================================
select_pending_bundle "fairbook" "$FAIRBOOK_BUNDLES"
FAIRBOOK_BUNDLE="$SELECTED_BUNDLE"
if [ -n "$FAIRBOOK_BUNDLE" ]; then
  FAIRBOOK_SHA="$(hash_file "$FAIRBOOK_BUNDLE")"
  FAIRBOOK_NAME="$(basename "$FAIRBOOK_BUNDLE")"
  echo "=== [fairbook] Applying $FAIRBOOK_NAME (${FAIRBOOK_SHA:0:12}) ==="
  cd "$FAIRBOOK_DIR"

  HEAD_REF="$(git bundle list-heads "$FAIRBOOK_BUNDLE" | awk '{print $2}' | head -n 1)"
  BRANCH="${HEAD_REF#refs/heads/}"
  echo "[fairbook] Bundle ref: $HEAD_REF (branch: $BRANCH)"

  if ! git ls-remote --exit-code --heads origin main >/dev/null 2>&1; then
    echo "[fairbook] Remote main does not exist yet — bootstrapping initial main branch..."
    git fetch "$FAIRBOOK_BUNDLE" "$HEAD_REF:refs/heads/main"
    git checkout main
    git push -u origin main

    record_applied "$FAIRBOOK_SHA" "fairbook" "$FAIRBOOK_NAME" "$HEAD_REF"
    archive_bundle "$FAIRBOOK_BUNDLE"
    echo "[fairbook] Bootstrapped origin/main and recorded in state."
    wait_and_watch_main_run
  else
    git fetch origin --prune
    git fetch origin "$BRANCH" 2>/dev/null || true
    git checkout main
    git reset --hard origin/main

    if [ "$BRANCH" = "main" ]; then
      BRANCH="bundle/${FAIRBOOK_NAME%.bundle}"
    fi

    git fetch "$FAIRBOOK_BUNDLE" "$HEAD_REF:refs/heads/$BRANCH" --force

    SAFE_NAME="${BRANCH//\//-}"
    WT_PATH="$WORKTREE_ROOT/$SAFE_NAME"
    mkdir -p "$WORKTREE_ROOT"

    if [ -d "$WT_PATH" ]; then
      git worktree remove --force "$WT_PATH"
    fi
    git worktree add "$WT_PATH" "$BRANCH"

    cd "$WT_PATH"
    git push -u origin "$BRANCH" --force-with-lease

    PR_TITLE="$(git log -1 --pretty=%s)"
    PR_BODY="$(git log origin/main..HEAD --stat --format='### %s%n%n%b')"
    if [ -z "$PR_BODY" ]; then
      PR_BODY="Automated bundle PR for branch \`$BRANCH\`."
    fi

    if ! gh pr view "$BRANCH" >/dev/null 2>&1; then
      gh pr create --base main --head "$BRANCH" --title "$PR_TITLE" --body "$PR_BODY"
    else
      echo "[fairbook] Updating existing PR description for $BRANCH"
      gh pr edit "$BRANCH" --title "$PR_TITLE" --body "$PR_BODY"
    fi

    record_applied "$FAIRBOOK_SHA" "fairbook" "$FAIRBOOK_NAME" "$HEAD_REF"
    archive_bundle "$FAIRBOOK_BUNDLE"
    echo "[fairbook] Recorded in state and archived bundle."

    if wait_and_watch_pr_checks "$BRANCH"; then
      echo "[fairbook] CI passed! Auto-merging PR ($BRANCH) into main..."
      cd "$FAIRBOOK_DIR"
      git worktree remove --force "$WT_PATH" 2>/dev/null || true
      gh pr merge "$BRANCH" --merge --delete-branch
      git fetch origin main
      git checkout main
      git reset --hard origin/main
      echo "[fairbook] Merged to main and synced local repo."
    else
      echo "[fairbook] CI did not pass; PR left open for inspection." >&2
      exit 1
    fi
  fi
fi
