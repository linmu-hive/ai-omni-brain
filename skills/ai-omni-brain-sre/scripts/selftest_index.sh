#!/bin/sh
# selftest_index.sh — R24 索引夹具（正向 1 + 反向 4 + 边界 2）
# 用法：sh selftest_index.sh
set -u
LC_ALL=C.UTF-8
export LC_ALL

SD=$(cd "$(dirname "$0")" && pwd)
BUILD="$SD/kb_index_build.sh"
QUERY="$SD/kb_query.sh"
BASE="${TMPDIR:-/tmp}/kb-idx-selftest.$$"
PASS_CNT=0
FAIL_CNT=0

ok()   { PASS_CNT=$((PASS_CNT+1)); printf '[OK]   %-32s -> %s\n' "$1" "$2"; }
bad()  { FAIL_CNT=$((FAIL_CNT+1)); printf '[BAD]  %-32s -> 期望%s 实际%s | %s\n' "$1" "$2" "$3" "$4"; }

# 造一个三片迷你知识库，术语互不重叠，便于断言首位命中
make_kb() {
    CASE="$BASE/$1"
    KB="$CASE/kb"
    mkdir -p "$KB/common" "$KB/stacks"
    cat > "$KB/stacks/del.md" <<'EOF'
# 删除规范

## 一、逻辑删除

逻辑删除用 deleted 标记，唯一索引必须带删除位，否则多条已删记录冲突。
EOF
    cat > "$KB/common/mask.md" <<'EOF'
# 脱敏规范

## 一、手机号脱敏

手机号保留前三位后四位，日志中禁止出现完整号码。
EOF
    cat > "$KB/common/idem.md" <<'EOF'
# 幂等规范

## 一、幂等键

写接口要求幂等键，重复提交返回同一结果。
EOF
}

echo "R24 索引夹具"
echo "----------------------------------------"

# t1 正向：三片建索引成功
make_kb t1
OUT=$(sh "$BUILD" "$KB" 2>&1)
case "$OUT" in
    OK*3*) ok "三片建索引" "$(printf '%s' "$OUT" | sed 's/|.*分片/分片/; s/ |.*//')" ;;
    *)     bad "三片建索引" "OK" "其他" "$OUT" ;;
esac

# t2 正向：查询命中正确分片与章节
LINE=$(KB_ROOT="$KB" sh "$QUERY" -n 1 "逻辑删除" 2>&1 | head -n 1)
case "$LINE" in
    *stacks/del.md:3-5*) ok "查询命中正确章节" "del.md:3-5" ;;
    *)                  bad "查询命中正确章节" "del.md:3-5" "其他" "$LINE" ;;
esac

# t3 反向：未命中返回 EMPTY 且退出码 3
OUT=$(KB_ROOT="$KB" sh "$QUERY" "量子纠缠" 2>&1); RC=$?
case "$OUT" in
    EMPTY*) [ "$RC" -eq 3 ] && ok "未命中返回 EMPTY" "rc=3" || bad "未命中返回 EMPTY" "rc=3" "rc=$RC" "$OUT" ;;
    *)      bad "未命中返回 EMPTY" "EMPTY|" "其他" "$OUT" ;;
esac

# t4 反向：词条被高频词压制时仍正确排序（同块只计一次权重）
L1=$(KB_ROOT="$KB" sh "$QUERY" -n 1 "脱敏" 2>&1 | head -n 1)
case "$L1" in
    *mask.md*) ok "高频词不压关键术语" "mask.md" ;;
    *)         bad "高频词不压关键术语" "mask.md" "其他" "$L1" ;;
esac

# t5 反向：叶层键必须物理有序
if LC_ALL=C cut -f1 "$KB/index/lexicon.tsv" | LC_ALL=C sort -c 2>/dev/null; then
    ok "叶层键有序" "有序"
else
    bad "叶层键有序" "有序" "乱序" ""
fi

# t6 边界：页目录行数 = ceil(键数/页大小)
KEYS=$(awk 'END{print NR}' "$KB/index/lexicon.tsv" 2>/dev/null || echo 0)
PS=$(awk -F'\t' '$1=="page_size"{print $2}' "$KB/index/meta.tsv" 2>/dev/null)
PS=${PS:-0}
PAGES=$(awk 'END{print NR}' "$KB/index/pager.tsv" 2>/dev/null || echo 0)
if [ "$PS" -gt 0 ]; then
    WANT=$(( (KEYS + PS - 1) / PS ))
    if [ "$PAGES" -eq "$WANT" ]; then ok "页目录行数守恒" "$WANT"; else bad "页目录行数守恒" "$WANT" "$PAGES" ""; fi
else
    bad "页目录行数守恒" "page_size>0" "缺失" "meta.tsv 未读到 page_size"
fi

# t7 边界：新增分片未重建 → meta 分片数与实际不符（过期可检出）
cat > "$KB/common/new.md" <<'EOF'
# 新增规范

## 一、新增章节

新增分片后必须重建索引，否则检索会漏掉本片内容。
EOF
NFILE=$(find "$KB" -type f -name '*.md' ! -path "$KB/index/*" | wc -l | tr -d ' ')
NMETA=$(awk -F'\t' '$1=="shards"{print $2}' "$KB/index/meta.tsv")
[ "$NFILE" -ne "$NMETA" ] && ok "过期索引可检出" "$NFILE vs $NMETA" || bad "过期索引可检出" "不相等" "相等" ""

# t8 反向：空目录构建应失败
EMPTY="$CASE/empty"; mkdir -p "$EMPTY"
OUT=$(sh "$BUILD" "$EMPTY" 2>&1)
case "$OUT" in
    FAIL*) ok "空库构建失败" "FAIL" ;;
    *)     bad "空库构建失败" "FAIL" "其他" "$OUT" ;;
esac

echo "----------------------------------------"
echo "通过 $PASS_CNT / 失败 $FAIL_CNT"
rm -rf "$BASE" 2>/dev/null || echo "夹具目录: $BASE （环境限制未能自动清理）"
[ "$FAIL_CNT" -eq 0 ]
