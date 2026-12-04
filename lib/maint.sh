# ai-kit update and uninstall. Sourced by the ai-kit dispatcher after install.sh.

cmd_update() {
  local repo remote branch
  config_load; repo=${AIKIT_REPO:-$AIKIT_ROOT}
  # Via the installed link AIKIT_ROOT is the runtime copy; the clone path comes from setup (AIKIT_REPO).
  [ "$repo" != "$AIKIT_HOME" ] || die "ai-kit does not know where its git clone is; run setup.sh from the clone once"
  [ "$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)" = "$(cd "$repo" 2>/dev/null && pwd -P)" ] ||
    die "$repo is not its own git clone; reinstall from the ai-kit repository"
  [ -z "$(git -C "$repo" status --porcelain --untracked-files=no)" ] || die "$repo has uncommitted changes; commit or discard them (git -C $repo status), then run again"
  remote=origin; git -C "$repo" remote | grep -qx upstream && remote=upstream
  branch=$(git -C "$repo" symbolic-ref --short HEAD) || die "$repo is not on a branch"
  git -C "$repo" pull --ff-only "$remote" "$branch" || die "could not update from $remote/$branch"
  AIKIT_ROOT=$repo install_all # copy from the pulled clone, not the runtime copy
}

# _rm_safe KIND PATH: delete only what ai-kit could have created; missing paths are skipped.
_rm_safe() {
  local kind=$1 p=$2
  case "$kind" in
    dir)
      while [ "${#p}" -gt 1 ] && [ "${p%/}" != "$p" ]; do p=${p%/}; done
      case "$p" in
        "$HOME"/*) ;;
        *) return 0;;
      esac
      case "$p/" in */../*|*/./*|*//*) return 0;; esac
      if [ -L "$p" ]; then rm -f "$p"
      elif [ -d "$p" ] && [ -e "$p/.git" ]; then echo "ai-kit: kept $p (it is a git clone)" >&2
      elif [ -d "$p" ]; then rm -rf "$p"; fi;;
    file) { [ -f "$p" ] || [ -L "$p" ]; } && rm -f "$p";;
    link) [ -L "$p" ] && rm -f "$p";;
  esac
  return 0
}

cmd_uninstall() {
  local a kind p line backups= del=n
  printf 'Remove ai-kit from this machine? (y/n) ' >&2
  IFS= read -r a || a=n
  case "$a" in y|Y|yes|YES|Yes) ;; *) echo "Nothing removed." >&2; return 0;; esac
  while IFS= read -r line; do
    kind=${line%%:*}; p=${line#*:}
    case "$kind" in
      block) (block_remove "$p") || echo "ai-kit: could not clean $p" >&2; [ -e "$p.ai-kit-backup" ] && backups="$backups$p.ai-kit-backup
";;
      *) _rm_safe "$kind" "$p";;
    esac
  done < <(manifest_list)
  rm -f "$AIKIT_MANIFEST"
  printf 'Also delete your settings and keys (%s)? (y/n, default n) ' "$AIKIT_CONFIG" >&2
  IFS= read -r del || del=n
  case "$del" in y|Y|yes|YES|Yes) rm -f "$AIKIT_CONFIG"; echo "Settings deleted." >&2;; *) echo "Settings kept." >&2;; esac
  echo "ai-kit removed." >&2
  if [ -n "$backups" ]; then
    echo "Your original files were backed up next to the edited ones and were NOT restored:" >&2
    printf '%s' "$backups" | sed 's/^/  /' >&2
  fi
}
