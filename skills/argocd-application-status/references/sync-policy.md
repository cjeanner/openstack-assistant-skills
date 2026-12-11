# syncPolicy Audit

## Fields

* `spec.syncPolicy.automated` — presence means auto-sync is enabled. Sub-fields `prune` and `selfHeal` control orphan removal and live-state correction.
* `spec.syncPolicy.syncOptions[]` — entries like `Prune=false`, `ServerSideApply=true`, `Validate=true`.
* `spec.syncPolicy.retry` — optional backoff for failed syncs.

## Inspect

```bash
# Raw policy
oc get application <APP> -n <NS> -o json | jq '.spec.syncPolicy // {}'
argocd app get <APP> --grpc-web -o json | jq '.spec.syncPolicy // {}'

# Bulk table: autoSync Y/N + prune/selfHeal flags
oc get applications -n vp-gitops -o json | jq -r '.items[] | [.metadata.name, (.spec.syncPolicy.automated != null), (.spec.syncPolicy.syncOptions // [] | join(","))] | @tsv'
argocd app list --grpc-web -o json | jq -r '.[] | [.metadata.name, (.spec.syncPolicy.automated != null), .status.sync.status] | @tsv'
```

## Expected in rhoso-gitops / gitops-mcp Patterns

* **Reference overlays** (`examples/rhoso-gitops/argocd/*.yaml`): no `automated` block — manual promotion (`syncPolicy` contains only `syncOptions: [Prune=false, ServerSideApply=true, Validate=true]`). Human or ArgoCD promotion to a merged SHA drives the sync.
* **CIFMW-deployed validated pattern** (`rhoso-gitops` via `validatedpatterns`): child apps often carry `automated: {}` to converge unattended; acceptable for CI but note in audit.

## Classify

* `automated` absent → `manual` — safe for SHA-pinned promotion.
* `automated` present without `prune:true` → auto-sync but orphans linger.
* `automated` with `prune:true` + `selfHeal:true` → aggressive; flag for operator review.

## Link to Status

Pair with `status.sync.status`/`status.health.status` (see `argocd-readonly/references/listing.md`) and `status.operationState.phase` for the full picture; an `OutOfSync` app with `automated` should already be syncing, while manual `OutOfSync` awaits human promotion.
