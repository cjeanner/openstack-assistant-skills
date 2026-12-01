#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

python3 - "$REPO_ROOT" <<'PYEOF'
import os
import re
import sys
import yaml

repo_root = sys.argv[1]
errors = []

MAX_SKILL_BYTES = 4096
BIDI_CHARS = {
    0x061C, 0x200E, 0x200F, 0x202A, 0x202B, 0x202C,
    0x202D, 0x202E, 0x2066, 0x2067, 0x2068, 0x2069,
}

SECRET_PATTERNS = [
    ("PEM private key", re.compile(r"-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----")),
    ("OpenSSH private key", re.compile(r"-----BEGIN OPENSSH PRIVATE KEY-----")),
    ("GitHub token", re.compile(r"\b(?:ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}\b")),
    ("GitHub PAT", re.compile(r"\bgithub_pat_[A-Za-z0-9_]{20,}\b")),
    ("GitLab token", re.compile(r"\bglpat-[A-Za-z0-9_-]{20,}\b")),
    ("AWS access key", re.compile(r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b")),
    ("JWT", re.compile(r"\beyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b")),
    ("OS_PASSWORD assignment", re.compile(r"(?i)\bOS_PASSWORD\s*[:=]\s*\S+")),
]

# Imperative unsafe command patterns that must never appear inside skills/recipes.
PROHIBITED_DIRECTIVES = [
    ("direct oc apply", re.compile(r"(?i)\boc\s+(?:apply|patch|create|delete|edit)\b")),
    ("direct kubectl write", re.compile(r"(?i)\bkubectl\s+(?:apply|patch|create|delete|edit)\b")),
    ("direct push to main", re.compile(r"(?i)\bgit\s+push\s+(?:origin\s+)?(?:main|master)\b")),
    ("force push", re.compile(r"(?i)\bgit\s+push\s+.*(?:--force|-f)\b")),
    ("auto-merge PR", re.compile(r"(?i)\bgh\s+pr\s+merge\b")),
]


def scan_common_hygiene(rel_path: str, content: str, check_prohibited: bool) -> None:
    for idx, ch in enumerate(content):
        if ord(ch) in BIDI_CHARS:
            errors.append(f"{rel_path}: forbidden Unicode bidi control U+{ord(ch):04X} at offset {idx}")
    for name, rx in SECRET_PATTERNS:
        if rx.search(content):
            errors.append(f"{rel_path}: matched secret pattern ({name})")
    if check_prohibited:
        for name, rx in PROHIBITED_DIRECTIVES:
            if rx.search(content):
                errors.append(f"{rel_path}: contains prohibited directive ({name})")


# 1. Validate all skills under skills/<skill-name>/SKILL.md
skills_dir = os.path.join(repo_root, "skills")
if not os.path.isdir(skills_dir):
    errors.append("missing skills/ directory")
else:
    skill_dirs = sorted(
        d for d in os.listdir(skills_dir)
        if os.path.isdir(os.path.join(skills_dir, d))
    )
    if not skill_dirs:
        errors.append("no skill directories found under skills/")

    for skill_name in skill_dirs:
        skill_path = os.path.join(skills_dir, skill_name)
        skill_md = os.path.join(skill_path, "SKILL.md")
        rel_skill_md = os.path.relpath(skill_md, repo_root)

        if not os.path.isfile(skill_md):
            errors.append(f"{rel_skill_md}: missing SKILL.md")
            continue

        with open(skill_md, "r", encoding="utf-8") as fh:
            raw = fh.read()

        size_bytes = len(raw.encode("utf-8"))
        if size_bytes > MAX_SKILL_BYTES:
            errors.append(f"{rel_skill_md}: size {size_bytes} bytes exceeds {MAX_SKILL_BYTES}-byte token budget")

        scan_common_hygiene(rel_skill_md, raw, check_prohibited=True)

        # Frontmatter check
        m = re.match(r"^---\n(.*?)\n---\n", raw, re.DOTALL)
        if not m:
            errors.append(f"{rel_skill_md}: missing YAML frontmatter delimited by ---")
            continue
        try:
            fm = yaml.safe_load(m.group(1))
        except yaml.YAMLError as exc:
            errors.append(f"{rel_skill_md}: invalid YAML frontmatter: {exc}")
            continue

        if not isinstance(fm, dict):
            errors.append(f"{rel_skill_md}: frontmatter must be a YAML mapping")
            continue
        if fm.get("name") != skill_name:
            errors.append(f"{rel_skill_md}: frontmatter name {fm.get('name')!r} must match directory name {skill_name!r}")
        if not re.match(r"^[a-z0-9][a-z0-9-]{1,62}$", str(fm.get("name", ""))):
            errors.append(f"{rel_skill_md}: frontmatter name must be lowercase alphanumeric/hyphenated")
        desc = str(fm.get("description", "")).strip()
        if not desc or len(desc) < 20:
            errors.append(f"{rel_skill_md}: frontmatter description must be non-empty and descriptive")

        # Validate relative markdown links in SKILL.md
        for link_target in re.findall(r"\[[^\]]+\]\(([^)]+)\)", raw):
            if link_target.startswith(("http://", "https://", "#", "mailto:")):
                continue
            target_path = os.path.normpath(os.path.join(skill_path, link_target.split("#", 1)[0]))
            if not os.path.isfile(target_path):
                errors.append(f"{rel_skill_md}: broken relative link {link_target!r}")

        # Validate all reference markdown files
        refs_dir = os.path.join(skill_path, "references")
        if os.path.isdir(refs_dir):
            for fname in sorted(os.listdir(refs_dir)):
                fpath = os.path.join(refs_dir, fname)
                if not os.path.isfile(fpath):
                    continue
                rel_ref = os.path.relpath(fpath, repo_root)
                with open(fpath, "r", encoding="utf-8") as rfh:
                    ref_raw = rfh.read()
                scan_common_hygiene(rel_ref, ref_raw, check_prohibited=True)

# 2. Validate Goose recipes under recipes/*.yaml
recipes_dir = os.path.join(repo_root, "recipes")
if not os.path.isdir(recipes_dir):
    errors.append("missing recipes/ directory")
else:
    recipe_files = sorted(
        f for f in os.listdir(recipes_dir)
        if f.endswith((".yaml", ".yml"))
    )
    if not recipe_files:
        errors.append("no recipe YAML files found under recipes/")

    for rf in recipe_files:
        rpath = os.path.join(recipes_dir, rf)
        rel_rpath = os.path.relpath(rpath, repo_root)
        with open(rpath, "r", encoding="utf-8") as fh:
            raw = fh.read()
        scan_common_hygiene(rel_rpath, raw, check_prohibited=True)
        try:
            doc = yaml.safe_load(raw)
        except yaml.YAMLError as exc:
            errors.append(f"{rel_rpath}: invalid YAML: {exc}")
            continue
        if not isinstance(doc, dict):
            errors.append(f"{rel_rpath}: recipe root must be a YAML mapping")
            continue
        for req_field in ("version", "title", "description", "prompt"):
            if not str(doc.get(req_field, "")).strip():
                errors.append(f"{rel_rpath}: missing required recipe field {req_field!r}")
        params = doc.get("parameters", [])
        if not isinstance(params, list) or not params:
            errors.append(f"{rel_rpath}: recipe must define at least one parameter")
        else:
            seen_keys = set()
            for p in params:
                if not isinstance(p, dict):
                    errors.append(f"{rel_rpath}: parameter entry must be a mapping")
                    continue
                key = p.get("key")
                if not key or key in seen_keys:
                    errors.append(f"{rel_rpath}: missing or duplicate parameter key {key!r}")
                seen_keys.add(key)
                if p.get("input_type") not in ("string", "number", "boolean", "select", "date", "file"):
                    errors.append(f"{rel_rpath}: invalid input_type {p.get('input_type')!r} for parameter {key!r}")
                if p.get("requirement") not in ("required", "optional", "user_prompt"):
                    errors.append(f"{rel_rpath}: invalid requirement {p.get('requirement')!r} for parameter {key!r}")

# 3. Validate manifests/kustomization.yaml file references
kust_path = os.path.join(repo_root, "manifests", "kustomization.yaml")
if not os.path.isfile(kust_path):
    errors.append("missing manifests/kustomization.yaml")
else:
    with open(kust_path, "r", encoding="utf-8") as fh:
        kust_raw = fh.read()
    scan_common_hygiene("manifests/kustomization.yaml", kust_raw, check_prohibited=False)
    kust = yaml.safe_load(kust_raw)
    for cm in kust.get("configMapGenerator", []):
        for entry in cm.get("files", []):
            src = entry.split("=", 1)[1] if "=" in entry else entry
            resolved = os.path.normpath(os.path.join(os.path.dirname(kust_path), src))
            if not os.path.isfile(resolved):
                errors.append(f"manifests/kustomization.yaml: missing referenced file {src!r}")

if errors:
    print("Skill validation FAILED:", file=sys.stderr)
    for e in errors:
        print(f"  - {e}", file=sys.stderr)
    sys.exit(1)

print("All skills, references, recipes, and manifests passed validation.")
PYEOF
