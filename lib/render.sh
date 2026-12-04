# Rules rendering. Sourced by the caller after config_load; sources nothing itself.
: "${AIKIT_ROOT:=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

# render_rules: print the rules block body (no markers) from the loaded config.
render_rules() {
  local off='~/.local/share/ai-kit/skills/offload/scripts/offload.sh' n=0
  local have_fb=n; case "${FALLBACK_KIND:-none}" in local|api) have_fb=y;; esac

  local a=
  [ -n "${AIKIT_NAME:-}" ] && a="$a- Name: $AIKIT_NAME
"
  [ -n "${AIKIT_ROLE:-}" ] && a="$a- Role: $AIKIT_ROLE
"
  case "${AIKIT_TECH:-}" in
    new) a="$a- Tech level: new to this; explain commands briefly and give copy-paste-ready steps.
";;
    some) a="$a- Tech level: comfortable with tech but not a programmer; explain commands briefly.
";;
    dev) a="$a- Tech level: a developer; skip basics.
";;
  esac
  [ -n "${AIKIT_AIROLE:-}" ] && a="$a- What the user wants from the AI: $AIKIT_AIROLE
"
  case "${AIKIT_STYLE:-}" in
    short) a="$a- Reply style: short and to the point.
";;
    detailed) a="$a- Reply style: detailed, with reasoning.
";;
  esac
  [ -n "$a" ] && printf '# About me\n%s\n' "$a"

  if [ -n "${GEMINI_API_KEY:-}" ] || [ "$have_fb" = y ]; then
    printf '# Helpers and routing\nSave your own usage by handing suitable work to helpers.\n\n'
    n=$((n + 1))
    if [ "$have_fb" = y ] && [ "${FALLBACK_PRIVATE_OK:-n}" = y ]; then
      printf '%s. Secrets or personal data: use the fallback AI only, with `--private`.%s\n' "$n" "${GEMINI_API_KEY:+ Never send them to Gemini.}"
    else
      printf '%s. Secrets or personal data: never offload; do it yourself.\n' "$n"
    fi
    if [ -n "${GEMINI_API_KEY:-}" ]; then
      n=$((n + 1)); printf '%s. Bulk reading, summarising or first-pass research of public text: offload to Gemini.\n' "$n"
      if [ "$have_fb" = y ]; then
        n=$((n + 1)); printf '%s. If Gemini is busy or out of quota: use the fallback AI.\n' "$n"
      fi
    elif [ "$have_fb" = y ]; then
      n=$((n + 1)); printf '%s. Bulk reading, summarising or repetitive jobs over many files: offload to the fallback AI.\n' "$n"
    fi
    n=$((n + 1)); printf '%s. Judgement, debugging, final configs and decisions stay with you.\n\n' "$n"
    local prov=fallback
    if [ -n "${GEMINI_API_KEY:-}" ]; then
      if [ "$have_fb" = y ]; then prov="gemini|fallback|auto"; else prov=gemini; fi
    fi
    printf 'Command (always give stdin: `< file`, a pipe, or `< /dev/null`):\n`%s [--private] <%s> "instruction" < context`\n\n' "$off" "$prov"
  fi

  cat "$AIKIT_ROOT/templates/style.md"
}
