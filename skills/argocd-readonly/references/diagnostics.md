# Diagnostics & Other Commands

```bash
# Resources, manifests, history, and metadata
argocd app resources <APP> --grpc-web
argocd app manifests <APP> --grpc-web --source live
argocd app history <APP> --grpc-web
argocd version
argocd proj list --grpc-web -o json
argocd repo list --grpc-web -o json
argocd cluster list --grpc-web -o json

# App configuration (→ `argocd-application-status` skill)
# For syncPolicy, targetRevision class, and auto-sync audit see the
# `argocd-application-status` skill references (target-revision.md, sync-policy.md).
# Quick operation state:
argocd app get <APP> --grpc-web -o json | jq '.status.operationState // "no operation state"'

# Logs & events (always bound output with --tail / --since; never use -f/--follow)
oc logs -n vp-gitops deployment/vp-gitops-application-controller --tail=100
oc logs -n vp-gitops deployment/vp-gitops-repo-server --tail=100
# Pod container logs for pods owned by the application
argocd app logs <APP> --grpc-web --tail 100
oc get events -n <NAMESPACE> --sort-by=.lastTimestamp | tail -n 50

# Rendered Helm values (VP standalone)
oc get configmap helm-values-configmap-standalone -n imperative -o jsonpath='{.data.values\.yaml}'
```

Example output of `argocd app logs`:

```
secret/orc-cloud-config serverside-applied
Secret orc-cloud-config ensured (cloud: default)
```
