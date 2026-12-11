#!/bin/sh
# selftest_memory.sh — 项目记忆体系夹具（IRON-36 / R29，14 例）
# 用法：sh scripts/selftest_memory.sh
LC_ALL=C.UTF-8
export LC_ALL

SD=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$SD/.." && pwd)
SYNC="$SD/pm_sync.sh"
QUERY="$SD/pm_query.sh"
BASE="${TMPDIR:-/tmp}/omni-mem-selftest.$$"
M="$BASE/mem"
PASS=0; FAIL=0

mkdir -p "$BASE"
trap 'rm -rf "$BASE" >/dev/null 2>&1 || true' EXIT INT TERM

chk() {
    NAME="$1"; EXPECT="$2"; shift 2
    OUT=$("$@" 2>&1)
    if printf '%s' "$OUT" | tail -n 1 | grep -q "$EXPECT"; then
        PASS=$((PASS + 1)); printf '[OK]   %s\n' "$NAME"
    else
        FAIL=$((FAIL + 1)); printf '[FAIL] %s（期望末行含 %s，实际：%s）\n' "$NAME" "$EXPECT" "$(printf '%s' "$OUT" | tail -n 1)"
    fi
}
neg() {
    NAME="$1"; EXPECT="$2"; shift 2
    OUT=$("$@" 2>&1)
    if printf '%s' "$OUT" | grep -q "$EXPECT"; then
        PASS=$((PASS + 1)); printf '[OK]   %s\n' "$NAME"
    else
        FAIL=$((FAIL + 1)); printf '[FAIL] %s（期望含 %s）\n' "$NAME" "$EXPECT"
    fi
}

# t1 初始化
chk 't1 初始化五类文件' 'MEMORY_INIT_OK' sh "$SYNC" --init "$M" a1b2c3d4
# t2 初始检查
chk 't2 初始 --check 无漂移' 'MEMORY_OK' sh "$SYNC" --check "$M"
# t3 四步同步（qa 域，QA-18 场景）
chk 't3 同步 domain=qa 事实' 'MEMORY_SYNC_OK' sh "$SYNC" "$M" qa src/order/service.ts 订单查询改走主键索引 ANCH-0001
# t4 同步后检查
chk 't4 同步后 --check 零漂移' 'MEMORY_OK' sh "$SYNC" --check "$M"
# t5 查询命中行区间
neg 't5 查询返回 路径:起行-止行' 'domains/qa.md:[0-9]*-[0-9]*' sh "$QUERY" "$M" '订单查询' -n 3
# t6 未命中
neg 't6 未命中报 EMPTY' 'EMPTY' sh "$QUERY" "$M" '不存在的量子术语' -n 3
# t7 预算拦截
neg 't7 -n 5 判 MEMORY_BUDGET_FAIL' 'MEMORY_BUDGET_FAIL' sh "$QUERY" "$M" '测试' -n 5
# t8 非法域
neg 't8 非法域名拒绝' '非法域名' sh "$SYNC" "$M" ghost x.ts f E-1
# t9 fact 含空格拒绝
neg 't9 fact 空格拒绝' 'fact 禁含空格' sh "$SYNC" "$M" qa x.ts '有 空格' E-2

# t10 篡改域片但不同步 → 指纹漂移
printf -- '- 手工塞入未同步事实\n' >> "$M/domains/qa.md"
neg 't10 域片被改未同步判漂移' 'MEMORY_DRIFT' sh "$SYNC" --check "$M"
# 恢复：走一次正规同步把指纹拉回一致（追加式，不改历史行）
sh "$SYNC" "$M" qa src/order/service.ts 补同步修复 ANCH-0002 >/dev/null 2>&1
chk 't11 补同步后自愈' 'MEMORY_OK' sh "$SYNC" --check "$M"

# t12 Seq 不一致
sed 's/^Seq\t[0-9]*/Seq\t999/' "$M/META.tsv" > "$M/META.tmp" && mv -f "$M/META.tmp" "$M/META.tsv"
neg 't12 META.Seq 篡改判漂移' 'Seq 不一致' sh "$SYNC" --check "$M"
sh "$SYNC" --init "$M" a1b2c3d4 >/dev/null 2>&1

# t13 预算：域片超 8KB
i=0; while [ "$i" -lt 300 ]; do printf -- '- 冗余行 %s 用于触发体积预算判定\n' "$i" >> "$M/domains/product.md"; i=$((i + 1)); done
neg 't13 域片超 8KB 判 FAIL' '超 8KB' sh "$SYNC" --check "$M"
mv -f "$M/domains/product.md" "$M/domains/product.md.bak"
sh "$SYNC" --init "$M" a1b2c3d4 >/dev/null 2>&1

# t14 缺五类文件之一（用 mv 而非 rm，避免触发安全删除钩子）
mv -f "$M/CHANGELOG.md" "$M/CHANGELOG.md.hidden"
neg 't14 缺 CHANGELOG 判漂移' '缺五类文件之一' sh "$SYNC" --check "$M"
mv -f "$M/CHANGELOG.md.hidden" "$M/CHANGELOG.md"

# t15/t16 两份包的域隔离（用临时包根，不污染仓库）
for PKG in product qa; do
    P="$BASE/pkg_$PKG"
    mkdir -p "$P/memory/domains" "$P/scripts"
    cp -f "$REPO/templates/memory/check_memory.sh" "$P/scripts/check_memory.sh"
    cp -f "$REPO/packages/$PKG/memory/DOMAINS.txt" "$P/memory/DOMAINS.txt" 2>/dev/null || cp -f "$REPO/templates/memory/DOMAINS_$PKG.txt" "$P/memory/DOMAINS.txt"
    cp -f "$REPO/packages/$PKG/memory/domains/"*.md "$P/memory/domains/" 2>/dev/null
    cp -f "$REPO/templates/memory/PROJECT_MEMORY.tpl.md" "$P/memory/PROJECT_MEMORY.md"
    chk "t15-$PKG 包域隔离 DOMAIN_OK" 'DOMAIN_OK' sh "$P/scripts/check_memory.sh" "$P"
done

# t17 越界域文件判违规
P="$BASE/pkg_product"
cp -f "$REPO/templates/memory/domains/qa.md" "$P/memory/domains/qa.md"
neg 't17 包内出现禁止域判违规' 'DOMAIN_VIOLATION' sh "$P/scripts/check_memory.sh" "$P"

# t18 输出编码零乱码（ICONV 校验全部输出字节）
OUT=$(sh "$SYNC" --check "$M" 2>&1; sh "$QUERY" "$M" '订单' -n 3 2>&1)
if printf '%s' "$OUT" | iconv -f UTF-8 -t UTF-8 >/dev/null 2>&1; then
    PASS=$((PASS + 1)); printf '[OK]   t18 输出 UTF-8 无乱码\n'
else
    FAIL=$((FAIL + 1)); printf '[FAIL] t18 输出编码异常\n'
fi

printf '%s\n' '------------------------------------------------------------------'
printf '记忆夹具：通过 %d | 失败 %d | 共 %d\n' "$PASS" "$FAIL" "$((PASS + FAIL))"
[ "$FAIL" -eq 0 ] && { printf 'MEMORY_SELFTEST_PASS\n'; exit 0; }
printf 'MEMORY_SELFTEST_FAIL\n'
exit 1
