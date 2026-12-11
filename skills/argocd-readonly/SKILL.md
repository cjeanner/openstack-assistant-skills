---
name: argocd-readonly
description: Inspect ArgoCD applications, state, diffs, and logs via read-only argocd/oc commands on VP (vp-gitops) or openshift-gitops deployments, without mutating resources
user-invocable: true
allowed-tools: ["Bash", "Read", "Grep"]
context: fork
---

# ArgoCD Read-Only Access

Inspect ArgoCD applications, state, diffs, logs, and manifests without mutating resources.

## Rules & Conventions

* **Read-only allowlist (strict):** The token in `ARGOCD_AUTH_TOKEN` may grant elevated access, so ONLY run these read-only commands:
  * `argocd`: `version`, `app list|get|diff|resources|manifests|history|logs`, and `proj|repo|cluster list|get`. Authentication happens via `ARGOCD_AUTH_TOKEN` (see [auth](references/auth.md)); `login` is not needed.
  * `oc`: `get`, `describe`, `logs`.
  * **Everything else is forbidden**—including any mutating commands and the `--refresh` / `--hard-refresh` flags (which update app cache/state and can trigger an automated sync). Report findings and recommended next steps; act only on explicit user request.

* **Prerequisites:** `argocd`, `oc`, and `jq` CLIs. Always pass `--grpc-web` to `argocd` commands.

* **Output format:** Prefer `-o json` (or `-o yaml`) for agent parsing on `argocd` and `oc` commands (default tables drop fields; `-o name` and `-o wide` also work). *Exception:* `argocd app diff` is plain text only.

## Usage

1. **Authenticate** — see [auth](references/auth.md) if not logged in or the token expired.
2. **List & inspect apps** — jq-based filtering and summaries in [listing](references/listing.md).
3. **Diff desired vs live** — drift classification and pre-push local preview in [diffing](references/diffing.md).
4. **Diagnose** — resources, manifests, history, logs, events, rendered Helm values in [diagnostics](references/diagnostics.md).
5. **App config** — for auto-sync / targetRevision (SHA vs tag vs branch) audits see the `argocd-application-status` skill.

## Docs

Replace `VERSION` with the server tag from `argocd version` (prepend `v` if missing):

* User guide: https://github.com/argoproj/argo-cd/tree/VERSION/docs/
* CLI reference: https://github.com/argoproj/argo-cd/tree/VERSION/docs/user-guide/commands
* App spec: https://github.com/argoproj/argo-cd/blob/VERSION/docs/user-guide/application-specification.md
