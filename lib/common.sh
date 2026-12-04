# ai-kit common library. Source it; bash 3.2 compatible (no assoc arrays, mapfile, ${v,,}, sed -i).
AIKIT_CONFIG=${AIKIT_CONFIG:-$HOME/.config/ai-kit/config}
AIKIT_HOME=${AIKIT_HOME:-$HOME/.local/share/ai-kit}
AIKIT_MANIFEST=${AIKIT_MANIFEST:-$HOME/.config/ai-kit/manifest}
AIKIT_BEGIN='<!-- ai-kit:start -->'
AIKIT_END='<!-- ai-kit:end -->'

die() { echo "ai-kit: $*" >&2; exit 1; }

config_load() { [ -f "$AIKIT_CONFIG" ] && . "$AIKIT_CONFIG"; return 0; }

# config_save VAR...: write each as VAR=<%q value>, mode 600, atomically.
config_save() {
  local tmp v
  mkdir -p "$(dirname "$AIKIT_CONFIG")" || die "cannot create config dir"
  tmp=$(mktemp "$AIKIT_CONFIG.XXXXXX") || die "cannot write config"
  chmod 600 "$tmp"
  for v in "$@"; do printf '%s=%q\n' "$v" "${!v}" >> "$tmp"; done
  mv "$tmp" "$AIKIT_CONFIG"
}

# ask VAR "Prompt" [default]: one line from stdin; empty keeps current value, else default.
ask() {
  local var=$1 prompt=$2 def=${3:-} cur line
  cur=${!var:-$def}
  printf '%s [%s]: ' "$prompt" "${cur:-(none)}" >&2
  IFS= read -r line || [ -n "$line" ] || return 1
  [ -n "$line" ] && cur=$line
  eval "$var=\$cur"
}

# ask_secret: like ask, hides input on a TTY and never echoes the current value.
ask_secret() {
  local var=$1 prompt=$2 cur line shown=
  cur=${!var:-}
  [ -n "$cur" ] && shown="(set)"
  printf '%s [%s]: ' "$prompt" "$shown" >&2
  if [ -t 0 ]; then IFS= read -r -s line || [ -n "$line" ] || return 1; echo >&2; else IFS= read -r line || [ -n "$line" ] || return 1; fi
  [ -n "$line" ] && cur=$line
  eval "$var=\$cur"
}

_choice_menu() { # words -> numbered list on stderr
  local i=1 w
  for w in $1; do printf '  %d) %s\n' "$i" "$w" >&2; i=$((i + 1)); done
}

_nth_word() { # n words
  local i=1 w
  for w in $2; do [ "$i" = "$1" ] && { echo "$w"; return 0; }; i=$((i + 1)); done
  return 1
}

# _word_ok WORD "a b c": 0 if WORD is in the list.
_word_ok() { local w; for w in $2; do [ "$w" = "$1" ] && return 0; done; return 1; }

# ask_choice VAR "Prompt" "a b c": answer 1..n (or the word itself); empty keeps current; a bad answer re-asks once.
ask_choice() {
  local var=$1 prompt=$2 words=$3 line w try
  _choice_menu "$words"
  for try in 1 2; do
    printf '%s [%s]: ' "$prompt" "${!var:-(none)}" >&2
    IFS= read -r line || [ -n "$line" ] || return 1
    [ -z "$line" ] && return 0
    if w=$(_nth_word "$line" "$words" 2>/dev/null); then line=$w; fi
    if _word_ok "$line" "$words"; then eval "$var=\$line"; return 0; fi
    echo "Please pick a number from the list." >&2
  done
  return 0 # still invalid: keep the current value
}

# ask_multi VAR "Prompt" "a b c": answer "1,3" -> "a c"; empty keeps current; any bad entry re-asks once.
ask_multi() {
  local var=$1 prompt=$2 words=$3 line n w out bad try
  _choice_menu "$words"
  for try in 1 2; do
    printf '%s (comma-separated) [%s]: ' "$prompt" "${!var:-(none)}" >&2
    IFS= read -r line || [ -n "$line" ] || return 1
    [ -z "$line" ] && return 0
    out=; bad=; set -f # a typed * must not glob
    for n in $(echo "$line" | tr ',' ' '); do
      w=$(_nth_word "$n" "$words" 2>/dev/null) || w=$n
      _word_ok "$w" "$words" || bad=1
      out="${out:+$out }$w"
    done
    set +f
    if [ -z "$bad" ]; then eval "$var=\$out"; return 0; fi
    echo "Please pick a number from the list." >&2
  done
  return 0
}

manifest_add() {
  mkdir -p "$(dirname "$AIKIT_MANIFEST")"
  grep -qxF -- "$1" "$AIKIT_MANIFEST" 2>/dev/null || echo "$1" >> "$AIKIT_MANIFEST"
}
manifest_list() { [ -f "$AIKIT_MANIFEST" ] && cat "$AIKIT_MANIFEST"; return 0; }

# A start marker without an end marker would make awk eat the rest of the file.
_block_check() {
  if grep -qxF "$AIKIT_BEGIN" "$1" 2>/dev/null && ! grep -qxF "$AIKIT_END" "$1"; then
    die "$1 has an ai-kit start marker but no end marker; fix it by hand"
  fi
}

# block_upsert FILE TEXTFILE: insert/replace the marked block; one-time backup of foreign files.
block_upsert() {
  local file=$1 text=$2 tmp
  mkdir -p "$(dirname "$file")" || die "cannot create $(dirname "$file")"
  _block_check "$file"
  tmp=$(mktemp "$file.XXXXXX") || die "cannot write $file"
  if [ -f "$file" ] && grep -qF "$AIKIT_BEGIN" "$file"; then
    awk -v b="$AIKIT_BEGIN" -v e="$AIKIT_END" -v t="$text" '
      $0 == b { print; while ((getline l < t) > 0) print l; skip = 1; next }
      skip && $0 == e { skip = 0 }
      !skip { print }' "$file" > "$tmp"
  else
    if [ -f "$file" ]; then
      [ -e "$file.ai-kit-backup" ] || cp -p "$file" "$file.ai-kit-backup"
      cat "$file" > "$tmp"
      [ -s "$file" ] && echo >> "$tmp"
    fi
    { echo "$AIKIT_BEGIN"; cat "$text"; echo "$AIKIT_END"; } >> "$tmp"
  fi
  cat "$tmp" > "$file" && rm -f "$tmp" # cat keeps mode/owner/symlink
  manifest_add "block:$file"
}

# block_remove FILE: drop the marked block and the one blank line block_upsert put before it.
block_remove() {
  local file=$1 tmp
  [ -f "$file" ] && grep -qF "$AIKIT_BEGIN" "$file" || return 0
  _block_check "$file"
  tmp=$(mktemp "$file.XXXXXX") || die "cannot write $file"
  awk -v b="$AIKIT_BEGIN" -v e="$AIKIT_END" '
    held { if ($0 == b) { skip = 1; held = 0; next } print ""; held = 0 }
    skip { if ($0 == e) skip = 0; next }
    $0 == "" { held = 1; next }
    $0 == b { skip = 1; next }
    { print }
    END { if (held) print "" }' "$file" > "$tmp"
  # undo upsert's added newline when the original lacked one; drop a file ai-kit created (no backup) that is now empty
  if [ -f "$file.ai-kit-backup" ]; then
    if [ -n "$(tail -c1 "$file.ai-kit-backup")" ] && { cat "$file.ai-kit-backup"; echo; } | cmp -s - "$tmp"; then
      cat "$file.ai-kit-backup" > "$tmp"
    fi
  elif [ ! -s "$tmp" ]; then
    rm -f "$tmp"
    if [ -L "$file" ]; then : > "$file"; else rm -f "$file"; fi # never remove a symlink
    return 0
  fi
  cat "$tmp" > "$file" && rm -f "$tmp"
}
