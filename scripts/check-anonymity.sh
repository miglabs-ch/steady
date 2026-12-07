#!/usr/bin/env bash
# Anonymity gate for this public showcase repository.
#  1. Commits: author and committer are "Steady Contributors <noreply@example.com>"
#     (dependabot[bot] tolerated), dates in UTC (+0000).
#  2. E-mail addresses: only noreply@example.com (and Dependabot's), in files,
#     commit messages and every patch of the history (`git log --all -p`).
#  3. Reverse-DNS identifiers: only com.example (Apple's own com.apple keys are allowed).
#  4. No signing settings and no absolute home-directory paths.
#  5. Images and PDFs carry no EXIF, XMP, IPTC or author metadata (exiftool).
#  6. gitleaks finds no secret, in the working tree and in the history.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

allowed_name="Steady Contributors"
allowed_email="noreply@example.com"
bot_name="dependabot[bot]"
bot_emails=("49699333+dependabot[bot]@users.noreply.github.com" "support@github.com")
email_regex='[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'
failed=0

fail() {
  echo "✗ $1"
  failed=1
}

report() { sed 's/^/    /'; }

# Drops allowed e-mails and asset names such as icon@2x.png.
filter_emails() {
  grep -vxF -e "$allowed_email" "${bot_emails[@]/#/-e}" | grep -Ev '@[0-9]x\.' || true
}

mapfile -d '' listed < <(git ls-files -z --cached --others --exclude-standard)
files=()
for f in "${listed[@]}"; do
  [[ -f "$f" ]] && files+=("$f") # skip files deleted but not yet staged
done

# 1. Commit identities and dates.
has_history=0
git rev-parse --verify --quiet HEAD >/dev/null && has_history=1
if ((has_history)); then
  bad_names=$(git log --all --format='%an%n%cn' | sort -u | grep -vxF -e "$allowed_name" -e "$bot_name" || true)
  if [[ -n "$bad_names" ]]; then
    fail "Commit author/committer name(s) other than \"$allowed_name\":"
    echo "$bad_names" | report
  fi
  bad_meta=$(git log --all --format='%ae%n%ce' | sort -u | filter_emails)
  if [[ -n "$bad_meta" ]]; then
    fail "Commit author/committer e-mail(s) other than $allowed_email:"
    echo "$bad_meta" | report
  fi
  bad_dates=$(git log --all --format='%h %ad | %cd' --date=format:%z | grep -vE '^[0-9a-f]+ \+0000 \| \+0000$' || true)
  if [[ -n "$bad_dates" ]]; then
    fail "Commit date(s) not in UTC (+0000):"
    echo "$bad_dates" | report
  fi
fi

# 2. E-mail addresses in files, commit messages and the full history.
if ((${#files[@]})); then
  bad_emails=$(grep -IEoh -- "$email_regex" "${files[@]}" 2>/dev/null | sort -u | filter_emails)
  if [[ -n "$bad_emails" ]]; then
    fail "Unexpected e-mail address(es) in files:"
    echo "$bad_emails" | report
  fi
fi
if ((has_history)); then
  bad_history=$(git log --all -p --format='%B' | grep -aEo -- "$email_regex" | sort -u | filter_emails)
  if [[ -n "$bad_history" ]]; then
    fail "Unexpected e-mail address(es) in commit messages or history:"
    echo "$bad_history" | report
  fi
fi

# 3. Reverse-DNS identifiers: com.example only (plus Apple's com.apple.* keys,
#    required by entitlements and extension points).
if ((${#files[@]})); then
  bad_ids=$(grep -IEoh -- '\b(com|ch|io|dev|org|net|fr|de)\.[A-Za-z][A-Za-z0-9-]*(\.[A-Za-z0-9-]+)*' "${files[@]}" 2>/dev/null \
    | sort -u | grep -Ev '^com\.(example|apple)(\.|$)' || true)
  if [[ -n "$bad_ids" ]]; then
    fail "Reverse-DNS identifier(s) outside com.example:"
    echo "$bad_ids" | report
  fi
fi

# 4. Signing settings and absolute home-directory paths. The brackets keep this
#    script from matching its own patterns.
forbidden='DEVELOPMENT[_]TEAM|CODE[_]SIGN_IDENTITY|PROVISIONIN[G]|/[U]sers/|/[h]ome/|C:\\[U]sers'
if ((${#files[@]})); then
  bad_settings=$(grep -IEn -- "$forbidden" "${files[@]}" 2>/dev/null || true)
  if [[ -n "$bad_settings" ]]; then
    fail "Signing setting(s) or absolute home path(s):"
    echo "$bad_settings" | report
  fi
fi

# 5. Image and PDF metadata.
media=()
for f in "${files[@]}"; do
  case "${f,,}" in
    *.png | *.jpg | *.jpeg | *.heic | *.heif | *.gif | *.tif | *.tiff | *.webp | *.pdf) media+=("$f") ;;
  esac
done
if ((${#media[@]})); then
  if ! command -v exiftool >/dev/null 2>&1; then
    fail "exiftool is not installed, cannot check ${#media[@]} image/PDF file(s)"
  else
    for f in "${media[@]}"; do
      meta=$(exiftool -q -q -s -G1 -EXIF:all -XMP:all -IPTC:all -Author -Artist -Creator -Copyright -OwnerName -- "$f" || true)
      if [[ -n "$meta" ]]; then
        fail "Metadata in $f:"
        echo "$meta" | report
      fi
    done
  fi
fi

# 6. Secrets: one scan of the working tree (.git excluded by .gitleaks.toml), one of the history.
if ! command -v gitleaks >/dev/null 2>&1; then
  fail "gitleaks is not installed"
else
  gitleaks dir --no-banner --redact --log-level warn --config .gitleaks.toml . \
    || fail "gitleaks found a potential secret in the working tree"
  if ((has_history)); then
    gitleaks git --no-banner --redact --log-level warn . || fail "gitleaks found a potential secret in the history"
  fi
fi

if ((failed)); then
  echo "Anonymity check failed."
  exit 1
fi
echo "✓ Anonymity check passed (identities, UTC dates, e-mails, identifiers, signing, paths, metadata, gitleaks)."
