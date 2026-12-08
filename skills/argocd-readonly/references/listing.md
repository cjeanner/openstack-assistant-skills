# Listing & Inspecting Applications

```bash
# All apps, machine-readable
argocd app list --grpc-web -o json
oc get applications -A -o json
```

**Note:** `--not-synced` / `--not-healthy` flags do **not** exist in CLI v3.x—filter client-side with `jq`:

```bash
# Apps not Synced or not Healthy
argocd app list --grpc-web -o json | jq -r '.[]
  | select(.status.sync.status != "Synced" or .status.health.status != "Healthy")
  | [.metadata.namespace, .metadata.name, .status.sync.status, .status.health.status] | @tsv'
```

Example output:

```
vp-gitops	openstack-secrets	Synced	Degraded
vp-gitops	operator-dependencies	OutOfSync	Healthy
```

```bash
# Inspect a single app (sync, health, source, destination, resources)
argocd app get <APP> --grpc-web -o json

# Concise sync, health, and operation state summary
argocd app get <APP> --grpc-web -o json | jq '{
  sync: .status.sync.status,
  health: .status.health.status,
  operationState: {
    phase: .status.operationState.phase,
    retryCount: (.status.operationState.retryCount // 0),
    message: .status.operationState.message
  }
}'

# Verify existence (PermissionDenied from argocd app get often means not found)
oc get application <APP> -n <NAMESPACE> 2>/dev/null || echo "Application does not exist"
```

## Operation status fields

`status.operation` is only set while a sync is *in progress* (it disappears
once finished). `status.operationState` always holds the *last* operation's
result — `phase` (e.g. `Succeeded`, `Failed`), `retryCount`, and `message` —
even when nothing is currently running. To get the complete picture, check
both:

```bash
argocd app get <APP> --grpc-web -o json | jq '{
  running: (.status.operation // null),
  last: (.status.operationState | {phase, retryCount, message})
}'
```
