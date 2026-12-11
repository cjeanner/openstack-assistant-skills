---
name: gitops-overlay
description: Edit a checked-out GitOps overlay manifest and submit a policy-gated patch proposal through gitops-mcp with minimal diffs and signed commits
user-invocable: true
allowed-tools: ["Bash", "Read", "Grep", "Edit", "Write"]
context: fork
---

# GitOps Overlay Edit

Modify overlay manifests that are checked out at the deployed revision and propose the change. No direct pushes — the server creates a signed `ai-proposed/*` branch and PR.

## Preconditions

* Discovery done — overlay materialized in `./<id>` at `baseCommitSha` via `gitops-discover`. See [editing](references/editing.md) for allowed file/GVK/field scopes.
* Know the exact field to change and its new value; confirm it matches `editProfile.allowedFieldPaths`.

## Steps

1. **Inspect policy scope** — re-read `gitops_list_overlays` and the target files; reject if path/GVK is out of scope.
2. **Edit** — change only the minimal fields in `./<id>/...yaml`. Preserve formatting; do not add unrelated files. Use `Read`/`Grep` to locate the field, then edit locally.
3. **Diff** — from inside `./<id>`:
   ```bash
   git -C <id> add -A
   git -C <id> diff --cached > ./<id>.diff
   wc -c ./<id>.diff; cat ./<id>.diff
   ```
   Use `add -A` so new files (when `allowFileCreation:true`) appear in the diff. Keep diff under `maxDiffBytes`; copy it verbatim (with tabs/trailing newline) into `gitops_submit_patches` — do not retype.
4. **Submit** — `gitops_submit_patches` with one entry per overlay:
   ```json
   {"proposals": [{"id": "<id>", "baseCommitSha": "<sha>", "unifiedDiff": "<diff>", "rationale": "..."}], "title": "chore(<id>): <summary>"}
   ```
   See [propose](references/propose.md). The server validates hygiene, replays the diff, signs the commit, and opens a PR.

## Rules

* One unified diff per overlay; do not mix overlays.
* `rationale` must be non-empty, under `maxRationaleChars`, and free of secrets.
* Never attempt to bypass policy — denied fields (including always-denied C2 Ansible vars) cause rejection.
