#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
KIT=$(cd "$here/.." && pwd)
AIKIT_ROOT=$KIT
. "$KIT/lib/common.sh"; . "$KIT/lib/render.sh"; . "$KIT/lib/install.sh"
. "$KIT/lib/doctor.sh"; . "$KIT/lib/maint.sh"
ROOT_HOME=$HOME
fresh() {
  HOME=$(mktemp -d "$ROOT_HOME/t.XXXXXX"); AIKIT_HOME=$HOME/.local/share/ai-kit
  AIKIT_CONFIG=$HOME/.config/ai-kit/config; AIKIT_MANIFEST=$HOME/.config/ai-kit/manifest
  unset FALLBACK_KIND AIKIT_TOOLS GEMINI_API_KEY AIKIT_REPO
  PATH=$ORIG_PATH
}
ORIG_PATH=$PATH

test_uninstall_restores_user_text() {
  fresh
  mkdir -p "$HOME/.claude"; printf 'my own rules\n\nline two\n' > "$HOME/.claude/CLAUDE.md"
  cp "$HOME/.claude/CLAUDE.md" "$HOME/orig"
  AIKIT_TOOLS="claude codex" install_all 2>/dev/null
  assert_contains "$(cat "$HOME/.claude/CLAUDE.md")" "$AIKIT_BEGIN" installed
  printf 'y\nn\n' | cmd_uninstall >"$HOME/out" 2>&1
  assert_file_eq "$HOME/orig" "$HOME/.claude/CLAUDE.md" restored
  [ -e "$HOME/.claude/CLAUDE.md.ai-kit-backup" ] || _fail "backup gone"
  [ ! -e "$HOME/.claude/skills/offload" ] || _fail "skill left"
  [ ! -e "$AIKIT_HOME" ] || _fail "runtime left"
  [ ! -L "$HOME/.local/bin/ai-kit" ] || _fail "link left"
  [ ! -e "$AIKIT_MANIFEST" ] || _fail "manifest left"
  assert_contains "$(cat "$HOME/out")" "CLAUDE.md.ai-kit-backup" "backup path printed"
}

test_uninstall_keeps_config_on_n() {
  fresh
  AIKIT_NAME=Ann; AIKIT_TOOLS=claude; config_save AIKIT_NAME AIKIT_TOOLS; install_all 2>/dev/null
  printf 'y\nn\n' | cmd_uninstall >/dev/null 2>&1
  [ -f "$AIKIT_CONFIG" ] || _fail "config deleted on n"
  install_all 2>/dev/null
  printf 'y\ny\n' | cmd_uninstall >/dev/null 2>&1
  [ ! -e "$AIKIT_CONFIG" ] || _fail "config kept on y"
}

test_uninstall_declined_and_safety() {
  fresh
  AIKIT_TOOLS=claude install_all 2>/dev/null
  printf 'n\n' | cmd_uninstall >/dev/null 2>&1
  [ -d "$AIKIT_HOME" ] || _fail "removed despite n"
  mkdir -p "$HOME/keep/x"; ln -s "$HOME/keep" "$HOME/lnk"
  printf 'dir:/\ndir:%s\ndir:%s\nfile:%s\ndir:%s/gone\n' "$HOME" "$HOME/lnk" "$HOME/keep" "$HOME" >> "$AIKIT_MANIFEST"
  printf 'y\nn\n' | cmd_uninstall >/dev/null 2>&1
  [ -d "$HOME/keep/x" ] || _fail "symlink target deleted"
  [ ! -L "$HOME/lnk" ] || _fail "symlink kept"
  [ -d "$HOME/keep" ] || _fail "directory removed via file:"
  [ -d "$HOME" ] || _fail "HOME removed"
}

test_doctor_offline_flags_missing_block() {
  fresh
  AIKIT_TOOLS=claude; GEMINI_API_KEY=k; config_save AIKIT_TOOLS GEMINI_API_KEY; install_all 2>/dev/null
  PATH=$HOME/.local/bin:$PATH
  local out rc
  out=$(cmd_doctor --offline); rc=$?
  assert_eq 0 "$rc" "healthy rc"; assert_contains "$out" "ok  claude rules in place" ok
  assert_not_contains "$out" "answers" "offline skips network"
  block_remove "$HOME/.claude/CLAUDE.md"
  out=$(cmd_doctor --offline); rc=$?
  assert_eq 1 "$rc" "rc"; assert_contains "$out" "FAIL claude rules in place — " fail
  chmod 644 "$AIKIT_CONFIG"
  assert_contains "$(cmd_doctor --offline)" "FAIL config is private" mode
}

test_update_prefers_upstream() {
  fresh
  local up=$HOME/up o=$HOME/o c=$HOME/c g="git -c user.email=t@t -c user.name=t"
  git init -q -b main "$up"; $g -C "$up" commit -q --allow-empty -m one
  git clone -q "$up" "$o"; git clone -q "$o" "$c"
  git -C "$c" remote add upstream "$up"
  $g -C "$up" commit -q --allow-empty -m two
  AIKIT_REPO=$c; AIKIT_TOOLS=; config_save AIKIT_REPO AIKIT_TOOLS
  AIKIT_ROOT=$c; (install_all() { echo STUB >&2; }; cmd_update) >"$HOME/uo" 2>&1; AIKIT_ROOT=$KIT
  assert_contains "$(cat "$HOME/uo")" STUB "install_all called"
  assert_eq two "$(git -C "$c" log -1 --format=%s)" "pulled upstream"
  echo x > "$c/dirty"; git -C "$c" add dirty # tracked change blocks update
  assert_contains "$( (cmd_update) 2>&1)" "uncommitted changes" refuse
}

test_uninstall_path_guards() {
  fresh
  mkdir -p "$HOME/clone/.git" "$HOME/sub" "$HOME/.config/ai-kit"
  printf 'dir:%s\ndir:%s/\ndir:%s/.\ndir:%s//\ndir:relative\ndir:%s/sub/../clone\n' "$HOME/clone" "$HOME" "$HOME" "$HOME" "$HOME" > "$AIKIT_MANIFEST"
  local out; out=$(printf 'y\nn\n' | cmd_uninstall 2>&1)
  [ -d "$HOME/clone/.git" ] || _fail "clone deleted"
  [ -d "$HOME/sub" ] || _fail "HOME contents deleted"
  assert_contains "$out" "kept $HOME/clone (it is a git clone)" msg
}

test_uninstall_continues_after_bad_marker() {
  fresh
  mkdir -p "$HOME/.config/ai-kit"; printf '<!-- ai-kit:start -->\nx\n' > "$HOME/bad.md"
  printf 'block:%s\nfile:%s/f\n' "$HOME/bad.md" "$HOME" > "$AIKIT_MANIFEST"; touch "$HOME/f"
  printf 'y\nn\n' | cmd_uninstall >/dev/null 2>&1
  [ ! -e "$HOME/f" ] || _fail "aborted at bad marker"
}

test_doctor_flags_missing_manifest_file() {
  fresh
  AIKIT_TOOLS=; config_save AIKIT_TOOLS; install_all 2>/dev/null
  PATH=$HOME/.local/bin:$PATH
  assert_eq 0 "$(cmd_doctor --offline >/dev/null; echo $?)" healthy
  echo "file:$HOME/nope" >> "$AIKIT_MANIFEST"
  assert_contains "$(cmd_doctor --offline)" "FAIL installed file $HOME/nope" missing
}

test_doctor_exit5_hint() {
  fresh
  local d=$HOME/fake; mkdir -p "$d/skills/offload/scripts"
  printf '#!/bin/bash\nexit 5\n' > "$d/skills/offload/scripts/offload.sh"
  GEMINI_API_KEY=k
  assert_contains "$(AIKIT_ROOT=$d cmd_doctor 2>&1)" "refused: content looked private" hint
}

test_update_refuses_enclosing_repo() {
  fresh
  git init -q "$HOME/outer"; mkdir "$HOME/outer/inner"
  AIKIT_REPO=$HOME/outer/inner; config_save AIKIT_REPO
  assert_contains "$( (cmd_update) 2>&1)" "not its own git clone" refuse
}

test_leaks() {
  fresh
  local d=$HOME/leak; mkdir -p "$d/tests"
  printf 'hello\nnoreply@example.org\n' > "$d/a.md"; printf 'me@example.org 10.1.2.3\n' > "$d/tests/x"
  "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 || _fail "clean dir flagged"
  printf 'mail me@example.org\n' > "$d/b.md"
  assert_eq 1 "$("$KIT/scripts/check-leaks.sh" "$d" >"$HOME/o" 2>&1; echo $?)" "email exit"
  assert_contains "$(cat "$HOME/o")" "b.md" "hit listed"
  printf 'host 192.168.1.5\n' > "$d/b.md"
  "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 && _fail "private IP passed"
  printf 'host 172.20.0.1\n' > "$d/b.md"
  "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 && _fail "172.20 passed"
  printf 'host 172.40.0.1\n' > "$d/b.md"
  "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 || _fail "172.40 flagged"
  printf 'secretword\n' > "$HOME/deny"; printf 'a secretword here\n' > "$d/b.md"
  AIKIT_DENYLIST=$HOME/deny "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 && _fail "denylist ignored"
  printf '\nsecretword\n  \n' > "$HOME/deny"; printf 'clean\n' > "$d/b.md"
  AIKIT_DENYLIST=$HOME/deny "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 || _fail "blank denylist line matched all"
  printf 'a.b(c)*\n' > "$HOME/deny"; printf 'xa.b(c)*x\n' > "$d/b.md"
  AIKIT_DENYLIST=$HOME/deny "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 && _fail "metachar entry not literal-matched"
  printf 'aXb(c)\n' > "$d/b.md"
  AIKIT_DENYLIST=$HOME/deny "$KIT/scripts/check-leaks.sh" "$d" >/dev/null 2>&1 || _fail "metachar treated as regex"
  printf 'noreply@x.org and me@real.org\n' > "$d/b.md"
  assert_eq 1 "$("$KIT/scripts/check-leaks.sh" "$d" >"$HOME/o" 2>&1; echo $?)" "mixed exit"
  assert_contains "$(cat "$HOME/o")" "b.md:1:" "mixed line reported"
}

test_update_via_installed_link_uses_clone() {
  fresh
  local bare=$HOME/bare.git w=$HOME/w c=$HOME/clone g="git -c user.email=t@t -c user.name=t" i
  git init -q --bare -b main "$bare"; mkdir "$w"
  for i in ai-kit lib skills agents templates; do cp -R "$KIT/$i" "$w/"; done
  echo v1 > "$w/templates/marker"
  git -C "$w" init -q -b main; git -C "$w" add -A; $g -C "$w" commit -q -m one
  git -C "$w" push -q "$bare" main; git clone -q "$bare" "$c"
  { printf '\n%.0s' $(seq 1 13); echo y; } | "$c/ai-kit" setup >/dev/null 2>&1
  assert_eq v1 "$(cat "$AIKIT_HOME/templates/marker")" "installed v1"
  echo v2 > "$w/templates/marker"; $g -C "$w" commit -q -am two; git -C "$w" push -q "$bare" main
  echo junk > "$c/untracked-file" # untracked files must not block update
  "$HOME/.local/bin/ai-kit" update >"$HOME/uo" 2>&1 || _fail "update failed: $(cat "$HOME/uo")"
  assert_eq v2 "$(cat "$AIKIT_HOME/templates/marker")" "runtime copy updated"
  assert_eq v2 "$(cat "$c/templates/marker")" "clone pulled"
}

test_update_without_known_clone_refuses() {
  fresh
  AIKIT_TOOLS=; install_all 2>/dev/null
  assert_contains "$(AIKIT_ROOT=$AIKIT_HOME cmd_update 2>&1)" "does not know where its git clone is" refuse
}

test_uninstall_link_kind_keeps_regular_file() {
  fresh
  mkdir -p "$HOME/.config/ai-kit"; echo mine > "$HOME/userfile"
  printf 'link:%s/userfile\n' "$HOME" > "$AIKIT_MANIFEST"
  printf 'y\nn\n' | cmd_uninstall >/dev/null 2>&1
  [ -f "$HOME/userfile" ] || _fail "regular file removed via link:"
}

run_tests
