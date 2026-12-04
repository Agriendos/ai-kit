#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
AIKIT_ROOT=$(cd "$here/.." && pwd)
. "$here/../lib/common.sh"
. "$here/../lib/render.sh"
. "$here/../lib/install.sh"
ROOT_HOME=$HOME
# fresh: a clean HOME (under the temp HOME) per test
fresh() {
  HOME=$(mktemp -d "$ROOT_HOME/t.XXXXXX"); AIKIT_HOME=$HOME/.local/share/ai-kit
  AIKIT_MANIFEST=$HOME/.config/ai-kit/manifest; M=$AIKIT_MANIFEST
  unset FALLBACK_KIND AIKIT_TOOLS
}

test_claude_install() {
  fresh
  AIKIT_TOOLS=claude FALLBACK_KIND=local install_all 2>/dev/null
  assert_contains "$(cat "$HOME/.claude/CLAUDE.md")" "$AIKIT_BEGIN" block
  [ -f "$HOME/.claude/skills/offload/SKILL.md" ] || _fail "skill missing"
  [ -f "$HOME/.claude/agents/bulk-worker.md" ] || _fail "agent missing"
  [ -x "$AIKIT_HOME/skills/offload/scripts/offload.sh" ] || _fail "runtime offload.sh not executable"
  [ -L "$HOME/.local/bin/ai-kit" ] || _fail "no symlink"
  assert_contains "$(cat "$M")" "file:$HOME/.claude/agents/researcher.md" manifest
  assert_contains "$(cat "$M")" "dir:$AIKIT_HOME" manifest-home
}

test_unpicked_tool_untouched() {
  fresh
  AIKIT_TOOLS=claude install_all 2>/dev/null
  [ ! -e "$HOME/.codex" ] || _fail "codex touched"
}

test_no_bulk_worker_without_fallback() {
  fresh
  AIKIT_TOOLS="claude opencode" FALLBACK_KIND=none install_all 2>/dev/null
  [ ! -e "$HOME/.claude/agents/bulk-worker.md" ] || _fail "claude bulk-worker"
  [ ! -e "$HOME/.config/opencode/agents/bulk-worker.md" ] || _fail "opencode bulk-worker"
  [ -f "$HOME/.config/opencode/agents/reviewer.md" ] || _fail "opencode reviewer missing"
  local f; f=$(cat "$HOME/.config/opencode/agents/reviewer.md")
  assert_contains "$f" "mode: subagent"
  assert_not_contains "$f" "tools:"
}

test_other_writes_out_dir() {
  fresh
  AIKIT_TOOLS=other install_all 2>/dev/null
  [ -s "$HOME/.config/ai-kit/out/RULES.md" ] || _fail "RULES.md"
  [ -f "$HOME/.config/ai-kit/out/skills/offload/SKILL.md" ] || _fail "out skills"
}

test_reinstall_idempotent() {
  fresh
  AIKIT_TOOLS="claude codex" install_all 2>/dev/null
  AIKIT_TOOLS="claude codex" install_all 2>/dev/null
  assert_eq 1 "$(grep -cxF "$AIKIT_BEGIN" "$HOME/.codex/AGENTS.md")" blocks
  assert_eq "" "$(sort "$M" | uniq -d)" dupes
}

test_never_clobbers_foreign_files() {
  fresh
  mkdir -p "$HOME/.claude/agents" "$HOME/.claude/skills/offload"
  echo mine > "$HOME/.claude/agents/reviewer.md"; echo mine > "$HOME/.claude/skills/offload/SKILL.md"
  AIKIT_TOOLS=claude install_all 2>"$HOME/err"
  assert_eq mine "$(cat "$HOME/.claude/agents/reviewer.md")" agent
  assert_eq mine "$(cat "$HOME/.claude/skills/offload/SKILL.md")" skill
  assert_contains "$(cat "$HOME/err")" "skipped"
}

test_foreign_aikit_home_refused() {
  fresh
  mkdir -p "$AIKIT_HOME"; echo keep > "$AIKIT_HOME/mine"
  (AIKIT_TOOLS=claude install_all) 2>/dev/null && _fail "should die"
  assert_eq keep "$(cat "$AIKIT_HOME/mine")" untouched
}

test_foreign_link_skipped() {
  fresh
  mkdir -p "$HOME/.local/bin"; echo mine > "$HOME/.local/bin/ai-kit"
  AIKIT_TOOLS=claude install_all 2>/dev/null
  assert_eq mine "$(cat "$HOME/.local/bin/ai-kit")" link
}

test_reinstall_over_own_runtime() {
  fresh
  AIKIT_TOOLS=claude install_all 2>/dev/null
  AIKIT_TOOLS=claude install_all 2>/dev/null || _fail "reinstall failed"
  [ -f "$AIKIT_HOME/lib/install.sh" ] || _fail "runtime missing"
  [ -L "$HOME/.local/bin/ai-kit" ] || _fail "link missing"
}

test_dangling_symlink_skipped() {
  fresh
  mkdir -p "$HOME/.claude/skills"; ln -s "$HOME/nowhere" "$HOME/.claude/skills/offload"
  AIKIT_TOOLS=claude install_all 2>/dev/null
  [ ! -e "$HOME/nowhere" ] || _fail "wrote through symlink"
  [ -L "$HOME/.claude/skills/offload" ] || _fail "symlink replaced"
}

run_tests
