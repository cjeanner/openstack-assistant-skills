# Editing Scope

Each overlay has an `editProfile` (Semantic Diff Gate) enforced server-side in `internal/gitops/semantdiff/gate.go`:

* `allowedPaths` — repo-relative globs (e.g. `clusters/prod/controlplane/version/*.yaml`). Files outside are rejected. Forbidden prefixes (from `policy.ValidateRepoRelativePath`) are never allowed: `.git`, `.github`, `.gitlab-ci.yml`, `CODEOWNERS`, `argocd`, `policies` — even if a glob tried to match them.
* `allowedGVKs` — e.g. `core.openstack.org/v1beta1/OpenStackVersion`, `dataplane.openstack.org/v1beta1/OpenStackDataPlaneDeployment`, `kustomize.config.k8s.io/v1beta1/Kustomization`, or synthetic `helm.sh/v1/Values` for plain Helm values files (no `apiVersion`/`kind`). Changing `apiVersion`/`kind` in a patch is forbidden.
* `allowedFieldPaths` — RFC 6901 JSON Pointers (e.g. `/spec/targetVersion`, `/spec/nodeSets/*`). `/*` suffix means the field and any sub-path. Only pointers matching this list may change.
* `deniedFieldPaths` — per-overlay denials (e.g. `/metadata/annotations/argocd.argoproj.io~1sync-options`). Plus always-denied C2 execution primitives hard-coded in `hardcodedDeniedPointers`: `/spec/ansibleExtraVars`, `/spec/ansibleExtraVars/*`, `/spec/ansibleTags`, `/spec/ansibleSkipTags`, `/spec/ansibleEEEnvConfigMapName`, `/spec/ansibleJobNodeSelector`, `/spec/ansibleJobNodeSelector/*`, `/spec/ansibleLimit` — any touch → deny.
* `allowFileCreation` / `allowFileDeletion` — usually `false` (default). Creating/deleting files is denied unless explicitly allowed; new files must be `100644` regular files, no symlinks (`120000`), no executables, no renames/copies.
* `maxFiles` (default 4) and `maxDiffBytes` (default 8192 from `limits`) — caps on touched files and diff size.
* Hygiene gates before apply: `CheckSafeText` rejects Trojan Source bidi controls (`U+061C`, `U+200E/F`, `U+202A-E`, `U+2066-9`) and control chars; `ScanSecrets` rejects PEM/GitHub/GitLab/AWS/JWT/`OS_PASSWORD`/`Authorization: Bearer` patterns in diff and file contents; binary patches, mode changes, and multi-document YAML are forbidden.

Example inspection before editing:

```bash
ls -R clusters/prod/controlplane/version/
cat clusters/prod/controlplane/version/openstack-version.yaml
# Confirm the GVK and field are in the allowed set before changing
```

Example allowed edits:

* Bump `/spec/targetVersion` in `OpenStackVersion` (when `allowedFieldPaths` includes it)
* Adjust `/spec/nodeSets/*` in `OpenStackDataPlaneDeployment` (when `/*` wildcard is allowed)
* Update `/resources/*` or `/metadata/annotations/*` when explicitly allowed

Example denied edits:

* Changing `/metadata/annotations/argocd.argoproj.io~1sync-options` (commonly in `deniedFieldPaths`)
* Touching `argocd/` or `policies/` (never in `allowedPaths`, forbidden prefix)
* Setting `/spec/ansibleExtraVars` (and the other hard-coded C2 fields above) to inject Ansible execution primitives (always denied); `servicesOverride` is not hard-coded — it is allowed when `allowedFieldPaths` includes it (e.g. `examples/policy.yaml` allows `/spec/servicesOverride/*`)
