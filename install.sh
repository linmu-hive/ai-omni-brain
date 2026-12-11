#!/usr/bin/env sh
# ai-omni-brain v3.0 installer (POSIX: macOS / Linux / Git Bash)
set -eu

SSOT="$HOME/.ai-omni-brain"
REPO_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STAMP=$(date +%Y%m%d%H%M%S)
GITIGNORE="$HOME/.gitignore_global"

log() { printf '%s\n' "$1"; }

# Returns 0 when path exists and is a symlink resolving under SSOT.
is_ssot_link() {
  _p="$1"
  [ -L "$_p" ] || return 1
  _t=$(readlink "$_p" 2>/dev/null || true)
  case "$_t" in
    "$SSOT"/*|"$SSOT") return 0 ;;
    *) return 1 ;;
  esac
}

# Non-destructive backup: rename existing non-SSOT target to <name>.bak.<STAMP>.
backup_if_needed() {
  _p="$1"
  if [ -e "$_p" ] || [ -L "$_p" ]; then
    if is_ssot_link "$_p"; then
      log "[SKIP] $_p 已指向 SSOT，保留"
      return 0
    fi
    _bak="$_p.bak.$STAMP"
    mv "$_p" "$_bak"
    log "[BAK] $_p -> $_bak"
  fi
}

link_file() {
  _src="$1"; _dst="$2"
  mkdir -p "$(dirname -- "$_dst")"
  backup_if_needed "$_dst"
  ln -s "$_src" "$_dst"
  log "[LINK] $_dst -> $_src"
}

link_dir() {
  _src="$1"; _dst="$2"
  mkdir -p "$(dirname -- "$_dst")"
  backup_if_needed "$_dst"
  ln -s "$_src" "$_dst"
  log "[LINK] $_dst -> $_src"
}

# 1. SSOT initialization and full sync.
mkdir -p "$SSOT/memory"
cp -f "$REPO_DIR/CORE_ROUTER.md" "$SSOT/CORE_ROUTER.md"
mkdir -p "$SSOT/skills"
cp -Rf "$REPO_DIR/skills/." "$SSOT/skills/"
log "[OK] SSOT 初始化完成: $SSOT"

# 2-3. Four-client routing with non-destructive backup.
link_file "$SSOT/CORE_ROUTER.md" "$HOME/.codex/AGENTS.md"
link_dir "$SSOT/skills" "$HOME/.codex/skills"

# Cursor: fixed header + full router content, materialized as a real file.
CURSOR_RULE="$HOME/.cursor/rules/00-omni-brain.mdc"
mkdir -p "$(dirname -- "$CURSOR_RULE")"
backup_if_needed "$CURSOR_RULE"
{
  printf '%s\n' '---' 'description: AI Omni-Brain Core Router' 'alwaysApply: true' '---' ''
  cat "$SSOT/CORE_ROUTER.md"
} > "$CURSOR_RULE"
log "[WRITE] $CURSOR_RULE (头部 + 全文)"
link_dir "$SSOT/skills" "$HOME/.cursor/skills"

link_file "$SSOT/CORE_ROUTER.md" "$HOME/.workbuddy/GLOBAL_RULES.md"
link_dir "$SSOT/skills" "$HOME/.workbuddy/skills"

link_file "$SSOT/CORE_ROUTER.md" "$HOME/.qwen/AGENTS.md"
link_dir "$SSOT/skills" "$HOME/.qwen/skills"

# 5. Global git ignore de-duplication.
touch "$GITIGNORE"
if ! grep -qxF '.ai-workflow/' "$GITIGNORE"; then
  printf '%s\n' '.ai-workflow/' >> "$GITIGNORE"
  log "[WRITE] 追加 .ai-workflow/ 到 $GITIGNORE"
else
  log "[SKIP] .ai-workflow/ 已存在"
fi
git config --global core.excludesfile "$GITIGNORE"

# 6. Idempotency health check.
log "--- HEALTH CHECK ---"
FAIL_COUNT=0
check_file() {
  if [ -r "$1" ]; then log "[OK] $1"; else log "[FAIL] $1"; FAIL_COUNT=$((FAIL_COUNT + 1)); fi
}
check_dir() {
  if [ -d "$1" ] && [ -r "$1" ]; then log "[OK] $1"; else log "[FAIL] $1"; FAIL_COUNT=$((FAIL_COUNT + 1)); fi
}
check_file "$HOME/.codex/AGENTS.md"
check_dir "$HOME/.codex/skills"
check_file "$HOME/.cursor/rules/00-omni-brain.mdc"
check_dir "$HOME/.cursor/skills"
check_file "$HOME/.workbuddy/GLOBAL_RULES.md"
check_dir "$HOME/.workbuddy/skills"
check_file "$HOME/.qwen/AGENTS.md"
check_dir "$HOME/.qwen/skills"

if [ "$FAIL_COUNT" -eq 0 ]; then
  log "[OK] 四端体检全部通过"
  exit 0
else
  log "[FAIL] 共 $FAIL_COUNT 项未通过"
  exit 1
fi
