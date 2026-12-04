# ai-kit install targets. Source after common.sh and render.sh; bash 3.2 compatible.
#
# Paths confirmed from official docs on 2026-12-04:
#   Claude Code: ~/.claude/CLAUDE.md, ~/.claude/skills/, ~/.claude/agents/ (known format).
#   Codex CLI:   ~/.codex/AGENTS.md (https://developers.openai.com/codex/guides/agents-md, which redirects to
#                learn.chatgpt.com/docs/agent-configuration/agents-md; verified 2026-12-04)
#                skills: ~/.agents/skills (https://developers.openai.com/codex/skills -> learn.chatgpt.com/docs/build-skills; verified 2026-12-04)
#   Gemini CLI:  ~/.gemini/GEMINI.md (github.com/google-gemini/gemini-cli docs/cli/gemini-md.md)
#                skills: ~/.gemini/skills (https://geminicli.com/docs/cli/skills/)
#   OpenCode:    ~/.config/opencode/AGENTS.md (https://opencode.ai/docs/rules/)
#                skills: ~/.config/opencode/skills (https://opencode.ai/docs/skills/)
#                agents: ~/.config/opencode/agents/<name>.md, frontmatter description + mode
#                (https://opencode.ai/docs/agents/; docs use plural "agents", not "agent")
#   Hermes:      skills: ~/.hermes/skills (https://hermes-agent.nousresearch.com/docs/user-guide/features/skills)
#                persona/rules: ~/.hermes/SOUL.md (.../docs/user-guide/features/personality)
# Manifest entries: block:FILE (rules block), file:PATH, dir:PATH, link:PATH.

_in_manifest() { grep -qxF -- "$1" "$AIKIT_MANIFEST" 2>/dev/null; }

# _inst_copy KIND SRC DEST: copy a file (KIND=file) or dir (KIND=dir); never replace what ai-kit did not create.
_inst_copy() {
  local kind=$1 src=$2 dest=$3 tmp
  if { [ -e "$dest" ] || [ -L "$dest" ]; } && ! _in_manifest "$kind:$dest"; then
    echo "ai-kit: skipped $dest (exists and was not created by ai-kit)" >&2
    return 0
  fi
  mkdir -p "$(dirname "$dest")" || die "cannot create $(dirname "$dest")"
  tmp=$(mktemp -d "$dest.XXXXXX") || die "cannot write next to $dest"
  cp -R "$src" "$tmp/x" || { rm -rf "$tmp"; die "cannot write $dest"; }
  rm -rf "$dest"; mv "$tmp/x" "$dest"; rmdir "$tmp"
  manifest_add "$kind:$dest"
}

_inst_skills() { # DESTDIR
  local s
  for s in "$AIKIT_ROOT"/skills/*/; do
    _inst_copy dir "${s%/}" "$1/$(basename "$s")"
  done
}

_use_bulk_worker() { case "${FALLBACK_KIND:-none}" in local|api) return 0;; esac; return 1; }

_inst_claude_agents() {
  local a n
  for a in "$AIKIT_ROOT"/agents/*.md; do
    n=$(basename "$a" .md)
    [ "$n" = bulk-worker ] && ! _use_bulk_worker && continue
    _inst_copy file "$a" "$HOME/.claude/agents/$n.md"
  done
}

# OpenCode agent: keep description, add mode: subagent, drop Claude-only fields (tools, model).
_inst_opencode_agents() {
  local a n tmp dest
  for a in "$AIKIT_ROOT"/agents/*.md; do
    n=$(basename "$a" .md)
    [ "$n" = bulk-worker ] && ! _use_bulk_worker && continue
    tmp=$(mktemp) || die "cannot write temp file"
    awk '
      NR == 1 && $0 == "---" { fm = 1; next }
      fm && $0 == "---" { print "mode: subagent"; print "---"; fm = 0; next }
      fm { if ($0 ~ /^description:/) print; next }
      { print }' "$a" > "$tmp"
    dest=$HOME/.config/opencode/agents/$n.md
    _inst_copy file "$tmp" "$dest"
    rm -f "$tmp"
  done
}

_inst_runtime() {
  local new i link=$HOME/.local/bin/ai-kit
  case "$AIKIT_HOME" in ""|/|"$HOME") die "refusing to use '$AIKIT_HOME' as the ai-kit folder";; esac
  if [ "$AIKIT_ROOT" != "$AIKIT_HOME" ]; then
    if [ -e "$AIKIT_HOME" ] || [ -L "$AIKIT_HOME" ]; then
      _in_manifest "dir:$AIKIT_HOME" || { [ -f "$AIKIT_HOME/ai-kit" ] && [ -f "$AIKIT_HOME/lib/common.sh" ]; } ||
        die "$AIKIT_HOME exists and is not an ai-kit install"
    fi
    mkdir -p "$(dirname "$AIKIT_HOME")" || die "cannot create $(dirname "$AIKIT_HOME")"
    new=$(mktemp -d "$AIKIT_HOME.XXXXXX") || die "cannot create staging dir"
    for i in ai-kit lib skills agents templates; do
      cp -R "$AIKIT_ROOT/$i" "$new/" || { rm -rf "$new"; die "cannot copy $i to $new"; }
    done
    chmod +x "$new/ai-kit" "$new"/skills/offload/scripts/*.sh
    if [ -e "$AIKIT_HOME" ]; then mv "$AIKIT_HOME" "$new.old" || die "cannot replace $AIKIT_HOME"; fi
    mv "$new" "$AIKIT_HOME" || die "cannot install $AIKIT_HOME"
    rm -rf "$new.old"
  fi
  manifest_add "dir:$AIKIT_HOME"
  mkdir -p "$HOME/.local/bin"
  if [ ! -e "$link" ] && [ ! -L "$link" ] || _in_manifest "link:$link" ||
     case "$(readlink "$link" 2>/dev/null)" in "$AIKIT_HOME"/*) true;; *) false;; esac; then
    ln -sfn "$AIKIT_HOME/ai-kit" "$link" || die "cannot link $link"
    manifest_add "link:$link"
  else
    echo "ai-kit: skipped $link (exists and was not created by ai-kit); run $AIKIT_HOME/ai-kit instead" >&2
  fi
}

# _rules_file TOOL: the rules file ai-kit writes its block into (empty for tools without one).
_rules_file() {
  case "$1" in
    claude) echo "$HOME/.claude/CLAUDE.md";;
    codex) echo "$HOME/.codex/AGENTS.md";;
    gemini-cli) echo "$HOME/.gemini/GEMINI.md";;
    opencode) echo "$HOME/.config/opencode/AGENTS.md";;
    hermes) echo "$HOME/.hermes/SOUL.md";;
  esac
}

install_all() {
  local rules t out
  rules=$(mktemp) || die "cannot write temp file"
  render_rules > "$rules"
  _inst_runtime
  for t in ${AIKIT_TOOLS:-}; do
    case "$t" in
      claude)
        block_upsert "$(_rules_file $t)" "$rules"
        _inst_skills "$HOME/.claude/skills"; _inst_claude_agents;;
      codex)
        block_upsert "$(_rules_file $t)" "$rules"
        _inst_skills "$HOME/.agents/skills";;
      gemini-cli)
        block_upsert "$(_rules_file $t)" "$rules"
        _inst_skills "$HOME/.gemini/skills";;
      opencode)
        block_upsert "$(_rules_file $t)" "$rules"
        _inst_skills "$HOME/.config/opencode/skills"; _inst_opencode_agents;;
      hermes)
        block_upsert "$(_rules_file $t)" "$rules"
        _inst_skills "$HOME/.hermes/skills";;
      other)
        out=$(dirname "$AIKIT_MANIFEST")/out
        mkdir -p "$out"
        cp "$rules" "$out/RULES.md"; manifest_add "file:$out/RULES.md"
        _inst_skills "$out/skills"
        echo "ai-kit: for your other tool, paste $out/RULES.md into its global instructions and point its skills folder at $out/skills" >&2;;
      *) echo "ai-kit: unknown tool '$t', skipped" >&2;;
    esac
  done
  rm -f "$rules"
  case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *)
    echo "ai-kit: ~/.local/bin is not on your PATH. Add this line to your shell profile: export PATH=\"\$HOME/.local/bin:\$PATH\"" >&2;;
  esac
  return 0
}
