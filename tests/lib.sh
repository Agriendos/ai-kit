# Safety: never touch a real HOME; drop inherited ai-kit settings.
case $HOME in /tmp/*|/var/folders/*|"${TMPDIR:-/tmp}"/*) ;; *) echo "run via tests/run.sh (HOME must be a temp dir)" >&2; exit 1;; esac
unset AIKIT_CONFIG AIKIT_HOME AIKIT_MANIFEST AIKIT_REPO GEMINI_API_KEY GEMINI_MODEL FALLBACK_KIND FALLBACK_URL \
  FALLBACK_MODEL FALLBACK_KEY FALLBACK_PRIVATE_OK AIKIT_NAME AIKIT_ROLE AIKIT_TECH AIKIT_AIROLE AIKIT_STYLE AIKIT_TOOLS
# Minimal test helpers. Source from a test file; each file runs in a fresh HOME.
FAILS=0
_fail() { echo "  FAIL: $1"; FAILS=$((FAILS + 1)); }
assert_eq() { [ "$1" = "$2" ] || _fail "${3:-assert_eq}: expected [$1] got [$2]"; }
assert_contains() { case "$1" in *"$2"*) ;; *) _fail "${3:-assert_contains}: [$2] not in [$1]";; esac; }
assert_not_contains() { case "$1" in *"$2"*) _fail "${3:-assert_not_contains}: [$2] found in [$1]";; esac; }
assert_file_eq() { cmp -s "$1" "$2" || _fail "${3:-assert_file_eq}: $1 differs from $2"; }
# Run every test_* function in the sourcing file; exit non-zero on failure.
run_tests() {
  local t before
  for t in $(declare -F | awk '$3 ~ /^test_/ {print $3}'); do
    before=$FAILS; "$t"
    [ "$FAILS" = "$before" ] && echo "PASS $t" || echo "FAIL $t"
  done
  [ "$FAILS" = 0 ]
}
