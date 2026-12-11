#!/bin/sh
# ============================================================================
# 专用分发包同步器（POSIX sh 零依赖，与 sync_packages.ps1 等价）
#
# 事实源：skills/ai-omni-brain-sre/references/knowledge-base/
# 目标：packages/product（给产品）、packages/qa（给测试，含 UI 测试专章）
# 清单：packages/manifest.tsv（TAB 分隔：来源<TAB>目标包<TAB>目标相对路径）
# 来源前缀：相对路径 → 总库 knowledge-base/；templates/ 或 scripts/ → 仓库根同名目录
#           （记忆模板、包内校验脚本不走知识分片，避免污染 kb 索引与分片计数）
#
# 用法：
#   sh scripts/sync_packages.sh            从总库逐字节同步两份专用包
#   sh scripts/sync_packages.sh --check    只检查漂移，不写任何文件
#
# 退出码：0 = SYNC_OK；1 = 漂移/清单错误；2 = 路径或环境错误
# 纪律：包内 references/ 禁手改；新增知识先写总库分片再登记 manifest。
# ============================================================================

LC_ALL=C.UTF-8
export LC_ALL

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$SCRIPT_DIR/.." && pwd)
KB="$REPO/skills/ai-omni-brain-sre/references/knowledge-base"
PKG="$REPO/packages"
MANIFEST="$PKG/manifest.tsv"
CHECK=0
case "${1:-}" in
    --check|-c) CHECK=1 ;;
    "") ;;
    *) printf '[ERROR] 未知参数: %s（只接受 --check）\n' "$1"; exit 2 ;;
esac

[ -f "$MANIFEST" ] || { printf '[ERROR] 清单不存在: %s\n' "$MANIFEST"; exit 2; }
[ -d "$KB" ] || { printf '[ERROR] 总库不存在: %s\n' "$KB"; exit 2; }

TMP="${TMPDIR:-/tmp}/omni-sync.$$"
EXPECT="$TMP/expect.txt"
FOUND="$TMP/found.txt"
SYNCLINES="$TMP/synclines.txt"
mkdir -p "$TMP"
: > "$EXPECT"
: > "$SYNCLINES"

hash256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        cksum "$1" | awk '{print $1}'
    fi
}
if command -v sha256sum >/dev/null 2>&1 || command -v shasum >/dev/null 2>&1; then
    ALGO=SHA256
else
    ALGO=CKSUM
fi

ERR=0
N=0
while IFS='	' read -r SRC PKGNAME DST; do
    case "$SRC" in ''|'#'*) continue ;; esac
    [ -n "$PKGNAME" ] && [ -n "$DST" ] || { printf '[ERROR] 清单字段不全: %s\n' "$SRC"; ERR=$((ERR + 1)); continue; }
    case "$PKGNAME" in product|qa) ;; *) printf '[ERROR] 未知目标包: %s\n' "$PKGNAME"; ERR=$((ERR + 1)); continue; ;; esac
    case "$DST" in *..*|/*) printf '[ERROR] 非法目标路径: %s\n' "$DST"; ERR=$((ERR + 1)); continue ;; esac
    case "$SRC" in
        templates/*|scripts/*) FROM="$REPO/$SRC" ;;
        *) FROM="$KB/$SRC" ;;
    esac
    TO="$PKG/$PKGNAME/$DST"
    if [ ! -f "$FROM" ]; then
        printf '[FAIL] 来源文件缺失: %s\n' "$SRC"
        ERR=$((ERR + 1))
        continue
    fi
    N=$((N + 1))
    printf '%s/%s\n' "$PKGNAME" "$DST" >> "$EXPECT"
    if [ "$CHECK" -eq 1 ]; then
        if [ ! -f "$TO" ]; then
            printf '[DRIFT] 缺少: %s/%s\n[FIX]  运行 sh scripts/sync_packages.sh\n' "$PKGNAME" "$DST"
            ERR=$((ERR + 1))
        elif ! cmp -s "$FROM" "$TO"; then
            printf '[DRIFT] 内容不一致: %s/%s\n[FIX]  改总库 %s 后重跑同步，禁改副本\n' "$PKGNAME" "$DST" "$SRC"
            ERR=$((ERR + 1))
        else
            printf '[PASS] %s/%s\n' "$PKGNAME" "$DST"
        fi
    else
        mkdir -p "$(dirname -- "$TO")" || { printf '[ERROR] 无法建目录: %s\n' "$(dirname -- "$TO")"; exit 2; }
        cp -f "$FROM" "$TO" || { printf '[ERROR] 复制失败: %s\n' "$SRC"; exit 2; }
        printf '[SYNC] %s/%s <- %s\n' "$PKGNAME" "$DST" "$SRC"
        printf '| %s | %s | %s | `%s` |\n' "$PKGNAME" "$DST" "$SRC" "$(hash256 "$TO")" >> "$SYNCLINES"
    fi
done < "$MANIFEST"

# 副本目录里不应存在清单外的文件（残留即漂移）；scripts/ 下包自有脚本不纳入扫描
if [ -d "$PKG/product/references" ] || [ -d "$PKG/qa/references" ] || [ -d "$PKG/product/memory" ]; then
    : > "$FOUND"
    for d in "$PKG/product/references" "$PKG/qa/references" "$PKG/product/memory" "$PKG/qa/memory"; do
        [ -d "$d" ] || continue
        find "$d" -type f | sed "s#^$PKG/##" | sort >> "$FOUND"
    done
    sort -o "$EXPECT" "$EXPECT"
    sort -u -o "$FOUND" "$FOUND"
    EXTRA=$(comm -13 "$EXPECT" "$FOUND")
    if [ -n "$EXTRA" ]; then
        printf '%s\n' "$EXTRA" | while IFS= read -r e; do printf '[EXTRA] 清单外副本: %s\n' "$e"; done
        ERR=$((ERR + 1))
    fi
fi

if [ "$CHECK" -eq 0 ] && [ "$ERR" -eq 0 ]; then
    STAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    {
        printf '# 专用包同步记录（自动生成，禁手改）\n\n'
        printf -- '- 生成时间: `%s`\n' "$STAMP"
        printf -- '- 引擎: `sh`\n'
        printf -- '- 事实源: `skills/ai-omni-brain-sre/references/knowledge-base/`\n'
        printf -- '- 清单: `packages/manifest.tsv`\n'
        printf -- '- 摘要算法: `%s`\n' "$ALGO"
        printf -- '- 条目数: `%d`\n\n' "$N"
        printf '| 目标包 | 目标文件 | 来源分片 | %s |\n' "$ALGO"
        printf '| :--- | :--- | :--- | :--- |\n'
        cat "$SYNCLINES"
    } > "$PKG/SYNC.md"
    printf '[WRITE] packages/SYNC.md（%d 条）\n' "$N"
fi

rm -rf "$TMP" 2>/dev/null || true
printf '%s\n' '------------------------------------------------------------------'
if [ "$ERR" -eq 0 ]; then
    if [ "$CHECK" -eq 1 ]; then printf 'SYNC_OK（%d 条，无漂移）\n' "$N"; else printf 'SYNC_OK（已同步 %d 条）\n' "$N"; fi
    exit 0
fi
if [ "$CHECK" -eq 1 ]; then printf 'SYNC_DRIFT（%d 项异常，禁交付）\n' "$ERR"; else printf 'SYNC_FAIL（%d 项异常）\n' "$ERR"; fi
exit 1
