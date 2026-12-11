---
name: argocd-application-status
description: Audit ArgoCD Application configuration — detect auto-sync, classify targetRevision (pinned SHA vs tag vs floating branch) and report sync health per application
user-invocable: true
allowed-tools: ["Bash", "Read", "Grep", "Edit", "Write"]
context: fork
---

# ArgoCD Application Configuration Audit

Classify how each Application is configured to sync and what it tracks. Read-only; no sync or refresh.

## When to Use

* Decide if an app is safe to promote (pinned SHA) or drifts with a floating branch
* Verify auto-sync / manual-sync policy across all pattern child apps
* Provide the deployed vs desired revision context needed by `gitops-discover`

## Core Checks (per Application)

1. **Sync policy** — auto-sync enabled? selfHeal/prune? See [sync-policy](references/sync-policy.md).
2. **targetRevision** — pinned SHA, tag, loose branch, or `HEAD`? See [target-revision](references/target-revision.md).
3. **Sync drift** — `status.sync.revision` vs `status.sync.status`/`health.status`; see `argocd-readonly` listing reference for the jq summary.

Input from either source:

```bash
argocd app get <APP> --grpc-web -o json
oc get application <APP> -n <NAMESPACE> -o json
```

Both expose `spec.source`/`spec.sources[]` and `spec.syncPolicy` (see `argocd-readonly` auth/listing for auth and prerequisites).

## Output

Produce a table per Application: `autoSync (Y/N)` + `targetRevision` + `class (pinned/tag/floating)` + `sync`/`health` + `action hint`.
