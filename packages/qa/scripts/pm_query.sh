#!/bin/sh
# ============================================================================
# 项目记忆检索（R29-2 / R29-5，POSIX sh 零依赖）
#
# 用法：sh scripts/pm_query.sh <MEM_DIR> <关键词> [-n N]
# 输出：最多 N 条 <域片路径:起行-止行>，禁返回全文；末行 MEMORY_HITS <条数>
# 退出码：0 = 有命中或 EMPTY；1 = MEMORY_BUDGET_FAIL；2 = 参数/文件错误
# ============================================================================

LC_ALL=C.UTF-8
export LC_ALL

D="$1"; Q="$2"; N="${4:-3}"
[ "${3:-}" = "-n" ] || N=3
[ -n "$D" ] && [ -n "$Q" ] || { printf '[ERROR] 用法: pm_query.sh <MEM_DIR> <关键词> [-n N]\n'; exit 2; }
[ -f "$D/INDEX.tsv" ] || { printf '[ERROR] INDEX.tsv 不存在: %s（先跑 pm_sync.sh --init）\n' "$D"; exit 2; }
case "$N" in ''|*[!0-9]*) printf '[ERROR] -n 必须为正整数\n'; exit 2;; esac
if [ "$N" -gt 3 ]; then printf 'MEMORY_BUDGET_FAIL（-n %s > 3，R29-2 单次加载域片 ≤ 3）\n' "$N"; exit 1; fi
[ "$N" -lt 1 ] && N=1

TMP="${TMPDIR:-/tmp}/pm-q.$$"
mkdir -p "$TMP"

# 关键词切键：中文 bigram + 英文词（与 pm_sync 的建键规则一致）
printf '%s\n' "$Q" | awk '
function emit_cjk(s,    i, L, a, b) {
    L = length(s)
    for (i = 1; i < L; i++) {
        a = substr(s, i, 1); b = substr(s, i+1, 1)
        if (a ~ /[ -~]/ || b ~ /[ -~]/) continue
        if (a ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』]/) continue
        if (b ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』]/) continue
        printf "%s%s\n", a, b
    }
}
function emit_ascii(s,    n, arr, i, t) {
    n = split(s, arr, /[^A-Za-z0-9_.-]+/)
    for (i = 1; i <= n; i++) { t = arr[i]; if (length(t) >= 3 && t ~ /[A-Za-z]/) print tolower(t) }
}
{ emit_cjk($0); emit_ascii($0) }
' | sort -u > "$TMP/keys"

if [ ! -s "$TMP/keys" ]; then printf 'EMPTY（关键词无可建键字符）\n'; rm -rf "$TMP" >/dev/null 2>&1 || true; exit 0; fi

awk -F'\t' -v n="$N" '
    NR == FNR { keys[$1] = 1; next }
    ($1 in keys) { loc = $3; score[loc] += 1; dom[loc] = $2 }
    END {
        for (l in score) printf "%d\t%s\t%s\n", score[l], dom[l], l
    }
' "$TMP/keys" "$D/INDEX.tsv" | sort -rn -k1,1 | head -n "$N" > "$TMP/hits"

CNT=$(wc -l < "$TMP/hits" | tr -d ' ')
if [ "${CNT:-0}" -eq 0 ]; then
    printf 'EMPTY（无命中，换关键词或登记 Blocking_Issues）\n'
    printf 'MEMORY_HITS 0\n'
    rm -rf "$TMP" >/dev/null 2>&1 || true
    exit 0
fi
awk -F'\t' '{ printf "%s\t命中键 %s 个\t域 %s\n", $3, $1, $2 }' "$TMP/hits"
printf 'MEMORY_HITS %s\n' "$CNT"
rm -rf "$TMP" >/dev/null 2>&1 || true
exit 0
