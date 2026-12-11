# Submitting Patches

Build a minimal unified diff from the checkout baseline (the `git init` baseline created by `downloadCommand`):

```bash
git -C prod-controlplane add -A
 git -C prod-controlplane diff --cached > ./prod-controlplane.diff
# Review — must be a standard unified diff with a/ b/ headers
head -n 50 ./prod-controlplane.diff
wc -c ./prod-controlplane.diff
```
Note: use `add -A` + `diff --cached` so new files appear; send the diff verbatim as the `unifiedDiff` JSON string (max `maxDiffBytes`, typically 8 KiB).

Then submit via `gitops_submit_patches` (InputSchema: `proposals[{id, baseCommitSha, unifiedDiff, rationale}]`, optional `title`):

```json
{
  "title": "chore(prod-controlplane): bump targetVersion to 0.0.2",
  "proposals": [
    {
      "id": "prod-controlplane",
      "baseCommitSha": "abc123abc123abc123abc123abc123abc123abcd",
      "unifiedDiff": "diff --git a/clusters/prod/controlplane/version/openstack-version.yaml ...\n...",
      "rationale": "Bump OpenStackVersion targetVersion for staged minor update. Verified diff touches only /spec/targetVersion."
    }
  ]
}
```

Server behavior per overlay (`internal/gitops/semantdiff/gate.go` + `internal/gitops/validator`):

* Validates `rationale` non-empty, `CheckSafeText` + `ScanSecrets`, and under `limits.maxRationaleChars` (default 2000).
* Enforces `maxOpenProposals` quota (`ListOpenProposals` under `branchPrefix`; default 3) — quota hit → `error: open proposal quota reached`.
* `CheckPatchHygiene`: verifies `baseCommitSha` is 40-char hex and is an ancestor of `baseBranch` HEAD via `merge-base --is-ancestor` (off-branch → mismatch error; stale but ancestor passes), diff not empty, under `maxDiffBytes`, no bidi/control chars, no secrets, no binary/rename/copy/symlink/mode-change lines, and that every touched path is repo-relative, not forbidden, and inside `editProfile.allowedPaths` and under `maxFiles`.
* Replays the patch with `git apply --check` then `git apply` on the pinned SHA and runs `ApplyAndEvaluate`: rejects non-regular/executable/symlink files, scans file secrets, decodes YAML (single-document only), checks `allowedGVKs` (including synthetic `helm.sh/v1/Values`), validates `OpenStackVersion`/`OpenStackDataPlaneDeployment` OpenAPI schemas, forbids `apiVersion`/`kind` changes, diffs before/after to `FieldChange`s, and enforces `hardcodedDeniedPointers` (C2) + `deniedFieldPaths` + `allowedFieldPaths` on every `/pointer`.
* On success: creates branch `ai-proposed/<slug>-<id>-<3-byte-hex>` (slug sanitized, max 40 chars), commits with `authorName`/`authorEmail` from policy, adds provenance trailers (`Proposed-By-Assistant`, `Assistant-ServiceAccount`, `Workflow-Tool`, `Correlation-Id`, `Change-Id` for Gerrit), signs with Ed25519 when `requireSignedCommits: true`, and opens a PR/MR/branch via the forge adapter (GitHub/GitLab/Forgejo/Bitbucket/Gerrit/Standalone — never merges).

Response:

```json
{
  "proposed": 1,
  "total": 1,
  "results": [{
    "id": "prod-controlplane",
    "status": "proposed",
    "proposal": {"proposalId": "42", "kind": "pull_request", "url": "https://github.com/org/repo/pull/42", "branch": "ai-proposed/patch-prod-controlplane-a1b2c3", "headCommitSha": "dead..."},
    "baseCommitSha": "abc123...",
    "commitSha": "dead...",
    "signed": true,
    "fieldChanges": [{"file": "clusters/prod/controlplane/version/openstack-version.yaml", "gvk": "core.openstack.org/v1beta1/OpenStackVersion", "pointer": "/spec/targetVersion", "oldValue": "0.0.1", "newValue": "0.0.2"}],
    "diff": "diff --git ..."
  }],
  "nextHumanSteps": "Review each PR/MR diff and CI, then merge into the overlay's protected base branch and sync Argo CD."
}
```

If `status` is `error`, the `error` field explains the gate (path, GVK, pointer, size, stale SHA, quota, secret, bidi). Fix the diff or rationale and resubmit. Proposals are independent per overlay. Use `gitops_proposal_status` to track CI and approval.
