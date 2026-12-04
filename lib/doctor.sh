# ai-kit doctor. Sourced by the ai-kit dispatcher after install.sh.

_DOC_FAILS=0
_ok() { echo "ok  $1"; }
_bad() { echo "FAIL $1 — $2"; _DOC_FAILS=$((_DOC_FAILS + 1)); }

_doc_offload() { # NAME PROVIDER
  local rc=0
  OFFLOAD_TIMEOUT=20 bash "$AIKIT_ROOT/skills/offload/scripts/offload.sh" "$2" "Reply with OK" </dev/null >/dev/null 2>&1 || rc=$?
  case $rc in
    0) _ok "$1 answers";;
    5) _bad "$1 answers" "refused: content looked private — use --private / fallback";;
    3) _bad "$1 answers" "not reachable or not configured; check the address/key, or run: ai-kit setup";;
    *) _bad "$1 answers" "the provider returned an error (exit $rc); check the key and model, or run: ai-kit setup";;
  esac
}

cmd_doctor() {
  local d t f mode kind p line
  _DOC_FAILS=0
  if [ -f "$AIKIT_CONFIG" ] && ! (. "$AIKIT_CONFIG") >/dev/null 2>&1; then
    _bad "config readable" "fix or delete $AIKIT_CONFIG, then run: ai-kit setup"
  else
    config_load
  fi
  for d in bash curl jq git; do
    if command -v "$d" >/dev/null; then _ok "$d installed"; else _bad "$d installed" "install $d with your package manager"; fi
  done
  if [ -f "$AIKIT_CONFIG" ]; then
    mode=$(stat -c %a "$AIKIT_CONFIG" 2>/dev/null || stat -f %Lp "$AIKIT_CONFIG")
    if [ "$mode" = 600 ]; then _ok "config is private (600)"; else _bad "config is private (600)" "run: chmod 600 $AIKIT_CONFIG"; fi
  else
    _bad "config exists" "run: ai-kit setup"
  fi
  for t in ${AIKIT_TOOLS:-}; do
    f=$(_rules_file "$t"); [ -n "$f" ] || continue
    if grep -qxF "$AIKIT_BEGIN" "$f" 2>/dev/null; then _ok "$t rules in place"
    else _bad "$t rules in place" "run: ai-kit setup"; fi
  done
  if [ -f "$AIKIT_HOME/ai-kit" ]; then _ok "ai-kit installed"; else _bad "ai-kit installed" "run: ai-kit setup"; fi
  while IFS= read -r line; do
    kind=${line%%:*}; p=${line#*:}
    case "$kind" in
      file) [ -f "$p" ] || _bad "installed file $p" "run: ai-kit update";;
      dir) [ -d "$p" ] || _bad "installed folder $p" "run: ai-kit update";;
      link) [ -L "$p" ] || _bad "link $p" "run: ai-kit update";;
    esac
  done < <(manifest_list)
  case " ${AIKIT_TOOLS:-} " in *" other "*)
    [ -f "$(dirname "$AIKIT_MANIFEST")/out/RULES.md" ] || _bad "other-tool rules file" "run: ai-kit update";;
  esac
  if command -v ai-kit >/dev/null; then _ok "ai-kit on PATH"
  else _bad "ai-kit on PATH" "add to your shell profile: export PATH=\"\$HOME/.local/bin:\$PATH\""; fi
  if [ "${1:-}" != --offline ]; then
    [ -n "${GEMINI_API_KEY:-}" ] && _doc_offload Gemini gemini
    case "${FALLBACK_KIND:-none}" in local|api) _doc_offload "Fallback AI" fallback;; esac
  fi
  [ "$_DOC_FAILS" = 0 ]
}
