#!/bin/sh
# kb_query.sh — 知识库检索（R24）
#
# 输入：查询串（中文按二元组、英文按整词切分）
# 输出：每行 相对路径:起行-止行 <TAB> 分数 <TAB> 章节标题
#       模型据此只读命中区间，不读整片
#
# 用法：
#   sh kb_query.sh "逻辑删除唯一索引"
#   sh kb_query.sh -n 10 --explain "脱敏 导出"
# 环境变量 KB_ROOT 可指向其他知识库根（夹具用）
set -u
LC_ALL=C.UTF-8
export LC_ALL

SD=$(cd "$(dirname "$0")" && pwd)
KB=${KB_ROOT:-"$SD/../references/knowledge-base"}
IDX="$KB/index"

if [ ! -f "$IDX/lexicon.tsv" ] || [ ! -f "$IDX/blocks.tsv" ]; then
    echo "FAIL|索引缺失，先运行 kb_index_build.sh（$IDX）"
    exit 1
fi

TOP=5
EXPLAIN=0
Q=""
while [ $# -gt 0 ]; do
    case "$1" in
        -n) TOP=${2:-5}; shift 2 ;;
        --explain) EXPLAIN=1; shift ;;
        -h|--help)
            echo "用法: sh kb_query.sh [-n 条数] [--explain] \"查询串\""
            exit 0 ;;
        *) Q="$1"; shift ;;
    esac
done
if [ -z "$Q" ]; then
    echo "FAIL|缺少查询串"
    exit 1
fi

awk -F'\t' -v q="$Q" -v top="$TOP" -v explain="$EXPLAIN" '
# ---------- 分词：与建索引同规则 ----------
function q_terms(    n, ch, i, a, b, t, m, arr, j) {
    n = split(q, ch, "")
    for (i = 1; i < n; i++) {
        a = ch[i]; b = ch[i+1]
        if (a == "" || b == "") continue
        if (a ~ /[ -~]/ || b ~ /[ -~]/) continue
        if (a ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』]/) continue
        if (b ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』]/) continue
        terms[a b] = 1
    }
    m = split(q, arr, /[^A-Za-z0-9_.-]+/)
    for (j = 1; j <= m; j++) {
        t = tolower(arr[j])
        if (length(t) >= 3 && t ~ /[A-Za-z]/) terms[t] = 1
    }
}
# ---------- 读三张表 ----------
FILENAME ~ /pager\.tsv$/  { pk[++np] = $1; pl[np] = $2; next }
FILENAME ~ /lexicon\.tsv$/ { lex[$1] = $2; lkeys[++nl] = $1; next }
FILENAME ~ /blocks\.tsv$/  {
    d = $1
    if (!(d in bcnt)) { bcnt[d] = 0 }
    bcnt[d]++
    bs[d, bcnt[d]] = $2 + 0; be[d, bcnt[d]] = $3 + 0; bt[d, bcnt[d]] = $5
    nblocks++
    next
}
FILENAME ~ /docs\.tsv$/    { path[$1] = $2; next }
BEGIN { q_terms(); nblocks = 0 }
# 页目录二分：返回 <= 查询词的最后一页（近邻提示用）
function near(k,    lo, hi, mid, best) {
    lo = 1; hi = np; best = 0
    while (lo <= hi) {
        mid = int((lo + hi) / 2)
        if (pk[mid] <= k) { best = mid; lo = mid + 1 } else { hi = mid - 1 }
    }
    return best
}
END {
    hits = 0
    for (t in terms) {
        post = lex[t]
        checked++
        if (post == "") {
            pg = near(t)
            miss = miss (miss ? "、" : "") t (pg > 0 ? "（近邻:" pk[pg] "）" : "")
            continue
        }
        # 文档频次与逆文档频率
        npost = split(post, plist, ",")
        df = npost
        idf = log(1 + nblocks / (df + 0.5))
        for (i = 1; i <= npost; i++) {
            split(plist[i], pw, "@")
            d = pw[1]
            split(pw[2], lw, ":")
            ln = lw[1] + 0; w = lw[2] + 0
            # 行号映射到所属章节块；同一词对同一块只计一次最高权重，防高频词压过关键术语
            for (j = 1; j <= bcnt[d]; j++) {
                if (ln >= bs[d, j] && ln <= be[d, j]) {
                    k = d SUBSEP j
                    tk = t SUBSEP k
                    contrib = w * idf
                    if (!(tk in seen)) { seen[tk] = 1; sc[k] += contrib; curmax[tk] = contrib; hit[k] = 1 }
                    else if (contrib > curmax[tk]) { sc[k] += contrib - curmax[tk]; curmax[tk] = contrib }
                    break
                }
            }
        }
    }
    if (explain) printf "TERMS|%d|MISS|%s\n", checked, (miss == "" ? "无" : miss) > "/dev/stderr"
    for (k in hit) {
        split(k, kk, SUBSEP)
        d = kk[1]; bi = kk[2]
        s = sc[k]
        out[++hits] = sprintf("%.3f\t%s:%d-%d\t%s", s, path[d], bs[d, bi], be[d, bi], bt[d, bi])
    }
    if (hits == 0) {
        printf "EMPTY|未命中%s\n", (miss != "" ? "；相近键：" miss : "；请换关键词或重建索引")
        exit 3
    }
    # 简单插入排序（结果集小，无需外部 sort）
    for (i = 2; i <= hits; i++) {
        v = out[i]
        vs = v + 0
        j = i - 1
        while (j >= 1 && (out[j] + 0) < vs) { out[j+1] = out[j]; j-- }
        out[j+1] = v
    }
    lim = (hits < top ? hits : top)
    for (i = 1; i <= lim; i++) print out[i]
}
' "$IDX/pager.tsv" "$IDX/lexicon.tsv" "$IDX/blocks.tsv" "$IDX/docs.tsv"
