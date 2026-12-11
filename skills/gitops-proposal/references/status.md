# Proposal Status

Tool `gitops_proposal_status` (InputSchema: required `id` overlay id + `proposalId` string) checks review/CI state:

```json
{
  "id": "prod-controlplane",
  "proposalId": "42"
}
```

* `proposalId` is the PR/MR number on GitHub/GitLab/Forgejo/Bitbucket/Gerrit, or the full proposal branch name on `standalone` (e.g. `ai-proposed/patch-prod-a1b2c3`).

Result (`forge.ProposalStatus`):

```json
{
  "proposalId": "42",
  "state": "open",
  "branch": "ai-proposed/patch-prod-controlplane-a1b2c3",
  "baseBranch": "main",
  "url": "https://github.com/org/repo/pull/42",
  "headCommitSha": "deadbeef...",
  "mergeCommitSha": "",
  "approvals": 0,
  "checks": [{"name": "Validate RHOSO GitOps PR", "status": "completed", "conclusion": "success"}],
  "reviewCommands": ["/approve", "/lgtm"]
}
```

* `state`: `open`, `merged`, or `closed`. When `merged`, `mergeCommitSha` holds the 40-char commit on `baseBranch` the reviewer merged — this is the SHA a human will promote in ArgoCD via the standard promotion workflow (declarative `argocd/*.yaml` PR or CLI promotion per the pattern docs).
* `ProposalRef` inside `gitops_submit_patches` results uses the same shape: `proposalId`, `kind` (`pull_request`|`merge_request`|`branch`), `url`, `branch`, `headCommitSha`, `reviewCommands`.
* `checks[]` carries CI status (`status` + `conclusion`); forge adapters never approve or merge — those require human action.

If `maxOpenProposals` quota was hit at submit time, `gitops_submit_patches` returned `error: open proposal quota reached (N/3 open under "ai-proposed/")` — close or merge an existing proposal before retrying.
