#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
. "$here/../lib/common.sh"
KIT=$here/..
export AIKIT_SKIP_INSTALL=1
CFG=$HOME/.config/ai-kit/config
# name role tech(some) airole style(short) tools(1,3) gemini key local url model key private write
FULL='Ann
Tester
2
a helper
1
1,3
y
SECRETKEY
2

m1


y'
seed() { printf '%s\n' "$FULL" | "$KIT/ai-kit" setup >/dev/null 2>&1; }

test_full_run_writes_config() {
  local out; out=$(printf '%s\n' "$FULL" | "$KIT/ai-kit" setup 2>&1)
  . "$CFG"
  assert_eq Ann "$AIKIT_NAME" name
  assert_eq some "$AIKIT_TECH" tech
  assert_eq short "$AIKIT_STYLE" style
  assert_eq "claude gemini-cli" "$AIKIT_TOOLS" tools
  assert_eq SECRETKEY "$GEMINI_API_KEY" key
  assert_eq local "$FALLBACK_KIND" kind
  assert_eq http://localhost:11434 "$FALLBACK_URL" url
  assert_eq y "$FALLBACK_PRIVATE_OK" private
  assert_not_contains "$out" SECRETKEY "key not printed"
  assert_contains "$out" "Gemini key: (set)" summary
  assert_contains "$out" "summarise this log with Gemini" tour
  assert_eq 600 "$(stat -c %a "$CFG" 2>/dev/null || stat -f %Lp "$CFG")" mode
}

test_rerun_enter_keeps_all() {
  seed; cp "$CFG" "$HOME/before"
  local out; out=$({ printf '\n%.0s' $(seq 1 13); echo y; } | "$KIT/ai-kit" setup 2>&1); assert_eq 0 $? rc
  assert_contains "$out" "Saved to" saved
  assert_file_eq "$HOME/before" "$CFG" unchanged
}

test_answer_n_writes_nothing() {
  rm -f "$CFG"
  rm -f "$CFG"; local out; out=$(printf '%s\n' "$FULL" | sed '$d' | { cat; echo n; } | "$KIT/ai-kit" setup 2>&1)
  assert_contains "$out" "Nothing written." msg
  [ ! -e "$CFG" ] || _fail "config written after n"
}

test_interrupt_leaves_old_config() {
  seed; cp "$CFG" "$HOME/before"
  printf 'Zed\nx\n' | "$KIT/ai-kit" setup >/dev/null 2>&1 && _fail "should fail on EOF"
  assert_file_eq "$HOME/before" "$CFG" unchanged
  assert_eq config "$(ls "$HOME/.config/ai-kit")" "no temp files"
}

test_menu_typo_keeps_value() {
  local X=short
  ask_choice X "Q" "short detailed" <<< $'zzz\n9\n' 2>/dev/null; assert_eq short "$X" "typo kept"
  ask_choice X "Q" "short detailed" <<< $'zzz\n2\n' 2>/dev/null; assert_eq detailed "$X" "retry ok"
  local T=a; ask_multi T "Q" "a b" <<< $'1,9\n2\n' 2>/dev/null; assert_eq b "$T" multi
  ask_choice X "Q" "a b" < /dev/null 2>/dev/null && _fail "EOF should fail"
}

test_unknown_command_exits_2() {
  "$KIT/ai-kit" bogus >/dev/null 2>&1; assert_eq 2 $? unknown
  "$KIT/ai-kit" doctor >/dev/null 2>&1; assert_eq 1 $? "not built yet"
  assert_contains "$("$KIT/ai-kit" help)" "ai-kit setup" help
}

test_no_tool_selected_message() {
  rm -f "$CFG"; local out; out=$(printf '%s\n' "$FULL" | sed '6s/.*//' | "$KIT/ai-kit" setup 2>&1)
  assert_contains "$out" "No AI tool selected; run ai-kit setup again" msg
  assert_not_contains "$out" "Open your AI tool" tour
}

run_tests
