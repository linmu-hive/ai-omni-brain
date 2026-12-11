#!/bin/sh
# ============================================================================
# 测试包 QA_REPORT 校验器（POSIX sh 零依赖，与 check_qa_report.ps1 等价）
#
# 用法：sh check_qa_report.sh <QA_REPORT.md>
# 退出码：0 = QA_PASS；1 = 存在 FAIL；2 = 参数/文件错误
# 判定依据：qa-quality-gate.md / qa-defect-referee.md（QA-02~QA-08）
# ============================================================================

LC_ALL=C.UTF-8
export LC_ALL

F="$1"
if [ -z "$F" ]; then printf '[ERROR] 用法: sh check_qa_report.sh <QA_REPORT.md>\n'; exit 2; fi
if [ ! -f "$F" ]; then printf '[ERROR] 文件不存在: %s\n' "$F"; exit 2; fi

FAIL_CNT=0
WARN_CNT=0
PASS_CNT=0
p() { PASS_CNT=$((PASS_CNT + 1)); printf '[PASS] %s\n' "$1"; }
f() { FAIL_CNT=$((FAIL_CNT + 1)); printf '[FAIL] %s\n[FIX]  %s\n' "$1" "$2"; }
w() { WARN_CNT=$((WARN_CNT + 1)); printf '[WARN] %s\n' "$1"; }
has() { grep -q -E -- "$1" "$F" 2>/dev/null; }
cnt() { grep -o -E -- "$1" "$F" 2>/dev/null | wc -l | tr -d ' '; }

printf 'QA_REPORT 校验: %s\n' "$F"
printf '%s\n' '------------------------------------------------------------------'

# 1 七节
sec() { if has "$1"; then p "结构: $2"; else f "缺节: $2" "补「$2」一节（QA_REPORT 七节，见 qa-quality-gate.md 第五节）"; fi; }
sec '用例矩阵' '一、用例矩阵'
sec '覆盖率|覆盖统计' '二、覆盖率统计'
sec '边界|回归验证' '三、边界用例与回归'
sec '四态|UI 状态' '四、UI 四态证据'
sec '技术栈|规范与注释|注释核查' '五、规范与注释核查'
sec '缺陷清单|误报' '六、缺陷清单与误报'
sec '放行结论|结论' '七、放行结论'

# 2 覆盖率声明与分子分母
if has '覆盖率:[[:space:]]*100%'; then p '覆盖率: 100%'; else f '缺 覆盖率: 100%' '五维分子/分母写全后显式写 覆盖率: 100%（QA-02）'; fi
if has '[0-9]+[[:space:]]*/[[:space:]]*[0-9]+'; then p '覆盖率分子/分母可核'; else f '缺分子/分母' '每维写 n/N，禁止只写「已覆盖」'; fi
for d in 需求 接口 状态迁移 边界 四态; do
    if has "$d"; then p "五维: $d"; else f "缺五维: $d" '五维覆盖表须含该维度'; fi
done

# 3 AC → TC 映射
MAP=$(grep -c -E 'AC-[0-9]{2}.*TC-|TC-.*AC-[0-9]{2}' "$F" 2>/dev/null | tr -d ' ')
if [ "${MAP:-0}" -ge 3 ]; then p "AC→TC 映射: $MAP 行"; else f "AC→TC 映射不足（$MAP 行，需 ≥3）" '附 AC-xx → TC-xx 映射表，无孤儿 AC（QA-02）'; fi

# 3b 需求→用例→结果追踪（QA-14~QA-18）
if has 'PRD|ARCH_CONTRACT|UI_SPEC' && has '跃迁表|状态机'; then
    p '输入契约四项齐'
else
    f '缺输入契约' '列出 PRD.md 的 AC-NN、状态机跃迁表、ARCH_CONTRACT.md 接口清单、UI_SPEC.md 四态文案（qa-requirement-trace.md 第一节）'
fi
STATS=0
for s in 'AC 总数' '关联用例' '孤儿 AC' '孤儿 TC' '已执行' '未执行'; do
    has "$s" && STATS=$((STATS + 1))
done
if [ "$STATS" -eq 6 ]; then p '六统计数字齐全'; else f "六统计数字仅 $STATS/6" '写全 AC 总数/关联用例/孤儿 AC/孤儿 TC/已执行/未执行，与 TRACE.md 逐项相等（QA-15）'; fi
if has '孤儿 AC[[:space:]]*0' && has '孤儿 TC[[:space:]]*0'; then
    p '无孤儿 AC/TC'
else
    f '存在孤儿 AC 或 TC' '孤儿必须为 0，补用例或补需求出处后再出报告（QA-15）'
fi

# 4 R10 七列
COL=0
for c in 用例\ ID 维度 前置条件 操作步骤 预期结果 实际结果 判定; do
    has "$c" && COL=$((COL + 1))
done
if [ "$COL" -eq 7 ]; then p 'R10 七列齐全'; else f "R10 仅 $COL/7 列" '用例矩阵补齐七列；判定只允许 PASS/FAIL/UNSTABLE/未执行'; fi

# 5 判定值封闭
if has '判定'; then
    if has '基本正常|差不多|大概通过|疑似'; then f '出现模糊判定词' '判定列只用 PASS/FAIL/UNSTABLE/未执行（QA-03）'; else p '判定值规范'; fi
else
    f '缺判定列' '补 R10 判定列'
fi

# 6 缺陷四分类与二次复跑（有缺陷时必须）
if has 'CODE_DEFECT|SPEC_DEFECT|TEST_DEFECT|ENV_DEFECT'; then
    TYPES=0
    for t in CODE_DEFECT SPEC_DEFECT TEST_DEFECT ENV_DEFECT; do has "$t" && TYPES=$((TYPES + 1)); done
    if [ "$TYPES" -ge 1 ]; then p "缺陷已分类（$TYPES/4 类出现）"; fi
    if has '复跑|复现次数|RUN-2'; then p '二次复跑证据字段存在'; else f '缺陷缺二次复跑证据' '每条 CODE_DEFECT 附 2 次独立复跑且改变 ≥1 项条件（QA-07）'; fi
    if has 'UNSTABLE'; then
        if has '波动源|定位'; then p 'UNSTABLE 已定位'; else w 'UNSTABLE 未写波动源'; fi
    fi
else
    p '无缺陷（或缺陷区为空）'
fi

# 7 冲突裁决
if has 'SPEC_DEFECT|争议|裁决'; then
    if has 'REFEREE|Notify:[[:space:]]*pm,arch,dev'; then p '裁决与 Notify 存在'; else f '冲突缺裁决证据' '落 REFEREE.md 五节并写 Notify: pm,arch,dev（QA-08）'; fi
else
    p '无冲突裁决触发'
fi

# 8 图（IRON-22）
if has 'mermaid|stateDiagram|flowchart|\+---\+|-->'; then p '含逻辑图'; else f '缺逻辑图' '报告必含 Mermaid 或 ASCII 图且与正文数字一致（IRON-22）'; fi

# 9 结论
if has 'DONE|QA_REJECTED'; then p '放行/打回结论存在'; else f '缺放行结论' '结论写 DONE 或 QA_REJECTED 并附路径与命中证据（QA-05）'; fi

# 10 占位符
if has '此处省略|其余类似|待补充|TODO:'; then f '存在占位符' '逐条写全，禁省略式'; else p '无占位符'; fi

printf '%s\n' '------------------------------------------------------------------'
printf '通过 %d | 失败 %d | 警告 %d\n' "$PASS_CNT" "$FAIL_CNT" "$WARN_CNT"
if [ "$FAIL_CNT" -eq 0 ]; then printf 'QA_PASS\n'; exit 0; fi
printf 'QA_FAIL\n'
exit 1
