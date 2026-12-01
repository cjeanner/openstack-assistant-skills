# Diffing Desired vs Live State

```bash
argocd app diff <APP> --grpc-web [--resource <GROUP>:<KIND>:<NAME>]
```

* **Never pass `--refresh` or `--hard-refresh`**—refreshing updates ArgoCD's cached Git state and can trigger an immediate sync on auto-synced apps.
* **Real drift:** Git-managed spec fields (images, replicas, env).
* **Cosmetic drift:** `.status`, controller-set fields, injected sidecars, defaulted values.

## Pre-Push Local Preview (`--local`)

Diffs live state against the local uncommitted working tree (read-only; exit codes: `0` = no diff, `1` = diff, `2` = error):

```bash
cd <REPO-ROOT>
argocd app diff <APP> --grpc-web --local <APP-PATH> --local-repo-root .
```

* `--local <APP-PATH>`: the application's source path within the repo, as configured in the Application spec
* `--local-repo-root <path>`: the repository root (use `.` when already at the root); ensures the tgz sent to the repo-server has the correct structure and lets path references (values files, kustomize bases) resolve properly

Example: with an uncommitted `ram: 1024 → 2048` edit in the working tree:

```
===== openstack.k-orc.cloud/Flavor openstack/k-orc-flavor ======
102c102
<     ram: 1024
---
>     ram: 2048
```

* **Caveats (v3.6.3):** Works only for Git-sourced apps (not OCI charts). Ignore the deprecation warning and omit `--server-side-generate` (causes `file checksum validation error`).
