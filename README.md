# openstack-assistant-skills

Agent Skills and Goose workflow recipes for **Red Hat OpenStack Services on OpenShift (RHOSO)** `OpenStackAssistant` instances.

> **Security Boundary Notice:** Skills and recipes improve operational accuracy, diff quality, and human handoff UX. They are **never** an authorization or access-control boundary. All hard security guarantees (authentication, exact ServiceAccount allow-lists, path/GVK/stage invariants, C2 data-plane prohibitions, commit signing, branch protection, and human-only Argo CD SHA promotion) are enforced server-side by `openstack-gitops-mcp`, Git server rules/hooks, CI policy gates, and Argo CD.

## Repository Layout

```text
openstack-assistant-skills/
├── skills/
├── recipes/
```

## Delivery into `OpenStackAssistant`

### 1. Image-Baked Delivery (Recommended for Production)

Pin a signed semantic release tag (e.g., `v0.1.0`) and verify its SHA-256 tarball checksum inside the `openstack-goose` container image build so skills are immutable at runtime:

```dockerfile
ARG SKILLS_VERSION=v0.1.0
ARG SKILLS_SHA256=<published-release-tarball-sha256>

RUN curl -fsSL "https://github.com/openstack-k8s-operators/openstack-assistant-skills/archive/refs/tags/${SKILLS_VERSION}.tar.gz" -o /tmp/skills.tar.gz \
    && echo "${SKILLS_SHA256}  /tmp/skills.tar.gz" | sha256sum -c - \
    && mkdir -p /etc/openstack-goose/skills /etc/openstack-goose/recipes \
    && tar -xzf /tmp/skills.tar.gz --strip-components=1 -C /etc/openstack-goose/ \
       "openstack-assistant-skills-${SKILLS_VERSION#v}/skills" \
       "openstack-assistant-skills-${SKILLS_VERSION#v}/recipes" \
    && rm -f /tmp/skills.tar.gz
```

### 2. ConfigMap Projection via `spec.extraConfig` (Development / Admin Overrides)

Build admin-owned ConfigMaps using Kustomize:

```bash
kubectl kustomize --load-restrictor=LoadRestrictionsNone manifests/ | kubectl apply -f -
```

Then mount them read-only in `OpenStackAssistant.spec.extraConfig` at `/etc/openstack-goose/skills` and `/etc/openstack-goose/recipes`.

## Versioning & Release Convention

- Use Semantic Versioning tags (`vMAJOR.MINOR.PATCH`), signed with maintainer GPG/SSH keys.
- Every GitHub/Forge release publishes `SHA256SUMS` covering the release archive and every file under `skills/` and `recipes/`.
- Protect `main` with required status checks (`tests/validate-skills.sh`), `CODEOWNERS` approval, and signed commits.

## Local Validation

```bash
./tests/validate-skills.sh
```
