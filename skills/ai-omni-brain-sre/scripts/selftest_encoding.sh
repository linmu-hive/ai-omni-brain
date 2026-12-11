#!/bin/sh
# selftest_encoding.sh — IRON-30/31 B9-ENCODING 夹具（正向 1 + 反向 8 + SKIP 1）
# 用法：sh selftest_encoding.sh
LC_ALL=C.UTF-8
export LC_ALL

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
VALIDATOR="$SCRIPT_DIR/validate_pipeline.sh"
BASE="${TMPDIR:-/tmp}/omni-enc-selftest.$$"
PASS_CNT=0
FAIL_CNT=0

mk() {
    CASE="$BASE/$1"
    PROJ="$CASE/proj"
    ART="$CASE/art/proj"
    mkdir -p "$PROJ/.ai-workflow" "$ART/.ai-workflow" "$CASE/ssot/memory" "$PROJ/scripts"
    printf 'Artifact_Dir: %s\nSlug: proj\nProject_Root: %s\nHash8: deadbeef\nSchema: 1\n' "$ART" "$PROJ" > "$PROJ/.ai-workflow/POINTER.md"
    printf '.ai-workflow/\n' > "$PROJ/.gitignore"
    printf '%s\n' '# demo project' '' 'A clean markdown file, UTF-8, LF, trailing newline.' > "$PROJ/README.md"
    printf '%s\n' '#!/bin/sh' 'echo ok' > "$PROJ/run.sh"
    printf '%s\n' '#!/bin/sh' 'LC_ALL=C.UTF-8' 'export LC_ALL' 'echo ok' > "$PROJ/scripts/build.sh"
    printf '\357\273\277Write-Host "ok"\r\n# ps1 keeps BOM + CRLF\r\n' > "$PROJ/tool.ps1"
}

check() {
    NAME="$1"
    EXPECT="$2"
    OUT=$(AI_OMNI_SSOT="$CASE/ssot" AI_OMNI_ARTIFACT_HOME="$CASE/art" sh "$VALIDATOR" "$PROJ" 2>&1)
    LINE=$(printf '%s\n' "$OUT" | grep 'B9-ENCODING')
    if printf '%s' "$LINE" | grep -q 'FAIL'; then
        ACT=FAIL
    elif printf '%s' "$LINE" | grep -q 'SKIP'; then
        ACT=SKIP
    else
        ACT=PASS
    fi
    if [ "$ACT" = "$EXPECT" ]; then
        PASS_CNT=$((PASS_CNT + 1))
        printf '[OK]   %-32s -> %s\n' "$NAME" "$ACT"
    else
        FAIL_CNT=$((FAIL_CNT + 1))
        printf '[BAD]  %-32s -> 期望%s 实际%s | %s\n' "$NAME" "$EXPECT" "$ACT" "$(printf '%s' "$LINE" | tr -d '\r')"
    fi
}

echo "IRON-30 / B9-ENCODING 夹具"
echo "----------------------------------------"

# t1 正向：全部合规
mk t1
check "干净仓库（UTF-8+LF+BOM）" PASS

# t2 md 混入 CR
mk t2
printf 'crlf line\r\n' >> "$PROJ/README.md"
check "md 含 CRLF" FAIL

# t3 ps1 缺 BOM
mk t3
printf 'Write-Host "no bom"\r\n' > "$PROJ/tool.ps1"
check "ps1 缺 BOM" FAIL

# t4 末尾缺换行
mk t4
printf 'no trailing newline' >> "$PROJ/README.md"
check "末尾缺换行" FAIL

# t5 含 U+FFFD 替换字符
mk t5
printf 'bad \357\277\275 char\n' >> "$PROJ/README.md"
check "含 U+FFFD" FAIL

# t6 含 NUL
mk t6
printf 'nul\000here\n' >> "$PROJ/README.md"
check "含 NUL 字节" FAIL

# t7 非法 UTF-8（GBK 字节冒充 UTF-8）
mk t7
printf '\326\320\316\304\n' >> "$PROJ/README.md"
check "非法 UTF-8（GBK 字节）" FAIL

# t8 ps1 换行混用（BOM 在，但 CRLF 与 LF 并存）
mk t8
printf '\357\273\277Write-Host "a"\r\nWrite-Host "b"\n' > "$PROJ/tool.ps1"
check "ps1 换行混用" FAIL

# t9 IRON-31：scripts 下的 sh 缺输出编码声明
mk t9
printf '%s\n' '#!/bin/sh' 'echo no-decl' > "$PROJ/scripts/run.sh"
check "脚本缺编码声明（IRON-31）" FAIL

# t10 非交付目录 → SKIP（用空目录，避免依赖删除操作）
mk t10
PROJ="$CASE/empty-dir"
mkdir -p "$PROJ"
check "非交付目录（无 POINTER/README）" SKIP

echo "----------------------------------------"
echo "通过 $PASS_CNT / 失败 $FAIL_CNT"
rm -rf "$BASE"
[ "$FAIL_CNT" -eq 0 ]
