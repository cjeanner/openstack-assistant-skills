# Listing Overlays

Tool `gitops_list_overlays` takes no arguments (`InputSchema: {type: object, properties:{}}`) and returns the administrator-owned overlay set wired from `policy.yaml`:

```json
{
  "overlays": [
    {
      "id": "prod-controlplane",
      "forge": "github",
      "repoURL": "https://github.com/org/rhoso-gitops.git",
      "baseBranch": "main",
      "branchPrefix": "ai-proposed/",
      "allowedPaths": ["clusters/prod/controlplane/**"],
      "argoApp": "rhoso-prod-ctlplane-version",
      "maxOpenProposals": 3
    }
  ],
  "maxArchiveBytes": 1048576,
  "maxDiffBytes": 8192,
  "workflow": [
    "1. For each overlay, query its Argo CD Application (argoApp) for status.sync.revision.",
    "2. Call gitops_checkout with {id, deployedCommitSha} per overlay, then run each returned downloadCommand in your shell; it downloads, extracts and creates a local git baseline in ./<id>.",
    "3. Edit files locally and 'git diff' to produce a minimal unified diff per overlay.",
    "4. Call gitops_submit_patches with {id, baseCommitSha, unifiedDiff, rationale} per overlay."
  ]
}
```

* `argoApp` is a metadata hint from `policy.yaml` naming the ArgoCD Application that deploys the overlay; if empty, use the `argocd-readonly` skill to list applications or ask the operator.
* `allowedPaths` here is the checkout read scope; the write scope (`editProfile.allowedPaths`, `allowedGVKs`, `allowedFieldPaths`) is enforced at `gitops_submit_patches` and not exposed in this list.
* Each overlay also exposes `forge` (`github|gitlab|forgejo|bitbucket|gerrit|standalone`), `repoURL`, `baseBranch` (default `main`), `branchPrefix` (default `ai-proposed/`, always ends with `/`), and `maxOpenProposals` (default 3).
* Respect `maxArchiveBytes` (default 1 MiB) and `maxDiffBytes` (default 8192) from `limits` — larger checkouts or patches are rejected.
