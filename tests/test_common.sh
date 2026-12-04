#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
. "$here/../lib/common.sh"
AIKIT_CONFIG=$HOME/.config/ai-kit/config

test_config_roundtrip_special_chars() {
  local v='a $b "c" '"'d'"' #e  f'
  MYVAR=$v; config_save MYVAR
  MYVAR=; config_load
  assert_eq "$v" "$MYVAR" roundtrip
  local mode; mode=$(stat -c %a "$AIKIT_CONFIG" 2>/dev/null || stat -f %Lp "$AIKIT_CONFIG")
  assert_eq 600 "$mode" mode
  MYVAR='$(touch $HOME/pwned)'; config_save MYVAR; MYVAR=; config_load
  [ ! -e "$HOME/pwned" ] || _fail "command injection via config"
  assert_eq '$(touch $HOME/pwned)' "$MYVAR" literal
}

test_ask_keeps_default_on_enter() {
  X=; ask X "Q" dflt <<< "" 2>/dev/null
  assert_eq dflt "$X" default
  X=cur; ask X "Q" dflt <<< "" 2>/dev/null
  assert_eq cur "$X" current
  ask X "Q" dflt <<< new 2>/dev/null
  assert_eq new "$X" typed
}

test_ask_multi_maps_numbers() {
  X=; ask_multi X "Q" "claude codex gemini-cli" <<< "1,3" 2>/dev/null
  assert_eq "claude gemini-cli" "$X" multi
  Y=; ask_choice Y "Q" "a b c" <<< 2 2>/dev/null
  assert_eq b "$Y" choice
}

test_block_upsert_preserves_user_text() {
  local f=$HOME/d/notes.md orig=$HOME/orig t=$HOME/t
  mkdir -p "$HOME/d"; printf 'my notes\n' > "$f"; cp "$f" "$orig"
  printf 'rule one\n' > "$t"
  block_upsert "$f" "$t"
  assert_contains "$(cat "$f")" "rule one" added
  assert_file_eq "$orig" "$f.ai-kit-backup" backup
  printf 'rule two\n' > "$t"; block_upsert "$f" "$t"
  assert_eq 1 "$(grep -c 'rule' "$f")" "replaced not duplicated"
  assert_contains "$(cat "$f")" "rule two" replaced
  assert_file_eq "$orig" "$f.ai-kit-backup" backup-once
  block_remove "$f"
  assert_file_eq "$orig" "$f" "byte-identical after remove"
  assert_contains "$(manifest_list)" "block:$f" manifest
  manifest_add "block:$f"; assert_eq 1 "$(manifest_list | grep -c .)" dedupe
}

test_unterminated_marker_refused() {
  local f=$HOME/u.md t=$HOME/t
  printf 'keep\n<!-- ai-kit:start -->\nstuff\nmore user text\n' > "$f"; cp "$f" "$HOME/u.orig"
  printf 'x\n' > "$t"
  ( block_upsert "$f" "$t" ) 2>/dev/null && _fail "upsert should fail"
  ( block_remove "$f" ) 2>/dev/null && _fail "remove should fail"
  assert_file_eq "$HOME/u.orig" "$f" untouched
}

test_mode_preserved_after_remove() {
  local f=$HOME/m.md t=$HOME/t
  printf 'a\n' > "$f"; chmod 640 "$f"; printf 'x\n' > "$t"
  block_upsert "$f" "$t"; block_remove "$f"
  assert_eq 640 "$(stat -c %a "$f" 2>/dev/null || stat -f %Lp "$f")" mode
}

test_remove_restores_missing_final_newline() {
  local f=$HOME/n.md t=$HOME/t
  printf 'no newline at end' > "$f"; cp "$f" "$HOME/n.orig"; printf 'x\n' > "$t"
  block_upsert "$f" "$t"; block_remove "$f"
  assert_file_eq "$HOME/n.orig" "$f" "byte-identical without trailing newline"
}

test_remove_deletes_file_ai_kit_created() {
  local f=$HOME/new/created.md t=$HOME/t
  printf 'x\n' > "$t"
  block_upsert "$f" "$t"; block_remove "$f"
  [ ! -e "$f" ] || _fail "file ai-kit created should be gone"
}

test_remove_keeps_symlinked_rules_file() {
  local real=$HOME/real.md f=$HOME/link.md t=$HOME/t
  printf 'x\n' > "$t"; : > "$real"; ln -s "$real" "$f"
  block_upsert "$f" "$t"; rm -f "$f.ai-kit-backup"; block_remove "$f"
  [ -L "$f" ] || _fail "symlink removed"
  [ ! -s "$real" ] || _fail "target not emptied"
}

test_ask_multi_star_does_not_glob() {
  touch "$HOME/claude"
  X=; (cd "$HOME" && ask_multi X "Q" "claude codex" <<< "*" 2>/dev/null; assert_eq "" "$X" "star must not expand to files")
}

run_tests
