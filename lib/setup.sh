# ai-kit setup wizard. Sourced by the ai-kit dispatcher after lib/common.sh and lib/render.sh.
# Every question is skippable with Enter; nothing is written until the user confirms.

_yn() { # VAR "Prompt" default(y|n): normalise the answer to y or n
  local var=$1 t
  ask "$var" "$2" "$3" || return 1
  t=${!var}
  case "$t" in y|Y|yes|YES|Yes) eval "$var=y";; *) eval "$var=n";; esac
}

_setup_abort() { echo >&2; echo "ai-kit: input ended before the end of setup; nothing was changed." >&2; return 1; }

_setup_questions() {
  local tech style yn=n kind_default
  case "${AIKIT_TECH:-}" in new) tech=beginner;; some) tech=comfortable;; dev) tech=developer;; *) tech=;; esac
  case "${AIKIT_STYLE:-}" in short|detailed) style=$AIKIT_STYLE;; *) style=;; esac

  echo "ai-kit setup  (press Enter to skip a question or keep the current answer)" >&2
  echo >&2; echo "About you" >&2
  ask AIKIT_NAME "Your name" || return 1
  ask AIKIT_ROLE "Your job or role" || return 1
  ask_choice tech "How technical are you?" "beginner comfortable developer" || return 1
  case "$tech" in beginner) AIKIT_TECH=new;; comfortable) AIKIT_TECH=some;; developer) AIKIT_TECH=dev;; *) AIKIT_TECH=;; esac
  ask AIKIT_AIROLE "What should the AI be for you? (one line)" || return 1
  ask_choice style "Reply style?" "short detailed" || return 1
  case "$style" in short|detailed) AIKIT_STYLE=$style;; *) AIKIT_STYLE=;; esac

  echo >&2; echo "Your AIs" >&2
  ask_multi AIKIT_TOOLS "Which AI tools do you use? (pick any, e.g. 1,3)" "claude codex gemini-cli opencode hermes other" || return 1

  [ -n "${GEMINI_API_KEY:-}" ] && yn=y
  _yn yn "Use Google's free Gemini tier for bulk reading? (y/n)" "$yn" || return 1
  if [ "$yn" = y ]; then
    ask_secret GEMINI_API_KEY "Gemini API key (free from aistudio.google.com)" || return 1
  else
    GEMINI_API_KEY=
  fi

  FALLBACK_KIND=${FALLBACK_KIND:-none}
  ask_choice FALLBACK_KIND "Add a fallback AI for offloading? (none, a local one, or an API provider)" "none local api" || return 1
  case "$FALLBACK_KIND" in
    local|api)
      kind_default=n; [ "$FALLBACK_KIND" = local ] && kind_default=y
      [ "$FALLBACK_KIND" = local ] && : "${FALLBACK_URL:=http://localhost:11434}"
      ask FALLBACK_URL "Address (base URL)" || return 1
      ask FALLBACK_MODEL "Model name (Enter = its default)" || return 1
      ask_secret FALLBACK_KEY "API key (optional for a local AI)" || return 1
      _yn FALLBACK_PRIVATE_OK "Can it see your private data? (y/n)" "${FALLBACK_PRIVATE_OK:-$kind_default}" || return 1;;
    *) FALLBACK_KIND=none; FALLBACK_URL=; FALLBACK_MODEL=; FALLBACK_KEY=; FALLBACK_PRIVATE_OK=n;;
  esac
}

_nice() { # friendly names for stored words; blank -> (skipped)
  local w out=
  for w in $1; do
    case "$w" in
      new) w=beginner;; some) w=comfortable;; dev) w=developer;;
      claude) w="Claude Code";; codex) w="Codex CLI";; gemini-cli) w="Gemini CLI";; opencode) w=OpenCode;; hermes) w=Hermes;;
      api) w="API provider";;
    esac
    out="${out:+$out, }$w"
  done
  echo "${out:-(skipped)}"
}
_val() { echo "${1:-(skipped)}"; }

_setup_summary() {
  local s
  echo >&2; echo "Summary" >&2
  printf '  Name: %s\n  Role: %s\n  Technical level: %s\n  AI should be: %s\n  Reply style: %s\n  AI tools: %s\n' \
    "$(_val "${AIKIT_NAME:-}")" "$(_val "${AIKIT_ROLE:-}")" "$(_nice "${AIKIT_TECH:-}")" "$(_val "${AIKIT_AIROLE:-}")" \
    "$(_val "${AIKIT_STYLE:-}")" "$(_nice "${AIKIT_TOOLS:-}")" >&2
  s="(not set)"; [ -n "${GEMINI_API_KEY:-}" ] && s="(set)"
  echo "  Gemini key: $s" >&2
  echo "  Fallback AI: $(_nice "$FALLBACK_KIND")" >&2
  if [ "$FALLBACK_KIND" != none ]; then
    s="(not set)"; [ -n "${FALLBACK_KEY:-}" ] && s="(set)"
    printf '    Address: %s\n    Model: %s\n    Key: %s\n    Sees private data: %s\n' \
      "$(_val "${FALLBACK_URL:-}")" "$(_val "${FALLBACK_MODEL:-}")" "$s" "${FALLBACK_PRIVATE_OK:-n}" >&2
  fi
}

_setup_tour() {
  if [ -z "${AIKIT_TOOLS:-}" ]; then echo >&2; echo "Done. No AI tool selected; run ai-kit setup again to pick one." >&2; return 0; fi
  echo >&2; echo "Done. Open your AI tool and try saying:" >&2
  if [ -n "${GEMINI_API_KEY:-}" ]; then echo '  "summarise this log with Gemini"' >&2
  else echo '  "review this script before I run it"' >&2; fi
  echo '  "handoff"   (saves your place so you can carry on later)' >&2
  echo '  "use the researcher to compare X and Y"' >&2
}

cmd_setup() {
  local ok=y
  config_load
  _setup_questions || { _setup_abort; return 1; }
  _setup_summary
  _yn ok "Write it? (y/n)" y || { _setup_abort; return 1; }
  [ "$ok" = y ] || { echo "Nothing written." >&2; return 0; }
  [ "$AIKIT_ROOT" = "$AIKIT_HOME" ] || AIKIT_REPO=$AIKIT_ROOT # keep the clone path when run via the installed link
  config_save AIKIT_NAME AIKIT_ROLE AIKIT_TECH AIKIT_AIROLE AIKIT_STYLE AIKIT_TOOLS \
    GEMINI_API_KEY GEMINI_MODEL FALLBACK_KIND FALLBACK_URL FALLBACK_MODEL FALLBACK_KEY FALLBACK_PRIVATE_OK AIKIT_REPO
  echo "Saved to $AIKIT_CONFIG" >&2
  if [ "${AIKIT_SKIP_INSTALL:-}" != 1 ]; then
    if type -t install_all >/dev/null; then install_all || return 1; fi
    if type -t cmd_doctor >/dev/null; then cmd_doctor --offline || true; fi
  fi
  _setup_tour
}
