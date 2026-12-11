#!/bin/sh
# ============================================================================
# ai-omni-brain 执行可追溯性与分支落地合规校验器（POSIX Shell 零依赖版）
#
# 适用：macOS / Linux / Git Bash / WSL 等任何自带 sh + awk + grep + find 的环境。
# 不依赖 Python、不依赖 Node、不依赖 PowerShell，无需安装任何运行时。
# 判定逻辑与 validate_pipeline.ps1 逐分支等价。
#
# 用法：
#   sh validate_pipeline.sh <项目根路径>
#
# 退出码：0 = 当前分支无 FAIL；1 = 存在不合规项，禁止跃迁；2 = 参数/路径错误
# 判定依据：references/execution-traceability.md 的分支-结构-判定矩阵
# ============================================================================

ROOT_ARG="$1"
if [ -z "$ROOT_ARG" ]; then
    echo "[ERROR] 用法: sh validate_pipeline.sh <项目根路径>"
    exit 2
fi
if [ ! -d "$ROOT_ARG" ]; then
    echo "[ERROR] 路径不存在或非目录: $ROOT_ARG"
    exit 2
fi
ROOT=$(cd "$ROOT_ARG" && pwd)
# 路径规范化：与 PowerShell 版一致（Windows 下取 D:/ 形式），保证两引擎算出同一 hash
ROOT_NORM="$ROOT"
if command -v cygpath >/dev/null 2>&1; then
    ROOT_NORM=$(cygpath -m "$ROOT" 2>/dev/null || echo "$ROOT")
fi
SSOT="$HOME/.ai-omni-brain"
ART_HOME="${AI_OMNI_ARTIFACT_HOME:-$SSOT/artifacts}"
BAR="=================================================================="
DASH="------------------------------------------------------------------"

# ---------- 基础工具 ----------
readf() {
    [ -f "$1" ] && cat "$1" 2>/dev/null || true
}

has() {
    [ -f "$1" ] && grep -q -F -- "$2" "$1" 2>/dev/null
}

re() {
    [ -f "$1" ] && grep -qE -- "$2" "$1" 2>/dev/null
}

# ---------- 项目名与外置产物目录解析（IRON-17）----------
BASE_NAME=$(basename "$ROOT")
POINTER="$ROOT/.ai-workflow/POINTER.md"
ART_DIR=""
ART_SRC="未解析"
if [ -f "$POINTER" ]; then
    ART_DIR=$(sed -n 's/^[[:space:]]*Artifact_Dir[[:space:]]*:[[:space:]]*//p' "$POINTER" 2>/dev/null | head -n 1 | sed 's/[[:space:]]*$//')
    [ -n "$ART_DIR" ] && ART_SRC="POINTER"
fi
if { [ -z "$ART_DIR" ] || [ ! -d "$ART_DIR" ]; } && [ -d "$ART_HOME" ]; then
    for d in "$ART_HOME"/*-"$BASE_NAME" "$ART_HOME"/*-"$(echo "$BASE_NAME" | tr 'A-Z' 'a-z')"; do
        if [ -d "$d" ]; then ART_DIR="$d"; ART_SRC="扫描产物根"; break; fi
    done
fi
[ ! -d "$ART_DIR" ] && ART_DIR=""
if [ -z "$ART_DIR" ] && [ -d "$ROOT/.ai-workflow" ]; then
    ART_SRC="项目内(legacy)"
fi

# ---------- 产物定位：外置优先，项目内仅作 legacy 兜底 ----------
find_artifact() {
    for base in "$ART_DIR" "$ART_DIR/docs" "$ROOT/.ai-workflow/artifacts" "$ROOT"; do
        if [ -n "$base" ] && [ -f "$base/$1" ]; then echo "$base/$1"; return; fi
    done
    echo ""
}

artifact_in_project() {
    [ -f "$ROOT/$1" ] || [ -f "$ROOT/.ai-workflow/$1" ] || [ -f "$ROOT/.ai-workflow/artifacts/$1" ]
}

# ---------- 解析 CONTEXT_BUS ----------
CB=""
if [ -n "$ART_DIR" ] && [ -f "$ART_DIR/.ai-workflow/CONTEXT_BUS.md" ]; then
    CB="$ART_DIR/.ai-workflow/CONTEXT_BUS.md"
elif [ -f "$ROOT/.ai-workflow/CONTEXT_BUS.md" ]; then
    CB="$ROOT/.ai-workflow/CONTEXT_BUS.md"
fi
STATE="UNPROFILED"; TASK="NONE"; ACTOR="NONE"; MODIFIED="NONE"; BLOCKING="NONE"; NOTIFY="NONE"
CB_EXISTS="缺失"
if [ -f "$CB" ]; then
    CB_EXISTS="存在"
    STATE=$(sed -n 's/.*Current_State[^`]*`\([A-Z_][A-Z_]*\)`.*/\1/p' "$CB" 2>/dev/null | head -n 1)
    [ -z "$STATE" ] && STATE="UNPROFILED"
    TASK=$(sed -n 's/.*Active_Task_ID[^`]*`\([A-Za-z0-9_-]*\)`.*/\1/p' "$CB" 2>/dev/null | head -n 1)
    [ -z "$TASK" ] && TASK="NONE"
    ACTOR=$(sed -n 's/.*Last_Actor[^`]*`\([A-Za-z0-9_-]*\)`.*/\1/p' "$CB" 2>/dev/null | head -n 1)
    [ -z "$ACTOR" ] && ACTOR="NONE"
    MODIFIED=$(sed -n 's/.*Modified_Files[^`]*`\([^`]*\)`.*/\1/p' "$CB" 2>/dev/null | head -n 1)
    [ -z "$MODIFIED" ] && MODIFIED="NONE"
    BLOCKING=$(sed -n 's/.*Blocking_Issues[^`]*`\([^`]*\)`.*/\1/p' "$CB" 2>/dev/null | head -n 1)
    if [ -z "$BLOCKING" ]; then
        BLOCKING=$(sed -n 's/.*Blocking_Issues[^:]*:[ \t]*\(.*\)$/\1/p' "$CB" 2>/dev/null | head -n 1 | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    fi
    [ -z "$BLOCKING" ] && BLOCKING="NONE"
    NOTIFY=$(sed -n 's/.*Notify[^`]*`\([^`]*\)`.*/\1/p' "$CB" 2>/dev/null | head -n 1)
    [ -z "$NOTIFY" ] && NOTIFY="NONE"
fi

# ---------- 解析 TRACE ----------
if [ -n "$ART_DIR" ] && [ -f "$ART_DIR/.ai-workflow/TRACE.md" ]; then
    TRACE="$ART_DIR/.ai-workflow/TRACE.md"
else
    TRACE="$ROOT/.ai-workflow/TRACE.md"
fi
TRACE_ROWS=0
LAST_FROM=""; LAST_TO=""; LAST_GATE=""
if [ -f "$TRACE" ]; then
    TRACE_ROWS=$(awk -F'|' 'NF>=7 && $1 ~ /^[[:space:]]*[0-9]+[[:space:]]*$/ {n++} END{print n+0}' "$TRACE")
    LAST_LINE=$(awk -F'|' 'NF>=7 && $1 ~ /^[[:space:]]*[0-9]+[[:space:]]*$/ {l=$0} END{if(l!="")print l}' "$TRACE")
    if [ -n "$LAST_LINE" ]; then
        LAST_FROM=$(echo "$LAST_LINE" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/,"",$3); print $3}')
        LAST_TO=$(echo "$LAST_LINE" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/,"",$4); print $4}')
        LAST_GATE=$(echo "$LAST_LINE" | awk -F'|' '{gsub(/^[[:space:]]+|[[:space:]]+$/,"",$7); print $7}')
    fi
fi

trace_count() {
    [ -f "$TRACE" ] || { echo 0; return; }
    awk -F'|' -v cond="$1" 'NF>=7 { f=$3; t=$4; g=$7;
        gsub(/^[[:space:]]+|[[:space:]]+$/,"",f);
        gsub(/^[[:space:]]+|[[:space:]]+$/,"",t);
        gsub(/^[[:space:]]+|[[:space:]]+$/,"",g);
        if (cond=="cr_pass"  && f=="IN_CR" && g=="PASS") n++;
        if (cond=="cr_rej"   && t=="CR_REJECTED") n++;
        if (cond=="qa_pass"  && f=="IN_QA" && g=="PASS") n++;
        if (cond=="qa_rej"   && t=="QA_REJECTED") n++;
        if (cond=="done"     && t=="DONE") n++;
    } END{print n+0}' "$TRACE"
}

qa_rework_after_reject() {
    [ -f "$TRACE" ] || { echo 0; return; }
    awk -F'|' 'NF>=7 && $1 ~ /^[[:space:]]*[0-9]+[[:space:]]*$/ {
        seq=$1; f=$3; t=$4;
        gsub(/[[:space:]]/,"",seq); gsub(/^[[:space:]]+|[[:space:]]+$/,"",f); gsub(/^[[:space:]]+|[[:space:]]+$/,"",t);
        rows[++n]=seq; froms[n]=f; tos[n]=t;
    } END {
        lastrej=0;
        for(i=1;i<=n;i++) if(tos[i]=="QA_REJECTED") lastrej=rows[i];
        if(lastrej==0) { print "NONE"; exit }
        hit=0;
        for(i=1;i<=n;i++) if(rows[i]+0 > lastrej+0 && froms[i]=="IN_CR") hit=1;
        print hit;
    }' "$TRACE"
}

# ---------- 微档案定位与校验 ----------
short_hash() {
    if command -v sha256sum >/dev/null 2>&1; then
        printf '%s' "$1" | sha256sum | cut -c1-8
    elif command -v shasum >/dev/null 2>&1; then
        printf '%s' "$1" | shasum -a 256 | cut -c1-8
    else
        printf '%s' "$1" | cksum | tr -d ' ' | cut -c1-8
    fi
}

H8=$(short_hash "$ROOT_NORM")
EXPECTED_PROFILE="$H8-$BASE_NAME.md"
PROFILE_PATH=""
PROFILE_HAS_OK=0
if [ -d "$SSOT/memory" ]; then
    CAND=$(ls "$SSOT/memory" 2>/dev/null | grep -F -- "-$BASE_NAME.md" | head -n 1)
    if [ -n "$CAND" ]; then
        PROFILE_PATH="$SSOT/memory/$CAND"
        [ "$CAND" = "$EXPECTED_PROFILE" ] && PROFILE_HAS_OK=1
    fi
fi

MOD_HAS_CODE=0
if [ "$MODIFIED" != "NONE" ] && [ -n "$MODIFIED" ]; then
    case "$MODIFIED" in
        *.java*|*.ts*|*.go*|*.py*) MOD_HAS_CODE=1 ;;
    esac
fi

# ---------- 分支判定 ----------
judge_b0() {
    if [ -z "$PROFILE_PATH" ]; then echo "MISSING|微档案不存在"; return; fi
    missing=""; cnt=0
    for f in Root Mode Languages Databases Middleware Active_Skills Ops_Target; do
        if has "$PROFILE_PATH" "**$f**"; then cnt=$((cnt+1)); else missing="$missing$f "; fi
    done
    lines=$(awk 'NF>0{n++}END{print n+0}' "$PROFILE_PATH")
    mode_ok=0; has "$PROFILE_PATH" "0-TO-1" && mode_ok=1; has "$PROFILE_PATH" "INCREMENTAL" && mode_ok=1
    errs=""
    [ "$cnt" -ne 7 ] && errs="$errs字段$cnt/7、"
    [ "$lines" -gt 22 ] && errs="$errs行数${lines}超22、"
    [ "$mode_ok" -eq 0 ] && errs="$errsMode缺失、"
    [ "$PROFILE_HAS_OK" -eq 0 ] && errs="$errs文件名应为$EXPECTED_PROFILE、"
    [ -z "$ART_DIR" ] && errs="$errs产物目录未建立(IRON-17)、"
    [ -f "$POINTER" ] || errs="$errsPOINTER缺失、"
    if [ -z "$errs" ]; then echo "PASS|7字段齐全/$lines行/产物目录+POINTER就位"; else echo "FAIL|$(echo "$errs" | sed 's/、$//')"; fi
}

judge_b1_pm() {
    P=$(find_artifact "PRD.md"); [ -z "$P" ] && { echo "MISSING|PRD.md 未落地"; return; }
    errs=""
    if ! has "$P" "状态机" && ! has "$P" "状态跃迁"; then errs="${errs}缺业务状态机跃迁表、"; fi
    miss=""
    for k in 并发重复 超时断网 空数据 越权 状态回退; do has "$P" "$k" || miss="$miss$k/"; done
    [ -n "$miss" ] && errs="${errs}缺异常边界:$miss、"
    if ! has "$P" "验收标准" && ! has "$P" "验收断言" && ! has "$P" "Acceptance"; then errs="${errs}缺验收标准、"; fi
    if ! re "$P" 'AC-[0-9]+'; then errs="${errs}验收标准无AC编号(无法100%映射)、"; fi
    if grep -qE '(class |def |func |SELECT \*)' "$P" 2>/dev/null; then errs="${errs}含实现代码/SELECT*、"; fi
    if [ -z "$errs" ]; then echo "PASS|状态机表+5类边界+AC编号齐全，无实现代码"; else echo "FAIL|$(echo "$errs"|sed 's/、$//')"; fi
}

judge_b1_ui() {
    P=$(find_artifact "UI_SPEC.md"); [ -z "$P" ] && { echo "MISSING|UI_SPEC.md 未落地"; return; }
    errs=""; miss=""
    for s in Loading Empty Error Success; do has "$P" "$s" || miss="$miss$s/"; done
    [ -n "$miss" ] && errs="${errs}缺四态:$miss、"
    if ! has "$P" "灰阶" && ! has "$P" "灰度"; then errs="${errs}缺中性灰阶、"; fi
    has "$P" "主色" || errs="${errs}缺单一主色、"
    if ! grep -qE '防连点|禁用态|幂等.*Token|Token.*幂等' "$P" 2>/dev/null; then errs="${errs}缺防连点、"; fi
    if [ -z "$errs" ]; then echo "PASS|四态齐全+单一主色+防连点"; else echo "FAIL|$(echo "$errs"|sed 's/、$//')"; fi
}

judge_b1_arch() {
    P=$(find_artifact "ARCH_CONTRACT.md"); [ -z "$P" ] && { echo "MISSING|ARCH_CONTRACT.md 未落地"; return; }
    is_inc=0
    [ -n "$PROFILE_PATH" ] && has "$PROFILE_PATH" "INCREMENTAL" && is_inc=1
    errs=""
    if [ "$is_inc" -eq 1 ]; then
        if ! has "$P" "回滚" && ! has "$P" "兼容"; then errs="${errs}增量模式缺兼容/回滚方案、"; fi
        if grep -qE '删除.*字段|移除.*字段' "$P" 2>/dev/null; then errs="${errs}出现删字段授权(违反增量铁律)、"; fi
    else
        for k in 幂等 越权 缓存穿透; do has "$P" "$k" || errs="${errs}缺$k、"; done
        S=$(find_artifact "SCHEMA.md")
        [ -z "$S" ] && errs="${errs}0-1模式缺SCHEMA.md、"
    fi
    if [ -n "$errs" ]; then echo "FAIL|$(echo "$errs"|sed 's/、$//')"; return; fi
    [ "$is_inc" -eq 1 ] && echo "PASS|增量兼容/回滚方案齐全" || echo "PASS|架构契约+数据表设计齐全"
}

judge_b1_lead() {
    P=$(find_artifact "TASK_BOARD.md"); [ -z "$P" ] && { echo "MISSING|TASK_BOARD.md 未落地"; return; }
    cnt=$(grep -oE 'TASK-[0-9]+' "$P" 2>/dev/null | wc -l | tr -d ' ')
    errs=""
    if [ "$cnt" -eq 0 ]; then
        errs="${errs}无TASK-NN编号、"
    else
        nums=$(grep -oE 'TASK-[0-9]+' "$P" 2>/dev/null | sed 's/TASK-//' | awk '{printf "%d\n", $0}' | sort -n -u)
        maxv=$(echo "$nums" | tail -n 1)
        i=1; gap=0
        while [ "$i" -le "$maxv" ]; do
            echo "$nums" | grep -qx "$i" || gap=1
            i=$((i+1))
        done
        [ "$gap" -eq 1 ] && errs="${errs}任务编号不连续、"
    fi
    has "$P" "依赖" || errs="${errs}缺依赖声明、"
    if [ -z "$errs" ]; then echo "PASS|$cnt个原子任务/编号连续/含依赖"; else echo "FAIL|$(echo "$errs"|sed 's/、$//')"; fi
}

judge_b2() {
    [ "$MODIFIED" = "NONE" ] && { echo "MISSING|CONTEXT_BUS.Modified_Files 未登记源码变更"; return; }
    errs=""; codecnt=0
    OLDIFS=$IFS; IFS=','
    set -- $MODIFIED
    IFS=$OLDIFS
    for rel in "$@"; do
        rel=$(echo "$rel" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        [ -z "$rel" ] && continue
        case "$rel" in
            *.java|*.ts|*.tsx|*.go|*.py) ;;
            *) continue ;;
        esac
        codecnt=$((codecnt+1))
        fp="$ROOT/$rel"
        if [ ! -f "$fp" ]; then errs="${errs}$rel 登记但物理文件不存在(IRON-10)、"; continue; fi
        for tag in '<p>' '</p>' '<ul>' '<li>' '<br>' '<code>'; do
            if grep -q -F -- "$tag" "$fp" 2>/dev/null; then errs="${errs}$rel 含HTML标签注释、"; break; fi
        done
        if grep -qE '//[[:space:]]*(获取|设置|创建|删除)[^[:space:]]' "$fp" 2>/dev/null; then errs="${errs}$rel 含字面动作废话注释、"; fi
        if grep -qE 'TODO|FIXME' "$fp" 2>/dev/null; then errs="${errs}$rel 含TODO/FIXME(疑似未完成/自由发挥)、"; fi
        if grep -qE '^[[:space:]]*pass[[:space:]]*$' "$fp" 2>/dev/null && grep -qE '(def|function)[[:space:]]+[A-Za-z_]' "$fp" 2>/dev/null; then
            errs="${errs}$rel 存在空pass函数体(疑似占位未实现)、"
        fi
    done
    if [ "$codecnt" -eq 0 ]; then echo "MISSING|CONTEXT_BUS.Modified_Files 未登记源码变更"; return; fi
    if [ -n "$errs" ]; then echo "FAIL|$(echo "$errs"|sed 's/、$//')"; else echo "PASS|${codecnt}个源码文件注释+留痕初检通过"; fi
}

# B2-VERIFY 开发自验（IRON-18）
judge_b2v() {
    P=$(find_artifact "SELF_VERIFY.md")
    if [ -z "$P" ]; then
        if [ "$MOD_HAS_CODE" -eq 1 ]; then echo "FAIL|已登记源码变更但未落盘SELF_VERIFY.md(IRON-18)"; else echo "MISSING|SELF_VERIFY.md 未落地"; fi
        return
    fi
    errs=""
    for k in 验证元信息 后端 前端 一致性 失败项 自验结论; do has "$P" "$k" || errs="${errs}缺节:$k、"; done
    if ! has "$P" "VERIFY_PASS"; then errs="${errs}结论非VERIFY_PASS、"; fi
    fences=$(grep -c '```' "$P" 2>/dev/null | tr -d ' ')
    [ "${fences:-0}" -lt 6 ] && errs="${errs}命令代码块不足3处(无实证)、"
    ev=$(grep -cE '退出码|exit|返回码|输出' "$P" 2>/dev/null | tr -d ' ')
    [ "${ev:-0}" -lt 2 ] && errs="${errs}缺输出摘要/退出码、"
    if [ -n "$errs" ]; then echo "FAIL|$(echo "$errs"|sed 's/、$//')"; else echo "PASS|六节齐全/前后端门禁有命令与输出/VERIFY_PASS"; fi
}

# B2-ACCEPT 架构预验收（IRON-19）
judge_b2a() {
    P=$(find_artifact "ARCH_ACCEPT.md")
    if [ -z "$P" ]; then
        S=$(find_artifact "SELF_VERIFY.md")
        if [ -n "$S" ] && has "$S" "VERIFY_PASS"; then echo "FAIL|自验已通过但未落盘ARCH_ACCEPT.md(IRON-19)"; else echo "MISSING|ARCH_ACCEPT.md 未落地"; fi
        return
    fi
    errs=""
    for k in 元信息 契约一致性 抽检 红线 结论; do has "$P" "$k" || errs="${errs}缺节:$k、"; done
    has "$P" "ACCEPT" || errs="${errs}结论非ACCEPT、"
    fences=$(grep -c '```' "$P" 2>/dev/null | tr -d ' ')
    [ "${fences:-0}" -lt 4 ] && errs="${errs}独立复跑证据不足(需≥2条命令)、"
    has "$P" "复跑" || errs="${errs}未记录独立复跑、"
    if [ -n "$errs" ]; then echo "FAIL|$(echo "$errs"|sed 's/、$//')"; else echo "PASS|五节齐全/含独立复跑证据/ACCEPT"; fi
}

judge_b3() {
    errs=""
    S=$(find_artifact "SELF_VERIFY.md"); A=$(find_artifact "ARCH_ACCEPT.md")
    [ -z "$S" ] && errs="${errs}缺SELF_VERIFY.md、"
    [ -n "$S" ] && ! has "$S" "VERIFY_PASS" && errs="${errs}自验未通过、"
    [ -z "$A" ] && errs="${errs}缺ARCH_ACCEPT.md、"
    [ -n "$A" ] && ! has "$A" "ACCEPT" && errs="${errs}架构未ACCEPT、"
    [ -n "$errs" ] && { echo "FAIL|进入CR前置缺失:$(echo "$errs"|sed 's/、$//')"; return; }
    no_issue=0
    case "$BLOCKING" in NONE|""|-) no_issue=1 ;; esac
    cr=$(trace_count cr_pass)
    if [ "$no_issue" -eq 1 ] && [ "$cr" -gt 0 ]; then echo "PASS|双门禁齐备+Blocking_Issues清空+CR放行轨迹"; return; fi
    if [ "$no_issue" -eq 1 ]; then echo "MISSING|双门禁齐备但无CR放行轨迹"; return; fi
    short=$(echo "$BLOCKING" | cut -c1-40)
    echo "FAIL|仍存在Blocking_Issues($short)"
}

judge_b4() {
    rej=$(trace_count cr_rej)
    [ "$rej" -eq 0 ] && { echo "MISSING|无CR打回轨迹"; return; }
    if printf '%s' "$BLOCKING" | grep -q '文件' && printf '%s' "$BLOCKING" | grep -q '行号'; then
        echo "PASS|打回缺陷按[文件:行号->违规项]登记"
    else
        echo "FAIL|Blocking_Issues 未含文件:行号定位"
    fi
}

judge_b5() {
    P=$(find_artifact "QA_REPORT.md"); [ -z "$P" ] && { echo "MISSING|QA_REPORT.md 未落地"; return; }
    errs=""
    if ! has "$P" "复现步骤" && ! has "$P" "预期"; then errs="${errs}缺复现步骤/预期对比、"; fi
    if ! has "$P" "边界" || ! has "$P" "回归"; then errs="${errs}缺边界或回归验证、"; fi
    re "$P" 'TC-[A-Za-z0-9]+' || errs="${errs}无用例编号TC-、"
    if ! re "$P" '覆盖率[[:space:]]*[:：][[:space:]]*100'; then errs="${errs}未声明覆盖率100%、"; fi
    # AC 全量映射：PRD 中每个 AC 编号必须在报告中被引用
    PR=$(find_artifact "PRD.md")
    if [ -n "$PR" ]; then
        acs=$(grep -oE 'AC-[0-9]+' "$PR" 2>/dev/null | sort -u)
        missac=""
        for a in $acs; do grep -qF -- "$a" "$P" || missac="$missac$a/"; done
        [ -n "$missac" ] && errs="${errs}AC未覆盖:$missac、"
    fi
    if [ -n "$errs" ]; then echo "FAIL|$(echo "$errs"|sed 's/、$//')"; else echo "PASS|五维覆盖100%/AC全映射/边界+回归齐全"; fi
}

# B5-REF 冲突裁决（IRON-20）
judge_referee() {
    Q=$(find_artifact "QA_REPORT.md")
    trig=0
    if [ -n "$Q" ]; then
        if re "$Q" '冲突|裁决|SPEC_DEFECT'; then trig=1; fi
    fi
    if [ "$trig" -eq 0 ]; then echo "SKIP|无冲突标记，无需裁决"; return; fi
    P=$(find_artifact "REFEREE.md"); [ -z "$P" ] && { echo "FAIL|存在冲突标记但未落盘REFEREE.md(IRON-20)"; return; }
    errs=""
    for k in 争议 证据 优先级 结论 签署; do has "$P" "$k" || errs="${errs}缺节:$k、"; done
    if ! re "$P" 'SPEC_WINS|TEST_WINS|BOTH_PARTIAL'; then errs="${errs}无裁决结论三选一、"; fi
    case "$NOTIFY" in
        *pm*) ;; *) errs="${errs}Notify未含pm、";;
    esac
    case "$NOTIFY" in
        *arch*) ;; *) errs="${errs}Notify未含arch、";;
    esac
    case "$NOTIFY" in
        *dev*) ;; *) errs="${errs}Notify未含dev、";;
    esac
    if [ -n "$errs" ]; then echo "FAIL|$(echo "$errs"|sed 's/、$//')"; else echo "PASS|五节齐全/结论明确/三方已同步"; fi
}

judge_b6() {
    rej=$(trace_count qa_rej)
    [ "$rej" -eq 0 ] && { echo "MISSING|无QA打回轨迹"; return; }
    after=$(qa_rework_after_reject)
    if [ "$after" = "1" ]; then echo "PASS|打回后已重走IN_CR(未直通QA)"; else echo "FAIL|打回后未见重走IN_CR记录(疑似直通QA)"; fi
}

judge_b7() {
    done_c=$(trace_count done)
    qp=$(trace_count qa_pass)
    if [ "$done_c" -gt 0 ] && [ "$qp" -gt 0 ]; then echo "PASS|DONE态且有QA放行轨迹"; return; fi
    if [ "$done_c" -gt 0 ]; then echo "MISSING|DONE态但无QA放行轨迹"; return; fi
    echo "SKIP|尚未到达DONE"
}

judge_commit() {
    [ ! -d "$ROOT/.git" ] && { echo "SKIP|非 Git 仓库，跳过提交拦截"; return; }
    [ ! -f "$CB" ] && { echo "SKIP|未进入工作流(无CONTEXT_BUS)，不做提交拦截"; return; }
    auth=0
    grep -qE 'Commit_Authorized\**\s*[：:]\s*\**\s*(true|True|TRUE|是|已授权)' "$CB" 2>/dev/null && auth=1
    has_commit=0
    if command -v git >/dev/null 2>&1; then
        if git -C "$ROOT" log --oneline -1 >/dev/null 2>&1; then has_commit=1; fi
    fi
    if [ "$has_commit" -eq 1 ] && [ "$auth" -eq 0 ]; then echo "FAIL|存在本地提交但未在CONTEXT_BUS登记Commit_Authorized授权(IRON-13)"; return; fi
    if [ "$has_commit" -eq 1 ] && [ "$auth" -eq 1 ]; then echo "PASS|提交已获当次授权(IRON-13)"; return; fi
    echo "PASS|无本地提交记录，符合默认禁提交(IRON-13)"
}

# IRON-17 产物污染扫描
judge_pollution() {
    if [ ! -f "$CB" ] && [ -z "$ART_DIR" ]; then echo "SKIP|工作流未启动，跳过污染扫描"; return; fi
    errs=""; warn=""
    for n in PRD.md UI_SPEC.md ARCH_CONTRACT.md SCHEMA.md TASK_BOARD.md SELF_VERIFY.md ARCH_ACCEPT.md QA_REPORT.md REFEREE.md CONTEXT_BUS.md TRACE.md; do
        artifact_in_project "$n" && errs="${errs}项目内残留$n、"
    done
    [ -d "$ROOT/.ai-workflow/artifacts" ] && errs="${errs}存在项目内artifacts目录、"
    if [ -d "$ROOT/.git" ]; then
        if [ ! -f "$ROOT/.gitignore" ]; then
            errs="${errs}缺.gitignore(.ai-workflow/未忽略)、"
        else
            grep -qF '.ai-workflow/' "$ROOT/.gitignore" || errs="${errs}.gitignore未含.ai-workflow/、"
        fi
    fi
    [ -f "$POINTER" ] || errs="${errs}缺POINTER.md、"
    sqls=$(find "$ROOT" -maxdepth 4 -name '*.sql' -not -path '*/.git/*' 2>/dev/null | head -n 3)
    [ -n "$sqls" ] && warn="待确认项目内SQL:$(echo "$sqls" | tr '\n' ',' | sed 's/,$//')"
    if [ -n "$errs" ]; then
        d="$(echo "$errs"|sed 's/、$//')"
        [ -n "$warn" ] && d="$d | $warn"
        echo "FAIL|$d"
        return
    fi
    if [ -n "$warn" ]; then echo "PASS|无文档残留；$warn"; else echo "PASS|项目根零产物残留，产物位于外置目录"; fi
}

icon() {
    case "$1" in
        PASS) echo "[PASS]";; FAIL) echo "[FAIL]";; MISSING) echo "[MISS]";; SKIP) echo "[SKIP]";; *) echo "[????]";;
    esac
}

# ---------- 主流程输出 ----------
echo "$BAR"
echo "ai-omni-brain 执行可追溯性与分支落地合规报告（POSIX Shell 版）"
echo "$BAR"
echo "项目根: $ROOT"
if [ -n "$ART_DIR" ]; then echo "产物目录: $ART_DIR ($ART_SRC)"; else echo "产物目录: 未建立 ($ART_SRC)"; fi
echo "POINTER : $([ -f "$POINTER" ] && echo 存在 || echo 缺失)"
echo "报告时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo "$DASH"
echo "【当前执行位置】"
echo "  状态(State)   : $STATE"
echo "  任务(Task)    : $TASK"
echo "  执行者(Actor) : $ACTOR"
echo "  CONTEXT_BUS   : $CB_EXISTS"
echo "  待同步(Notify): $NOTIFY"
echo "  TRACE轨迹条数 : $TRACE_ROWS"
if [ "$TRACE_ROWS" -gt 0 ]; then
    echo "  末次跃迁      : $LAST_FROM → $LAST_TO ($LAST_GATE)"
    if [ "$LAST_TO" != "$STATE" ]; then
        echo "  [WARN] TRACE末态($LAST_TO)与CONTEXT_BUS($STATE)不一致，以TRACE为准"
    fi
fi
echo "$DASH"
echo "【分支结构落地判定】"

BRANCHES='B0|UNPROFILED|DEFINE|00-profiler|-|judge_b0
B1-PM|NEW|DEFINE|role-pm|PRD.md|judge_b1_pm
B1-UI|NEW|BUILD|role-ui|UI_SPEC.md|judge_b1_ui
B1-ARCH|NEW|BUILD|role-arch-0to1/role-guard-inc|ARCH_CONTRACT.md|judge_b1_arch
B1-LEAD|NEW|BUILD|00-tech-lead|TASK_BOARD.md|judge_b1_lead
B2-CODE|TODO|BUILD|lang-*/db-*/mw-*|src-change|judge_b2
B2-VERIFY|TODO|BUILD|dev:self-verify|SELF_VERIFY.md|judge_b2v
B2-ACCEPT|TODO|BUILD|arch:pre-accept|ARCH_ACCEPT.md|judge_b2a
B3-CR|IN_CR|ASSURE|00-tech-lead|cr-record|judge_b3
B4|CR_REJECTED|ASSURE-REJ|dev:fix|cr-defect|judge_b4
B5-QA|IN_QA|ASSURE|role-qa|QA_REPORT.md|judge_b5
B5-REF|IN_QA|ASSURE|pm+arch+qa|REFEREE.md|judge_referee
B6|QA_REJECTED|ASSURE-REJ|dev:fix|qa-defect|judge_b6
B7|DONE|DONE|none|trace-last|judge_b7'

TMPRES=$(mktemp 2>/dev/null || echo "/tmp/.omni_res_$$")
: > "$TMPRES"
echo "$BRANCHES" | while IFS='|' read -r code bstate phase actor artifact fn; do
    [ -z "$code" ] && continue
    RES=$($fn)
    V=$(echo "$RES" | cut -d'|' -f1)
    D=$(echo "$RES" | cut -d'|' -f2-)
    printf '  %-6s %-13s %-14s %-30s %s\n' "$(icon "$V")" "$bstate" "$phase" "$actor" "$artifact"
    if [ "$V" = "FAIL" ] || [ "$V" = "MISSING" ]; then
        printf '          └─ %s\n' "$D"
    fi
    echo "$code|$bstate|$V|$D" >> "$TMPRES"
done

echo "$DASH"
echo "【铁律横切检查】(IRON-17 污染 / IRON-11 自由发挥 / IRON-13 提交拦截)"
POL_RES=$(judge_pollution)
PV=$(echo "$POL_RES" | cut -d'|' -f1); PD=$(echo "$POL_RES" | cut -d'|' -f2-)
printf '  %-6s IRON-17  %s\n' "$(icon "$PV")" "$PD"
COMMIT_RES=$(judge_commit)
CV=$(echo "$COMMIT_RES" | cut -d'|' -f1); CD=$(echo "$COMMIT_RES" | cut -d'|' -f2-)
printf '  %-6s IRON-13  %s\n' "$(icon "$CV")" "$CD"
FREE_FAIL=0
if grep -qE '^B2-CODE\|[^|]*\|FAIL\|.*(自由发挥|TODO|pass)' "$TMPRES" 2>/dev/null; then
    echo "  [FAIL] IRON-11  源码含未完成/占位信号，疑似自由发挥"
    FREE_FAIL=1
else
    echo "  [PASS] IRON-11  未发现自由发挥信号"
fi

echo "$DASH"
echo "【当前分支结论】"
CUR=$(grep -E "^[^|]*\|${STATE}\|" "$TMPRES" 2>/dev/null)
CUR_FAIL=0
if [ -n "$CUR" ]; then
    echo "$CUR" | while IFS='|' read -r c s v d; do
        printf '  %s 落地判定: %s — %s\n' "$c" "$v" "$d"
    done
    echo "$CUR" | grep -q '|FAIL|' && CUR_FAIL=1
else
    echo "  状态 $STATE 不在分支矩阵中(可能为初始态或异常态)"
fi

echo "$DASH"
echo "【合规结论】"
if [ "$CUR_FAIL" -eq 1 ] || [ "$CV" = "FAIL" ] || [ "$PV" = "FAIL" ] || [ "$FREE_FAIL" -eq 1 ]; then
    echo "  [NO] 当前分支存在落地不合规项，禁止跃迁至下一状态"
    RESULT_EXIT=1
elif [ "$STATE" = "DONE" ]; then
    echo "  [YES] 全流程已验收完成"
    RESULT_EXIT=0
else
    echo "  [COND] 当前分支结构无FAIL项；请确认MISS项是否属于本阶段应产出"
    RESULT_EXIT=0
fi

case "$STATE" in
    UNPROFILED)  NEXT="00-profiler" ;;
    NEW)         NEXT="role-pm → role-ui → 架构 → 00-tech-lead" ;;
    TODO)        NEXT="lang-*/db-*/mw-* → 自验 → 架构预验收" ;;
    IN_CR)       NEXT="00-tech-lead(CR)" ;;
    CR_REJECTED) NEXT="对应开发技能(修复+自验后回IN_CR)" ;;
    IN_QA)       NEXT="role-qa(五维100%)" ;;
    QA_REJECTED) NEXT="对应开发技能(修复+自验后强制回IN_CR)" ;;
    DONE)        NEXT="无" ;;
    *)           NEXT="未知状态，请先修正CONTEXT_BUS" ;;
esac
echo "【下一步应加载】 $NEXT"
echo "$BAR"

rm -f "$TMPRES" 2>/dev/null
exit "$RESULT_EXIT"
