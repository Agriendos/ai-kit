#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
. "$here/../lib/render.sh"

_clear() { unset AIKIT_NAME AIKIT_ROLE AIKIT_TECH AIKIT_AIROLE AIKIT_STYLE GEMINI_API_KEY FALLBACK_KIND FALLBACK_PRIVATE_OK; }

test_no_gemini_when_unset() {
  _clear; FALLBACK_KIND=local; FALLBACK_PRIVATE_OK=y
  render_rules | grep -qi gemini && _fail "gemini mentioned"
  assert_contains "$(render_rules)" "fallback AI"
}

test_gemini_rules_when_set() {
  _clear; GEMINI_API_KEY=k
  assert_contains "$(render_rules)" "offload to Gemini"
  assert_contains "$(render_rules)" "do it yourself"
}

test_gemini_only_command_lacks_fallback() {
  _clear; GEMINI_API_KEY=k
  render_rules | grep -qi fallback && _fail "fallback mentioned"
  assert_contains "$(render_rules)" "<gemini>"
}

test_private_rule_without_safe_fallback() {
  _clear; GEMINI_API_KEY=k; FALLBACK_KIND=api; FALLBACK_PRIVATE_OK=n
  assert_contains "$(render_rules)" "do it yourself"
}

test_about_me_skips_blanks() {
  _clear; AIKIT_NAME=Sam
  local out; out=$(render_rules)
  assert_contains "$out" Sam
  assert_not_contains "$out" "Role"
  assert_not_contains "$out" "Helpers and routing"
  assert_contains "$out" "Working style"
}

test_no_owner_data() {
  local root="$here/.."
  ! grep -rE '192\.168|([0-9]{1,3}\.){3}[0-9]{1,3}' \
    "$root/templates" "$root/agents" "$root/skills" "$root/lib/render.sh" >/dev/null \
    || _fail "owner data found"
}

run_tests
