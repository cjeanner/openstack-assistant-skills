---
name: gitops-discover
description: Discover actively-deployed GitOps revisions by listing overlays via gitops-mcp and fetching ArgoCD targetRevision and sync revision for each application
user-invocable: true
allowed-tools: ["Bash", "Read", "Grep", "Edit", "Write"]
context: fork
---

# GitOps Discovery — Deployed Revisions

Resolve what is actually deployed before any edit. Combine `gitops-mcp` overlay metadata with live ArgoCD state.

## Workflow

1. **List overlays** — `gitops_list_overlays` returns each overlay `id`, `repoURL`, `baseBranch`, `allowedPaths`, `argoApp`, `branchPrefix`, and limits. See [overlays](references/overlays.md).
2. **Fetch deployed revision per overlay** — for each overlay with `argoApp`, delegate to the `argocd-readonly` + `argocd-application-status` skills (see [revisions](references/revisions.md)) to read `status.sync.revisions[]`/`status.sync.revision` (preferred) or matched `spec.source.targetRevision`/`spec.sources[].targetRevision`. Verify 40-char hex; server enforces ancestor-of-`baseBranch`.
3. **Checkout at pinned SHA** — call `gitops_checkout` with `{id, deployedCommitSha}` per overlay and run each returned `downloadCommand` to materialize `./<id>` with a local git baseline. See [checkout](references/checkout.md).

## Rules

* Never guess a SHA; always read it via the `argocd-readonly` skill.
* Keep `ARGOCD_AUTH_TOKEN` use read-only; see `argocd-readonly` for auth.
* Record the `baseCommitSha` from checkout responses — it must be passed unchanged to `gitops_submit_patches`.
