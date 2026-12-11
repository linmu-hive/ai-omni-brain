#!/bin/sh
# ============================================================================
# 专用包记忆域隔离检查（POSIX sh 零依赖）
#
# 用法：sh check_memory.sh <包根> [运行态记忆目录]
# 退出码：0 = DOMAIN_OK；1 = DOMAIN_VIOLATION；2 = 参数/文件错误
# 依据：common/project-memory.md（IRON-36 / R29-10）、packages/<pkg>/memory/DOMAINS.txt
# ============================================================================

LC_ALL=C.UTF-8
export LC_ALL

PKGROOT="$1"
MEMDIR="${2:-}"
[ -n "$PKGROOT" ] || { printf '[ERROR] 用法: sh check_memory.sh <包根> [记忆目录]\n'; exit 2; }
[ -f "$PKGROOT/memory/DOMAINS.txt" ] || { printf '[ERROR] 缺 DOMAINS.txt: %s\n' "$PKGROOT"; exit 2; }
[ -d "$PKGROOT/memory/domains" ] || { printf '[ERROR] 缺 memory/domains: %s\n' "$PKGROOT"; exit 2; }

ALLOW=$(tr -d ' \r\n' < "$PKGROOT/memory/DOMAINS.txt")
ERR=0
printf '域隔离检查: %s 允许域=%s\n' "$PKGROOT" "$ALLOW"

# 1 包内域片集合必须等于 DOMAINS.txt（多一个/少一个即越界）
for f in "$PKGROOT"/memory/domains/*.md; do
    [ -f "$f" ] || continue
    d=$(basename "$f" .md)
    case ",$ALLOW," in
        *",$d,"*) printf '[PASS] 域片在允许集: %s\n' "$d" ;;
        *) printf '[FAIL] 越界域片: %s（禁读禁写）\n' "$d"; ERR=$((ERR + 1)) ;;
    esac
done
for d in $(printf '%s' "$ALLOW" | tr ',' ' '); do
    [ -f "$PKGROOT/memory/domains/$d.md" ] || { printf '[FAIL] 缺域片: %s\n' "$d"; ERR=$((ERR + 1)); }
done

# 2 体积预算 R29-1 / R29-3
[ -f "$PKGROOT/memory/PROJECT_MEMORY.md" ] || { printf '[FAIL] 缺 PROJECT_MEMORY.md 入口\n'; ERR=$((ERR + 1)); }
for f in "$PKGROOT"/memory/PROJECT_MEMORY.md "$PKGROOT"/memory/domains/*.md; do
    [ -f "$f" ] || continue
    sz=$(wc -c < "$f" | tr -d ' ')
    if [ "$sz" -le 8192 ]; then printf '[PASS] 体积 %sB: %s\n' "$sz" "$(basename "$f")"; else printf '[FAIL] 超 8KB: %s (%sB)\n' "$f" "$sz"; ERR=$((ERR + 1)); fi
done

# 3 运行态记忆目录（给了就查越界与漂移）
if [ -n "$MEMDIR" ]; then
    [ -d "$MEMDIR" ] || { printf '[ERROR] 记忆目录不存在: %s\n' "$MEMDIR"; exit 2; }
    if [ -d "$MEMDIR/domains" ]; then
        for f in "$MEMDIR"/domains/*.md; do
            [ -f "$f" ] || continue
            d=$(basename "$f" .md)
            case ",$ALLOW," in
                *",$d,"*) printf '[PASS] 运行态域在允许集: %s\n' "$d" ;;
                *) printf '[FAIL] 运行态越界域: %s\n' "$d"; ERR=$((ERR + 1)) ;;
            esac
        done
    fi
    SYNC="$PKGROOT/../../scripts/pm_sync.sh"
    if [ -f "$SYNC" ]; then
        OUT=$(sh "$SYNC" --check "$MEMDIR" 2>&1 | tail -n 1)
        printf '[INFO] pm_sync --check: %s\n' "$OUT"
        case "$OUT" in MEMORY_OK*) ;; *) ERR=$((ERR + 1)) ;; esac
    fi
fi

if [ "$ERR" -eq 0 ]; then printf 'DOMAIN_OK（允许域 %s）\n' "$ALLOW"; exit 0; fi
printf 'DOMAIN_VIOLATION（%d 项异常）\n' "$ERR"
exit 1
