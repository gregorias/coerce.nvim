#!/usr/bin/env bash
# Runs all checks on the working copy and lints the current change's message.
set -euo pipefail

workspace_root="$(jj workspace root 2>/dev/null || pwd)"
cd "$workspace_root"

# Use Lefthook with --colors=on to preserve ANSI coloring.
lefthook run --colors=on check

# After `jj commit`, @ is a new empty change without a description, so lint its
# parent instead.
current_change='coalesce(@ ~ (empty() & description(exact:"")), @-)'
JJ_COMMIT_ID="$(jj log --no-graph -r "$current_change" -T commit_id)" just lint-commit-msg
