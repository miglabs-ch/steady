#!/usr/bin/env bash
# Anonymity gate for this public showcase repository.
#  1. Every e-mail address in tracked files, commit authors and commit messages
#     must be noreply@example.com.
#  2. Every bundle identifier (and app group) must start with com.example.
#  3. gitleaks finds no secret in the git history.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

allowed_email="noreply@example.com"
email_regex='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
failed=0

fail() {
  echo "✗ $1"
  failed=1
}

mapfile -d '' listed < <(git ls-files -z --cached --others --exclude-standard)
files=()
for f in "${listed[@]}"; do
  [[ -f "$f" ]] && files+=("$f") # skip files deleted but not yet staged
done

# 1a. E-mail addresses in files.
bad_emails=$(grep -IEoh -- "$email_regex" "${files[@]}" 2>/dev/null | sort -u | grep -vxF "$allowed_email" || true)
if [[ -n "$bad_emails" ]]; then
  fail "Unexpected e-mail address(es) in files:"
  echo "$bad_emails" | sed 's/^/    /'
fi

# 1b. Commit metadata and messages (only if there is at least one commit).
if git rev-parse --verify --quiet HEAD >/dev/null; then
  bad_meta=$(git log --all --format='%ae%n%ce' | sort -u | grep -vxF "$allowed_email" || true)
  if [[ -n "$bad_meta" ]]; then
    fail "Commit author/committer e-mail(s) other than $allowed_email:"
    echo "$bad_meta" | sed 's/^/    /'
  fi
  bad_msg=$(git log --all --format='%B' | grep -Eo -- "$email_regex" | sort -u | grep -vxF "$allowed_email" || true)
  if [[ -n "$bad_msg" ]]; then
    fail "E-mail address(es) in commit messages:"
    echo "$bad_msg" | sed 's/^/    /'
  fi
fi

# 2. Bundle identifiers and app groups.
#    Reverse-DNS identifiers outside com.example are rejected, except Apple's own
#    entitlement and extension-point keys (com.apple.*).
config_files=()
for f in "${files[@]}"; do
  case "$f" in
    project.yml | *.plist | *.entitlements | *.swift | *.xcstrings) config_files+=("$f") ;;
  esac
done
if ((${#config_files[@]})); then
  bad_ids=$(grep -IEoh -- '(group\.)?\bcom\.[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*' "${config_files[@]}" 2>/dev/null \
    | sed 's/^group\.//' | sort -u | grep -Ev '^com\.(example|apple)(\.|$)' || true)
  if [[ -n "$bad_ids" ]]; then
    fail "Identifier(s) outside com.example:"
    echo "$bad_ids" | sed 's/^/    /'
  fi
fi
bad_bundle=$(grep -hE '^\s*(PRODUCT_BUNDLE_IDENTIFIER|INFOPLIST_KEY_WKCompanionAppBundleIdentifier|bundleIdPrefix):' project.yml \
  | awk '{print $2}' | grep -Ev '^com\.example(\.|$)' || true)
if [[ -n "$bad_bundle" ]]; then
  fail "Bundle identifier(s) not starting with com.example:"
  echo "$bad_bundle" | sed 's/^/    /'
fi

# 3. Secrets.
if ! command -v gitleaks >/dev/null 2>&1; then
  fail "gitleaks is not installed"
else
  if git rev-parse --verify --quiet HEAD >/dev/null; then
    gitleaks git --no-banner --redact --log-level warn . || fail "gitleaks found a potential secret in the history"
  fi
  for f in "${files[@]}"; do
    gitleaks dir --no-banner --redact --log-level warn -- "$f" || fail "gitleaks found a potential secret in $f"
  done
fi

if ((failed)); then
  echo "Anonymity check failed."
  exit 1
fi
echo "✓ Anonymity check passed (e-mails, identifiers, gitleaks)."
