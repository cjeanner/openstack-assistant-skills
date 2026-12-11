# rhoso-gitops Pattern Overlays

> Example layout below — verify against the upstream `validatedpatterns/rhoso-gitops` repo and the real override at `./gitlab/rhos-gitops/examples/vp-overrides/rhoso-18.yaml` (replaces `rhoso-gitops/overrides/values-rhoso-gitops.yaml` or similar name in a fork).

The validated pattern renders all child Applications from a single override file. In the examples repo this is `vp-overrides/rhoso-18.yaml`:

```
rhos-gitops/examples/
└── vp-overrides/rhoso-18.yaml   # ← primary patch target (in a fork: rhoso-gitops/overrides/values-rhoso-gitops.yaml)
```

Shape (real example, 2026-12):

```yaml
applications:
  operator-dependencies:
    targetRevision: main
    kustomize: { components: [...], patches: [...] }
  openstack-secrets:
    enabled: true
    repoURL: "https://gitlab.cee.redhat.com/rhos-gitops/examples.git"
    path: "infra/eso"
    targetRevision: "main"
  openstack-controlplane:
    repoURL: "https://gitlab.cee.redhat.com/rhos-gitops/examples.git"
    path: "environments/cifmw-demo/controlplane"
    targetRevision: "main"
  openstack-dataplane:
    repoURL: "https://gitlab.cee.redhat.com/rhos-gitops/examples.git"
    path: "environments/cifmw-demo/dataplane"
    targetRevision: "main"
```

Patch examples (only if the overlay's `editProfile` allows that path, GVK `helm.sh/v1/Values` or plain YAML `helm.sh/v1/Values`, and the JSON pointer — otherwise the server denies):

* Promote an overlay: set `applications.<app>.targetRevision` to the merged SHA from the content PR (this is the normal promotion path).
* Enable/disable an app: set `applications.<app>.enabled`.
* Swap a component entry: whole-array pointer `/applications/<app>/kustomize/components`, not an index.

Constraints: single-document YAML only (multi-doc is forbidden); edits must stay within `allowedPaths`/`allowedFieldPaths`.

Never edit `argocd/` — that path is a forbidden prefix and never in `allowedPaths`.

For topology and values precedence, see the `rhoso-gitops` pattern docs in `./github.com/validatedpatterns/rhoso-gitops/` and `./gitlab/rhos-gitops/examples/`.
