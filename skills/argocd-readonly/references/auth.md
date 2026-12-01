# Authentication

Authentication is provided via the `ARGOCD_AUTH_TOKEN` environment variable, consumed directly by the `argocd` CLI. Do not use the `admin` account or its password.

VP deployments use `vp-gitops`; non-VP defaults to `openshift-gitops`.

## Validate and connect

```bash
# 1. Ensure the token is available
[ -n "${ARGOCD_AUTH_TOKEN}" ] || { echo "ARGOCD_AUTH_TOKEN is not set" >&2; exit 1; }

# 2. Discover the server route (adjust the namespace for non-VP instances)
export ARGOCD_SERVER=$(oc -n vp-gitops get route vp-gitops-server -o jsonpath='{.spec.host}')

# 3. Quick test — must succeed before running any other argocd command
argocd app list --grpc-web -o json >/dev/null
```

If the quick test fails (expired or invalid token), stop and report that a valid `ARGOCD_AUTH_TOKEN` is needed. **Never print or log the token.**
