#!/usr/bin/env bash
# check-leaks.sh [DIR]: fail if DIR (default: repo root) holds emails, private IPs or denylist words.
dir=${1:-$(cd "$(dirname "$0")/.." && pwd)}
deny=${AIKIT_DENYLIST:-$HOME/.config/ai-kit/denylist}
[ -d "$dir" ] || { echo "check-leaks: $dir is not a directory" >&2; exit 2; }
cd "$dir" || exit 2
# Skipped: git data, tests, and the owner's build notes (decided before publishing).
files=$(find . \( -name .git -o -path ./tests -o -name .superpowers \) -prune -o \
  -type f -print)
hits=
scan() { # scan LABEL grep-args...
  local out; out=$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 grep -nHI "${@:2}" 2>/dev/null)
  [ -n "$out" ] && hits="$hits$1:
$out
"
}
# Blank out allowed noreply@ addresses first, so a real email on the same line still hits.
emails=$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 grep -nHI -e . 2>/dev/null |
  sed -E 's/noreply@[A-Za-z0-9.-]+//g' |
  grep -E '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}')
[ -n "$emails" ] && hits="${hits}email:
$emails
"
scan "private IP" -E '(^|[^0-9.])(10\.[0-9]+\.[0-9]+\.[0-9]+|192\.168\.[0-9]+\.[0-9]+|172\.(1[6-9]|2[0-9]|3[01])\.[0-9]+\.[0-9]+)([^0-9]|$)'
if [ -n "${AIKIT_DENYLIST:-}" ] && [ ! -r "$deny" ]; then echo "check-leaks: warning: denylist $deny not readable" >&2; fi
if [ -r "$deny" ]; then # drop CRs and blank lines: an empty pattern would match everything
  dl=$(mktemp); tr -d '\r' < "$deny" | grep -v '^[[:space:]]*$' > "$dl"
  [ -s "$dl" ] && scan "denylist" -iF -f "$dl"
  rm -f "$dl"
fi
[ -z "$hits" ] || { printf '%s' "$hits" >&2; echo "check-leaks: possible personal data found" >&2; exit 1; }
