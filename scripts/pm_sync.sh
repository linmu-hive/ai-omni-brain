#!/bin/sh
# ============================================================================
# 项目记忆同步闭环与漂移检查（IRON-36 / R29，POSIX sh 零依赖）
#
# 用法：
#   sh scripts/pm_sync.sh --init   <MEM_DIR> <hash8>
#   sh scripts/pm_sync.sh          <MEM_DIR> <domain> <file> <fact> <evidence>
#   sh scripts/pm_sync.sh --check  <MEM_DIR>
#
# 退出码：0 = MEMORY_OK / MEMORY_SYNC_OK / MEMORY_INIT_OK；1 = MEMORY_DRIFT / MEMORY_BUDGET_FAIL；2 = 参数或文件错误
# 纪律：四步闭环缺一即漂移；CHANGELOG 追加式禁改历史行；Seq 与 SYNC_BUS 同源。
# ============================================================================

LC_ALL=C.UTF-8
export LC_ALL

DOMAINS='core product qa ui-design ui-test ops'
IDX_LIMIT=3
SIZE_LIMIT=8192

hash256() {
    if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
    else cksum "$1" | awk '{print $1}'; fi
}
meta_get() { awk -F'\t' -v k="$2" '$1==k {print $2; exit}' "$1" 2>/dev/null; }
now_s() { date -u +%s; }

# 受管内容指纹：CHANGELOG + 全部域片（域片被改却没同步 → 指纹变化即漂移）
fingerprint() {
    FPDIR="$1"
    { cat "$FPDIR/CHANGELOG.md"; for f in "$FPDIR"/domains/*.md; do [ -f "$f" ] && cat "$f"; done; } \
        | sha256sum 2>/dev/null | cut -c1-16
}

# 重建 INDEX.tsv：中文 bigram + 英文词，按 ## 分块，同一 key+domain 只留最高 seq 块
rebuild_index() {
    RIDIR="$1"; RISEQ="$2"
    RIOUT="$RIDIR/INDEX.tsv"
    RIDR=$(printf '%s' "$RIDIR" | tr '\\' '/')
    RITMP="${TMPDIR:-/tmp}/pm-idx.$$"
    mkdir -p "$RITMP"
    awk -v dr="$RIDR" -v seq="$RISEQ" '
function emit_cjk(s, ln,    i, L, a, b) {
    L = length(s)
    for (i = 1; i < L; i++) {
        a = substr(s, i, 1); b = substr(s, i+1, 1)
        if (a ~ /[ -~]/ || b ~ /[ -~]/) continue
        if (a ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』]/) continue
        if (b ~ /[，。、；：？！“”‘’（）《》【】…—·「」『』]/) continue
        printf "K\t%s%s\t%s\t%d\t%d\n", a, b, dom, ln, blk_start
    }
}
function emit_ascii(s, ln,    n, arr, i, t) {
    n = split(s, arr, /[^A-Za-z0-9_.-]+/)
    for (i = 1; i <= n; i++) {
        t = arr[i]
        if (length(t) < 3 || t !~ /[A-Za-z]/) continue
        printf "K\t%s\t%s\t%d\t%d\n", tolower(t), dom, ln, blk_start
    }
}
FNR == 1 {
    dom = FILENAME; gsub(/\\/, "/", dom)
    sub(/.*\/domains\//, "", dom); sub(/\.md$/, "", dom)
    rel = "domains/" dom ".md"
    blk_start = 1; in_code = 0
}
{
    line = $0
    if (line ~ /^[[:space:]]*```/) { in_code = !in_code; next }
    if (in_code) next
    if (line ~ /^#{2}[[:space:]]/) { blk_start = FNR; emit_cjk(line, FNR); emit_ascii(line, FNR); next }
    if (line ~ /^[[:space:]]*$/ || line ~ /^>/) next
    emit_cjk(line, FNR); emit_ascii(line, FNR)
}
' "$RIDIR"/domains/*.md > "$RITMP/raw" 2>"$RITMP/err"

    if [ -s "$RITMP/err" ]; then
        printf '[ERROR] 索引生成异常: %s\n' "$(head -n 1 "$RITMP/err")"
        rm -rf "$RITMP" >/dev/null 2>&1 || true
        return 1
    fi
    awk -F'\t' -v seqv="$RISEQ" '
        { k = $2 SUBSEP $3; ln = $4 + 0; bs = $5 + 0
          if (!(k in best) || ln > best[k]) { best[k] = ln; bs_of[k] = bs; end_of[k] = ln }
        }
        END { for (k in best) { split(k, p, SUBSEP)
              printf "%s\t%s\tdomains/%s.md:%d-%d\t%d\n", p[1], p[2], p[2], bs_of[k], end_of[k], seqv }
        }
    ' "$RITMP/raw" | sort > "$RIOUT"
    rm -rf "$RITMP" >/dev/null 2>&1 || true
}

check_budget() {
    CBDIR="$1"; CBERR=0
    for f in "$CBDIR/PROJECT_MEMORY.md" "$CBDIR"/domains/*.md; do
        [ -f "$f" ] || continue
        sz=$(wc -c < "$f" | tr -d ' ')
        [ "$sz" -le "$SIZE_LIMIT" ] || { printf '[FAIL] 超 8KB: %s (%sB)\n' "$f" "$sz"; CBERR=$((CBERR + 1)); }
    done
    return "$CBERR"
}

# ---------------------------------------------------------------- --init
if [ "${1:-}" = "--init" ]; then
    D="$2"; HASH="${3:-unknown}"
    [ -n "$D" ] || { printf '[ERROR] 用法: pm_sync.sh --init <MEM_DIR> <hash8>\n'; exit 2; }
    mkdir -p "$D/domains" || exit 2
    T=$(now_s)
    {
        printf '# Project Memory %s\n' "$HASH"
        printf -- '- **Project**: %s | **Mode**: 0-TO-1 | **Stack**: 待定\n' "$HASH"
        printf -- '- **Hash8**: `%s` | **Seq**: `0` | **Updated_At**: `%s`\n' "$HASH" "$T"
        printf -- '- **Domains**: `core,product,ui-design,qa,ui-test,ops`\n'
        printf -- '- **Entry**: 待登记 | **Contract**: 待登记\n'
        printf -- '- **Conventions**: 枚举 / DTO / GET+POST / 逻辑删除\n'
        printf -- '- **Recent**: seq=0 domain=core fact=初始化\n'
        printf -- '- **Load_Budget**: 入口 8KB / 域片 3x8KB / 总量 24KB\n'
    } > "$D/PROJECT_MEMORY.md"
    printf '# Changelog（追加式，禁改历史行）\nseq=0 domain=core file=NONE fact=初始化 evidence=INIT supersedes=NONE\n' > "$D/CHANGELOG.md"
    for d in $DOMAINS; do
        f="$D/domains/$d.md"
        [ -f "$f" ] || {
            printf '# 域记忆：%s\n\n## 事实\n（每条带 #<锚点>）\n\n## 决策\n（D-<序号>：依据 / 结论 / 生效 seq）\n\n## 变更锚点\n' "$d" > "$f"
        }
    done
    FP=$(fingerprint "$D")
    {
        printf 'Seq\t0\n'; printf 'Updated_At\t%s\n' "$T"
        printf 'Fingerprint\t%s\n' "$FP"; printf 'Domain_Count\t6\n'
    } > "$D/META.tsv"
    rebuild_index "$D" 0 || exit 1
    printf 'MEMORY_INIT_OK seq=0 domains=6\n'
    exit 0
fi

# ---------------------------------------------------------------- --check
if [ "${1:-}" = "--check" ]; then
    D="$2"
    [ -n "$D" ] || { printf '[ERROR] 用法: pm_sync.sh --check <MEM_DIR>\n'; exit 2; }
    ERR=0
    for f in PROJECT_MEMORY.md CHANGELOG.md INDEX.tsv META.tsv; do
        [ -f "$D/$f" ] || { printf '[FAIL] 缺五类文件之一: %s\n' "$f"; ERR=$((ERR + 1)); }
    done
    [ -d "$D/domains" ] || { printf '[FAIL] 缺 domains/ 目录\n'; ERR=$((ERR + 1)); }
    if [ "$ERR" -gt 0 ]; then printf 'MEMORY_DRIFT（%d 项异常）\n' "$ERR"; exit 1; fi

    CSEQ=$(awk -F' ' '/^seq=/{ split($1,a,"="); if(a[2]+0>max) max=a[2]+0 } END{print max+0}' "$D/CHANGELOG.md")
    ISEQ=$(awk -F'\t' '$4+0>m{m=$4+0} END{print m+0}' "$D/INDEX.tsv")
    MSEQ=$(meta_get "$D/META.tsv" Seq)
    MFP=$(meta_get "$D/META.tsv" Fingerprint)
    [ "$CSEQ" = "$ISEQ" ] && [ "$CSEQ" = "$MSEQ" ] \
        || { printf '[FAIL] Seq 不一致: CHANGELOG=%s INDEX=%s META=%s\n' "$CSEQ" "$ISEQ" "$MSEQ"; ERR=$((ERR + 1)); }

    FP=$(fingerprint "$D")
    [ "$FP" = "$MFP" ] || { printf '[FAIL] 指纹漂移: 域片/CHANGELOG 已改但未走四步闭环（META=%s 实算=%s）\n' "$MFP" "$FP"; ERR=$((ERR + 1)); }

    # --check 零写入：在临时副本上重建索引再比对
    TMPD="${TMPDIR:-/tmp}/pm-check.$$"
    mkdir -p "$TMPD/domains"
    cp -f "$D"/domains/*.md "$TMPD/domains/" 2>/dev/null
    cp -f "$D/CHANGELOG.md" "$TMPD/" 2>/dev/null
    rebuild_index "$TMPD" "${MSEQ:-0}" >/dev/null 2>&1
    if ! cmp -s "$TMPD/INDEX.tsv" "$D/INDEX.tsv"; then printf '[FAIL] INDEX 过期（域片已变，须重建）\n'; ERR=$((ERR + 1)); fi
    rm -rf "$TMPD" >/dev/null 2>&1 || true

    check_budget "$D" || ERR=$((ERR + 1))
    printf '%s\n' '------------------------------------------------------------------'
    if [ "$ERR" -eq 0 ]; then printf 'MEMORY_OK（seq=%s，五类齐全，预算达标）\n' "$MSEQ"; exit 0; fi
    printf 'MEMORY_DRIFT（%d 项异常，禁带漂移改文件）\n' "$ERR"
    exit 1
fi

# ---------------------------------------------------------------- 四步同步
D="$1"; DOM="$2"; FILE="$3"; FACT="$4"; EVID="$5"
[ -n "$D" ] && [ -n "$DOM" ] && [ -n "$FILE" ] && [ -n "$FACT" ] && [ -n "$EVID" ] \
    || { printf '[ERROR] 用法: pm_sync.sh <MEM_DIR> <domain> <file> <fact> <evidence>\n'; exit 2; }
case " $DOMAINS " in *" $DOM "*) ;; *) printf '[ERROR] 非法域名 %s（只允许 %s）\n' "$DOM" "$DOMAINS"; exit 2;; esac
case "$FACT" in *' '*) printf '[ERROR] fact 禁含空格，用下划线或连字符（六字段解析）\n'; exit 2;; esac
case "$EVID" in *' '*) printf '[ERROR] evidence 禁含空格\n'; exit 2;; esac
for f in PROJECT_MEMORY.md CHANGELOG.md INDEX.tsv META.tsv; do
    [ -f "$D/$f" ] || { printf '[ERROR] 记忆未初始化: 缺 %s（先跑 --init）\n' "$f"; exit 2; }
done
[ -f "$D/domains/$DOM.md" ] || { printf '[ERROR] 缺域片: %s\n' "$DOM"; exit 2; }

OLD=$(meta_get "$D/META.tsv" Seq)
BUS="$HOME/.ai-omni-brain/memory/SYNC_BUS.md"
BSEQ=0
if [ -f "$BUS" ]; then BSEQ=$(awk -F'[`]' '/Seq/{print $2; exit}' "$BUS" 2>/dev/null); fi
case "${BSEQ:-0}" in ''|*[!0-9]*) BSEQ=0;; esac
NEW=$((OLD + 1)); [ "$BSEQ" -ge "$NEW" ] && NEW=$((BSEQ + 1))

# 步骤 1 追加 CHANGELOG
printf 'seq=%s domain=%s file=%s fact=%s evidence=%s supersedes=NONE\n' "$NEW" "$DOM" "$FILE" "$FACT" "$EVID" >> "$D/CHANGELOG.md"
# 步骤 2 追加域片锚点（不改历史行）
printf -- '- #%s seq=%s file=%s fact=%s\n' "$EVID" "$NEW" "$FILE" "$FACT" >> "$D/domains/$DOM.md"
# 步骤 3 重建 INDEX
rebuild_index "$D" "$NEW" || exit 1
# 步骤 4 更新 META
FP=$(fingerprint "$D"); T=$(now_s)
{
    printf 'Seq\t%s\n' "$NEW"; printf 'Updated_At\t%s\n' "$T"
    printf 'Fingerprint\t%s\n' "$FP"; printf 'Domain_Count\t6\n'
} > "$D/META.tsv"
# 入口 Recent 行同步（禁整库注入，只改一行）
awk -v s="$NEW" -v d="$DOM" -v f="$FACT" '
    /^- \*\*Recent\*\*/ { printf "- **Recent**: seq=%s domain=%s fact=%s\n", s, d, f; next }
    { print }
' "$D/PROJECT_MEMORY.md" > "$D/PROJECT_MEMORY.md.tmp" && mv -f "$D/PROJECT_MEMORY.md.tmp" "$D/PROJECT_MEMORY.md"

if ! check_budget "$D"; then printf 'MEMORY_BUDGET_FAIL（域片超 8KB，收窄后重跑）\n'; exit 1; fi
printf 'MEMORY_SYNC_OK seq=%s domain=%s evidence=%s\n' "$NEW" "$DOM" "$EVID"
exit 0
