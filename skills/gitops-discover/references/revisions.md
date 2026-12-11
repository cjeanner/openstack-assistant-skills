# Resolving the Deployed Revision

Use the `argocd-readonly` skill for all ArgoCD/oc reads — do not duplicate its commands here.

* **Auth:** follow the `argocd-readonly` skill auth reference — `ARGOCD_AUTH_TOKEN` + `--grpc-web`; never `argocd login`.
* **Read revision:** follow the `argocd-readonly` skill listing reference and `argocd-application-status` target-revision reference to extract:
  * `status.sync.revision` — actually synced revision (preferred, empty if never synced).
  * `spec.source.targetRevision` or `spec.sources[].targetRevision` — desired revision; on multi-source apps the first source holds the overlay SHA. Classification (pinned SHA vs tag vs floating branch) is in `argocd-application-status/references/target-revision.md`.

This skill adds only the overlay-specific selection logic on top of those reads. For multi-source apps match `spec.sources[]` by `repoURL` and use `status.sync.revisions[]` (plural) at the same index; single-source uses `status.sync.revision`:

* `status.sync.revisions[]`/`status.sync.revision` is 40-char hex → use it as `deployedCommitSha`.
* Otherwise, if `spec.source.targetRevision` (or matched `spec.sources[].targetRevision`) is 40-char hex → use it.
* Otherwise, report “floating branch/tag” and ask the operator for the pinned SHA; never invent one.

Validate before checkout:

```bash
echo "$SHA" | grep -Eq '^[0-9a-f]{40}$' || echo "invalid SHA"
```

The `gitops-mcp` server verifies via `merge-base --is-ancestor` that the SHA is a real commit on `baseBranch`; off-branch SHAs are refused at `GET /checkout/...` with `422`.

For namespace-wide discovery, reuse the listing patterns in the `argocd-readonly` skill instead of re-listing them here.
