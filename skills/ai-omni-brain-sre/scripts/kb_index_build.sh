#!/bin/sh
# kb_index_build.sh — 生成知识库两级有序索引（R24）
#
# 产物（references/knowledge-base/index/）：
#   docs.tsv     分片清单：docId 相对路径 行数
#   blocks.tsv   章节块表：docId 起行 止行 级别 标题
#   lexicon.tsv  叶层有序键表：key<TAB>docId@行:权重,...
#   pager.tsv    内节点页目录：页首key<TAB>lexicon 行号
#   meta.tsv     元信息：分片数、键数、页数、生成时间、格式版本
#
# 键的物理有序即 B+Tree 叶层；pager 每 PAGE 个键一条，是非叶路由层。
# 用法：sh kb_index_build.sh [知识库根目录]
set -u
LC_ALL=C.UTF-8
export LC_ALL

SD=$(cd "$(dirname "$0")" && pwd)
KB=${1:-"$SD/../references/knowledge-base"}
OUT="$KB/index"
PAGE=64
TMP="${TMPDIR:-/tmp}/kb-idx.$$"

if [ ! -d "$KB" ]; then
    echo "FAIL|知识库目录不存在：$KB"
    exit 1
fi
mkdir -p "$OUT" "$TMP" || { echo "FAIL|无法创建索引目录 $OUT"; exit 1; }

# 收集分片：排除 index 自身与三张导航/登记表（INDEX/ROUTER/SOURCES 不是知识分片）
find "$KB" -type f -name '*.md' ! -path "$OUT/*" \
    ! -name 'INDEX.md' ! -name 'ROUTER.md' ! -name 'SOURCES.md' | LC_ALL=C sort > "$TMP/list"
N=$(wc -l < "$TMP/list" | tr -d ' ')
if [ "$N" -eq 0 ]; then
    echo "FAIL|未找到任何分片（$KB）"
    exit 1
fi

# 路径统一为正斜杠，避免 Windows 反斜杠被 awk 当转义序列
KBR=$(printf '%s' "$KB" | tr '\\' '/')
KBR=${KBR%/}
OUTR=$(printf '%s' "$OUT" | tr '\\' '/')

# 单遍扫描：输出 D/B/L 三类行，交由 awk 分流
awk -v kbroot="$KBR" '
function flush_block(   ) {
    if (blk_start > 0) printf "B\t%s\t%d\t%d\t%d\t%s\n", docid, blk_start, blk_end, blk_lv, blk_title
}
# 中文二元组：只处理非 ASCII 连续段，排除全角标点，避免噪声键
function emit_cjk(s, ln, w,    i, L, a, b) {
    L = length(s)
    for (i = 1; i < L; i++) {
        a = substr(s, i, 1); b = substr(s, i+1, 1)
        if (a == "" || b == "") continue
        if (a ~ /[ -~]/ || b ~ /[ -~]/) continue
        if (a ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』：；]/) continue
        if (b ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』：；]/) continue
        printf "K\t%s%s\t%s\t%d\t%d\n", a, b, docid, ln, w
    }
}
# 英文与标识符：长度 >= 3 且含字母，排除纯数字与纯符号
function emit_ascii(s, ln, w,    n, arr, i, t) {
    n = split(s, arr, /[^A-Za-z0-9_.-]+/)
    for (i = 1; i <= n; i++) {
        t = arr[i]
        if (length(t) < 3) continue
        if (t !~ /[A-Za-z]/) continue
        if (t ~ /^[.-]+$/) continue
        printf "K\t%s\t%s\t%d\t%d\n", tolower(t), docid, ln, w
    }
}
BEGIN { doc = 0; docid = ""; blk_start = 0; blk_end = 0 }
FNR == 1 {
    flush_block()
    doc++
    docid = sprintf("d%03d", doc)
    rel = FILENAME
    gsub(/\\/, "/", rel)
    if (index(rel, kbroot "/") == 1) rel = substr(rel, length(kbroot) + 2)
    printf "D\t%s\t%s\n", docid, rel
    in_code = 0; blk_start = 0
}
{
    ln = FNR
    line = $0

    # 代码围栏：内部内容不建键，避免符号噪声
    if (line ~ /^[[:space:]]*```/) { in_code = !in_code; if (blk_start > 0) blk_end = ln; next }
    if (in_code) { if (blk_start > 0) blk_end = ln; next }

    # 标题：结束上一块、开新块，权重最高
    if (line ~ /^#{1,6}[[:space:]]/) {
        flush_block()
        lv = 0
        while (substr(line, lv+1, 1) == "#") lv++
        blk_start = ln; blk_end = ln; blk_lv = lv
        blk_title = substr(line, lv+2)
        emit_cjk(blk_title, ln, 5)
        emit_ascii(blk_title, ln, 5)
        next
    }

    if (blk_start > 0) blk_end = ln

    # 空行与引用说明不建键
    if (line ~ /^[[:space:]]*$/) next
    if (line ~ /^>/) { next }

    w = 1
    if (line ~ /^\|/) w = 3            # 表格行：信息密度高
    if (line ~ /[*][*]|`[^`]+`/) w = 2  # 加粗与行内代码：术语命中

    emit_cjk(line, ln, w)
    emit_ascii(line, ln, w)
}
ENDFILE { if (blk_start > 0) { blk_end = FNR; flush_block(); blk_start = 0 } }
' $(cat "$TMP/list") > "$TMP/raw" 2>"$TMP/err"

if [ -s "$TMP/err" ]; then
    echo "FAIL|索引生成异常：$(head -n 1 "$TMP/err")"
    rm -rf "$TMP" >/dev/null 2>&1 || true
    exit 1
fi

# 分流三张表
awk -F'\t' '$1=="D"{sub(/^D\t/,""); print}' "$TMP/raw" > "$OUT/docs.tsv"
awk -F'\t' '$1=="B"{sub(/^B\t/,""); print}' "$TMP/raw" > "$OUT/blocks.tsv"
awk -F'\t' '$1=="K"{print $2"\t"$3"@"$4":"$5}' "$TMP/raw" > "$TMP/keys"

# 叶层：按 key 字节序排序后聚合 postings；单键最多保留 60 条，防热点键撑爆
LC_ALL=C sort -u "$TMP/keys" > "$TMP/keys.sorted"
awk -F'\t' -v page="$PAGE" '
{
    if ($1 != cur) {
        if (cur != "") print_line()
        cur = $1; cnt = 0; buf = ""
    }
    if (cnt < 60) { buf = buf (cnt ? "," : "") $2; cnt++ }
}
function print_line(   ) { printf "%s\t%s\n", cur, buf }
END { if (cur != "") print_line() }
' "$TMP/keys.sorted" > "$TMP/lex.raw"

# 编号叶层并同步生成页目录（每 PAGE 个键一条路由项）
awk -F'\t' -v page="$PAGE" -v pager="$OUTR/pager.tsv" '
{ n++; print n"\t"$1"\t"$2; if ((n-1) % page == 0) printf "%s\t%d\n", $1, n > pager }
END { close(pager) }
' "$TMP/lex.raw" > "$TMP/lex.numbered"

# 去掉行号前缀，得到最终叶表；行号仅供 pager 指向
cut -f2- "$TMP/lex.numbered" > "$OUT/lexicon.tsv"

KEYS=$(wc -l < "$OUT/lexicon.tsv" | tr -d ' ')
PAGES=$(wc -l < "$OUT/pager.tsv" | tr -d ' ')
BLOCKS=$(wc -l < "$OUT/blocks.tsv" | tr -d ' ')
TS=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
{
    printf 'format\t1\n'
    printf 'shards\t%s\n' "$N"
    printf 'keys\t%s\n' "$KEYS"
    printf 'pages\t%s\n' "$PAGES"
    printf 'blocks\t%s\n' "$BLOCKS"
    printf 'page_size\t%s\n' "$PAGE"
    printf 'built_at\t%s\n' "$TS"
} > "$OUT/meta.tsv"

rm -rf "$TMP" >/dev/null 2>&1 || true
echo "OK|分片 $N | 块 $BLOCKS | 键 $KEYS | 页 $PAGES | 输出 $OUT"
