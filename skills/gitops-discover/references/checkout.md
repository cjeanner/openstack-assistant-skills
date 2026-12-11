# Checkout at the Deployed Revision

Call `gitops_checkout` (InputSchema: `overlays[{id, deployedCommitSha}]`, optional `inline` boolean, default `false`) with one entry per overlay pinned to the live ArgoCD SHA:

```json
{
  "overlays": [
    {"id": "prod-controlplane", "deployedCommitSha": "abc123abc123abc123abc123abc123abc123abcd"},
    {"id": "prod-dataplane", "deployedCommitSha": "def456def456def456def456def456def456def4"}
  ]
}
```

Shell-capable agents get a streaming download (no archive in context):

```json
{
  "id": "prod-controlplane",
  "status": "ok",
  "baseCommitSha": "abc123abc123abc123abc123abc123abc123abcd",
  "archiveFormat": "tar.gz",
  "downloadPath": "/checkout/prod-controlplane.tgz?sha=abc123...",
  "downloadCommand": "mkdir -p 'prod-controlplane' && curl -sS --fail-with-body \"${MCP_PROXY_URL:-http://127.0.0.1:9100}/checkout/prod-controlplane.tgz?sha=abc123...\" | tar -xzf - -C 'prod-controlplane' && git -C 'prod-controlplane' init -q && git -C 'prod-controlplane' add -A && git -C 'prod-controlplane' -c user.name=baseline -c user.email=baseline@localhost commit -q -m 'baseline abc123...'",
  "suggestedDir": "prod-controlplane",
  "note": "Run downloadCommand in your shell. The SHA is verified against the protected base branch at download time; on failure curl prints the server's error."
}
```

Run each `downloadCommand` verbatim — it does `GET /checkout/{id}.tgz?sha=<40-hex>` through the loopback `mcp-auth-proxy` (`http://127.0.0.1:9100`, injects the projected ServiceAccount token, honors `${MCP_PROXY_URL}` override), extracts the gzip tar of only `allowedPaths` into `./<id>`, and creates a local git baseline for `git diff`. The server returns `422` if the SHA is not a real commit on `baseBranch` or not an ancestor, `400` if not 40-char lowercase hex, and `404` for unknown overlay. Response header `X-Base-Commit-Sha` echoes the SHA.

If you have no shell, pass `"inline": true` to receive `archiveBase64` (`tar.gz;base64`), `archiveBytes`, and `files` in the tool result instead.

After materialization:

```bash
ls prod-controlplane/
git -C prod-controlplane log --oneline -1
git -C prod-controlplane status
```

Keep the returned `baseCommitSha` — it must be passed unchanged as `baseCommitSha` to `gitops_submit_patches`, where it is verified as an ancestor of `baseBranch` (off-branch → rejection; stale ancestor passes).
