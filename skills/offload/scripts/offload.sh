#!/usr/bin/env bash
# Hand a text job to Gemini or a user-configured fallback AI, with a privacy guard.
# Usage: offload.sh [--private] [--force-public] <gemini|fallback|auto> "instruction" [< context]
# Exit: 0 ok, 2 usage, 3 provider not configured/unreachable, 4 provider API error, 5 refused (privacy).
set -uo pipefail

die() { echo "offload: $2" >&2; exit "$1"; }

# Config file gives defaults; variables already in the environment win.
keys="GEMINI_API_KEY GEMINI_MODEL FALLBACK_KIND FALLBACK_URL FALLBACK_MODEL FALLBACK_KEY FALLBACK_PRIVATE_OK"
for k in $keys; do
  if [ -n "${!k+x}" ]; then printf -v "_env_$k" %s "${!k}"; printf -v "_set_$k" 1; fi
done
cfg="${AIKIT_CONFIG:-$HOME/.config/ai-kit/config}"
[ -f "$cfg" ] && . "$cfg"
for k in $keys; do
  s="_set_$k"; e="_env_$k"
  [ -n "${!s:-}" ] && printf -v "$k" %s "${!e}"
done

private="" force=""
while [ $# -gt 0 ]; do
  case "$1" in
    --private) private=1; shift;;
    --force-public) force=1; shift;;
    *) break;;
  esac
done
provider="${1:-}"; instruction="${2:-}"
case "$provider" in gemini|fallback|auto) ;; *) die 2 'usage: offload.sh [--private] [--force-public] <gemini|fallback|auto> "instruction" [< context]';; esac
[ -n "$instruction" ] || die 2 "missing instruction"
[ $# -le 2 ] || die 2 "unexpected argument: $3 (flags go first)"

tmp=$(mktemp -d) || die 3 "cannot create temp dir"
trap 'rm -rf "$tmp"' EXIT
if [ -t 0 ]; then : > "$tmp/ctx"; else cat > "$tmp/ctx"; fi
{ printf '%s' "$instruction"
  [ -s "$tmp/ctx" ] && { printf '\n\n--- CONTEXT ---\n'; cat "$tmp/ctx"; }; } > "$tmp/prompt"

looks_private() {
  grep -Eiq -e '(pass(word)?|secret|token|api[_-]?key|access[_-]?key)[[:space:]]*[=:][[:space:]]*[^[:space:]]' -e 'sk-[A-Za-z0-9_-]{20,}' -e 'AKIA[0-9A-Z]{16}' -e 'gh[pousr]_[A-Za-z0-9]{30,}' \
    -e 'github_pat_' -e 'AIza[0-9A-Za-z_-]{35}' -e '-----BEGIN [A-Z ]*PRIVATE KEY' -e 'xox[abp]-' \
    -e '^[A-Z0-9_]*(KEY|TOKEN|SECRET|PASSWORD)[A-Z0-9_]*=.+' \
    -e 'sk_(live|test)_' -e 'Bearer [A-Za-z0-9._-]{20,}' -e 'eyJ[A-Za-z0-9_-]{10,}\.' -e 'ssh-(rsa|ed25519) ' \
    -e '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}' "$tmp/prompt"
}

fallback_ok() { [ -n "${FALLBACK_URL:-}" ] && [ "${FALLBACK_KIND:-none}" != none ]; }

if [ -z "$private" ] && looks_private; then
  if [ -n "$force" ]; then echo "offload: warning: text looks private, sending anyway (--force-public)" >&2
  else private=1; fi
fi

call_gemini() {
  [ -n "${GEMINI_API_KEY:-}" ] || { echo "offload: Gemini key not configured" >&2; return 3; }
  [ "${AIKIT_FAKE_FAIL:-}" = gemini ] && { echo "offload: Gemini API error: simulated" >&2; return 4; }
  jq -Rs '{contents:[{parts:[{text:.}]}]}' < "$tmp/prompt" > "$tmp/gpayload" || return 4
  if [ -n "${AIKIT_DRY_RUN:-}" ]; then echo provider=gemini; cat "$tmp/gpayload"; return 0; fi
  local model="${GEMINI_MODEL:-gemini-flash-latest}" m resp err="" hung="" rc=3
  # Busy free-tier models: retry once, then fall back to a lighter model.
  for m in "$model" "$model" gemini-flash-lite-latest; do
    [ "$m" = "$hung" ] && continue
    if ! resp=$(curl -sS --max-time "${OFFLOAD_TIMEOUT:-300}" \
        "${AIKIT_GEMINI_URL:-https://generativelanguage.googleapis.com/v1beta}/models/$m:generateContent" \
        -H @<(printf 'x-goog-api-key: %s\n' "$GEMINI_API_KEY") -H 'Content-Type: application/json' \
        --data-binary @- < "$tmp/gpayload"); then
      err="no reply from $m (timeout or network)"; hung="$m"; rc=3; continue
    fi
    err=$(printf '%s' "$resp" | jq -r '.error.message // empty' 2>/dev/null) || { err="unreadable reply from $m"; rc=4; break; }
    rc=4
    [ -z "$err" ] && break
    printf '%s' "$err" | grep -qiE 'demand|overload|unavailable|try again' || break
    sleep 3
  done
  [ -z "$err" ] || { echo "offload: Gemini: $err" >&2; return "$rc"; }
  local text
  text=$(printf '%s' "$resp" | jq -er '[.candidates[0].content.parts[]?.text] | join("")' 2>/dev/null) && [ -n "$text" ] \
    || { echo "offload: Gemini returned no usable reply" >&2; return 4; }
  printf '%s\n' "$text"
}

call_fallback() {
  fallback_ok || { echo "offload: fallback AI not configured" >&2; return 3; }
  jq -Rs --arg m "${FALLBACK_MODEL:-default}" '{model:$m, messages:[{role:"user",content:.}], stream:false}' \
    < "$tmp/prompt" > "$tmp/fpayload" || return 4
  if [ -n "${AIKIT_DRY_RUN:-}" ]; then echo provider=fallback; cat "$tmp/fpayload"; return 0; fi
  local resp code text
  # Key goes in via a header pipe, never on the command line (empty header file when no key).
  resp=$(curl -sS --max-time "${OFFLOAD_TIMEOUT:-300}" "${FALLBACK_URL%/}/v1/chat/completions" \
    -H @<([ -n "${FALLBACK_KEY:-}" ] && printf 'Authorization: Bearer %s\n' "$FALLBACK_KEY") \
    -H 'Content-Type: application/json' -w '\n%{http_code}' --data-binary @- < "$tmp/fpayload") \
    || { echo "offload: could not reach fallback AI at $(printf '%s' "$FALLBACK_URL" | sed -E 's#//[^/@]*@#//#')" >&2; return 3; }
  code=${resp##*$'\n'}; resp=${resp%$'\n'*}
  case "$code" in 2??) ;; *) echo "offload: fallback AI error (HTTP $code): $(printf '%s' "$resp" | jq -r '.error.message // empty' 2>/dev/null | head -c 200)" >&2; return 4;; esac
  text=$(printf '%s' "$resp" | jq -er '.choices[0].message.content' 2>/dev/null) && [ -n "$text" ] \
    || { echo "offload: fallback AI returned no usable reply" >&2; return 4; }
  printf '%s\n' "$text"
}

if [ -n "$private" ]; then
  [ "$provider" != gemini ] && fallback_ok && [ "${FALLBACK_PRIVATE_OK:-n}" = y ] && { call_fallback; exit $?; }
  die 5 "refused, looks private and no private-safe AI is configured"
fi

case "$provider" in
  gemini) call_gemini; exit $?;;
  fallback) call_fallback; exit $?;;
esac
# auto: Gemini first, then the fallback if Gemini is missing or fails.
call_gemini; rc=$?
[ "$rc" = 0 ] && exit 0
if [ "$rc" = 3 ] || [ "$rc" = 4 ]; then
  fallback_ok && { call_fallback; exit $?; }
fi
exit "$rc"
