# targetRevision Classification

`targetRevision` lives at `spec.source.targetRevision` or, on multi-source apps, `spec.sources[].targetRevision`.

## Classes

* **pinned SHA** — 40-char lowercase hex (`^[0-9a-f]{40}$`). Reproducible, expected in production after GitOps promotion. Example: `abc123...`
* **tag** — heuristic for tag-like names (e.g. `v1.2.3`). Note: a tag and a branch are indistinguishable by name alone; treat as heuristic, not proof. See guidance.
* **floating branch** — branch name (`main`, `master`, `HEAD`, `refs/heads/main`). Tracks latest commit; flag as `floating` (non-pinned).
* **empty/missing** — defaults to `HEAD`; treat as floating.

Classification is heuristic — only `git ls-remote` can prove tag vs branch. Prefer `pinned` vs `non-pinned`.

## Inspect

```bash
oc get application <APP> -n <NS> -o json | jq -r '.spec.source.targetRevision // (.spec.sources[] | select(.repoURL == "<overlay-repoURL>") | .targetRevision) // .spec.sources[0].targetRevision // "(none)"'
argocd app get <APP> --grpc-web -o json | jq -r '.spec.source.targetRevision // (.spec.sources[] | select(.repoURL == "<overlay-repoURL>") | .targetRevision) // .spec.sources[0].targetRevision // "(none)"'
```

For multi-source apps ArgoCD populates `status.sync.revisions[]` (plural matching `spec.sources[]` order) and `status.sync.revision` may be empty. Match by `repoURL`:

```bash
oc get application <APP> -n <NS> -o json | jq -r '.status.sync.revisions // [.status.sync.revision] | join(", ")'
```

## Classify (jq helper — pinned vs non-pinned)

```bash
jq -r '
  def rev: .spec.source.targetRevision // .spec.sources[0].targetRevision // "";
  "\(.metadata.name) \(rev) \(if rev | test("^[0-9a-f]{40}$") then "pinned" else "non-pinned" end)"
'
```

Extended heuristic (optional):

```bash
jq -r '
  def rev: .spec.source.targetRevision // .spec.sources[0].targetRevision // "";
  "\(.metadata.name) \(rev) \(if rev | test("^[0-9a-f]{40}$") then "pinned" elif rev == "HEAD" or rev == "" then "floating" elif rev | test("^v[0-9]") then "tag-like" else "branch-like" end)"
'
```

## Bulk Inventory

```bash
oc get applications -n vp-gitops -o json | jq -r '.items[] | [.metadata.name, (.spec.source.targetRevision // .spec.sources[0].targetRevision // ""), (.status.sync.revisions[0] // .status.sync.revision // "")] | @tsv' | while IFS="$(printf "\t")" read -r app desired synced; do
  if echo "$desired" | grep -Eq '^[0-9a-f]{40}$'; then cls=pinned
  elif [ "$desired" = "HEAD" ] || [ "$desired" = "main" ] || [ "$desired" = "master" ]; then cls=floating
  elif echo "$desired" | grep -Eq '^v[0-9]'; then cls=tag-like
  elif [ -z "$desired" ]; then cls=floating
  else cls=branch-like; fi
  echo "$app $desired ($cls) synced=$synced"
done
```

## Guidance

* Production overlays managed by `gitops-mcp` should be `pinned` — see `gitops-discover` for resolution to `deployedCommitSha`.
* `floating` branch apps are typical for dev previews (e.g. `rhoso-18.yaml` at `main`). Promotion is declarative: after the overlay content PR merges, open a second `gitops-mcp` proposal that sets `applications.<app>.targetRevision` in the override file (`vp-overrides/rhoso-18.yaml` / `overrides/values-rhoso-gitops.yaml`) to the merged SHA. No `argocd` CLI — Git is the source of truth.
* If `status.sync.revisions[]`/`.revision` differs from desired SHA, the app is OutOfSync/pending sync; report via `argocd-readonly` listing reference.
