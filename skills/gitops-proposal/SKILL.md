---
name: gitops-proposal
description: Track GitOps proposal lifecycle via gitops-mcp for the rhoso-gitops validated pattern (declarative promotion via override file)
user-invocable: true
allowed-tools: ["Bash", "Read", "Grep", "Edit", "Write"]
context: fork
---

# GitOps Proposal & Promotion

Check PR status after `gitops_submit_patches` and explain the next step. The agent never merges or promotes — a human does.

## Check Status

```json
{"id": "prod-controlplane", "proposalId": "42"}
```

`proposalId` is the PR/MR number (GitHub/GitLab/Forgejo) or branch name (standalone). See [status](references/status.md).

## rhoso-gitops Application Model

All Argo CD Applications are rendered from the validated-pattern override file (e.g. `vp-overrides/rhoso-18.yaml` in the examples repo, or `rhoso-gitops/overrides/values-rhoso-gitops.yaml` in a fork — see the `rhoso-gitops` pattern at `./github.com/validatedpatterns/rhoso-gitops/`). To change an Application (enable, `targetRevision`, `kustomize.components`, `repoURL`/`path`), edit that single override file — not the live cluster. See [rhoso-pattern](references/rhoso-pattern.md).

The same `gitops_checkout` → edit override file → `git diff` → `gitops_submit_patches` flow applies; the overlay `id` for the pattern repo is the one whose `allowedPaths` covers `vp-overrides/*` or `overrides/**`.

## Promotion (Declarative, Human Only)

After a content PR merges, `gitops_proposal_status` returns `state: merged` with `mergeCommitSha`. Promotion is a second declarative step: a human opens a new proposal that updates `targetRevision` for the affected applications in the same override file to that merged SHA, via `gitops-mcp`. No `argocd` CLI call — everything is tracked in Git and Argo CD syncs the new desired state. The agent must only report the merged SHA and suggest the override-file PR.
