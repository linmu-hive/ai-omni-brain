#!/bin/sh
# ============================================================================
# UI 测试基线与报告校验器（POSIX sh 零依赖，与 check_ui_baseline.ps1 等价）
#
# 用法：sh check_ui_baseline.sh <UI_TEST_BASELINE.md 或 UI_TEST_REPORT.md>
# 退出码：0 = UI_BASELINE_PASS；1 = 存在 FAIL；2 = 参数/文件错误
# 判定依据：uitest-figma-baseline.md / uitest-visual-regression.md /
#           uitest-acceptance-matrix.md（UT-01~UT-12、IRON-35、R28）
# ============================================================================

LC_ALL=C.UTF-8
export LC_ALL

F="$1"
if [ -z "$F" ]; then printf '[ERROR] 用法: sh check_ui_baseline.sh <基线或报告.md>\n'; exit 2; fi
if [ ! -f "$F" ]; then printf '[ERROR] 文件不存在: %s\n' "$F"; exit 2; fi

FAIL_CNT=0
WARN_CNT=0
PASS_CNT=0
p() { PASS_CNT=$((PASS_CNT + 1)); printf '[PASS] %s\n' "$1"; }
f() { FAIL_CNT=$((FAIL_CNT + 1)); printf '[FAIL] %s\n[FIX]  %s\n' "$1" "$2"; }
w() { WARN_CNT=$((WARN_CNT + 1)); printf '[WARN] %s\n' "$1"; }
has() { grep -q -E -- "$1" "$F" 2>/dev/null; }
cnt() { grep -o -E -- "$1" "$F" 2>/dev/null | wc -l | tr -d ' '; }

printf 'UI 测试基线/报告校验: %s\n' "$F"
printf '%s\n' '------------------------------------------------------------------'

# 1 Figma 三件套
if has 'file_key|fileKey|figma.com/(file|design)/'; then p 'Figma file key'; else f '缺 Figma file key' '写 file key 与文件路径（UT-01 基线三件套）'; fi
if has 'node-id|[0-9]+-[0-9]+'; then p 'node-id 存在'; else f '缺 node-id' '每个 PAGE-ID 至少 1 个 node-id=<数字>-<数字>'; fi
if has 'version|branch'; then
    if has 'latest|最新稿|以现状为准'; then f '版本写「latest/最新稿」' '锁到具体 version 或 branch key（UT-02）'; else p '版本已锁定（非 latest）'; fi
else
    f '缺版本锁定' '写 REST /v1/files 返回的 version 或分支 key；禁「最新稿」'
fi

# 2 PAGE-ID 与导出规格
PG=$(cnt 'PAGE-[0-9]{2}')
if [ "${PG:-0}" -ge 1 ]; then p "PAGE-ID 引用: $PG 处"; else f '缺 PAGE-ID' '基线须按页面拆分，帧名与 UI_SPEC 页面清单逐字一致'; fi
if has '\.png'; then
    if has '@2x|scale=2|@1x'; then p '导出倍率已声明'; else f '导出缺倍率' '标 @1x 或 @2x，两端倍率一致（R28）'; fi
    if has '\.jpe?g'; then f '使用 JPEG 导出' '统一 PNG 无损，禁 JPEG 压缩噪声'; else p '导出格式 PNG'; fi
else
    f '缺导出图清单' '列 <PAGE-ID>__<区块>__<状态>__<断点>__<scale>.png'
fi
if has '1440|1920|375|768'; then p '断点已声明'; else f '缺断点' '至少覆盖 1440，声明 375/768/1440/1920'; fi

# 3 token 表
if has 'token|Variable|CSS|--color|--space'; then p 'token 映射表存在'; else f '缺 token 映射表' 'Figma Variable/Style ↔ 前端 CSS 变量同名同值（UT-01）'; fi

# 4 阈值与遮罩（报告形态必查）
if has '0\.10%|0\.1%|像素差异|ΔE|deltaE'; then
    p '视觉阈值已写'
    if has '0\.10%|0\.1%' && has '1px|偏移' && has 'ΔE|deltaE|2\.0'; then p '阈值三项齐（像素/偏移/色差）'; else w '阈值项不全，逐项核 R28 十项'; fi
else
    f '缺视觉阈值' '报告写 10 项阈值实测值（全页 ≤0.10%、偏移 ≤1px、ΔE2000 ≤2.0…）'
fi
if has '遮罩|mask|动态区'; then
    if has '20%|面积|比例'; then p '遮罩面积已声明'; else w '遮罩未写面积比例（>20% 只能 PARTIAL）'; fi
else
    f '缺动态区遮罩清单' '逐行写 PAGE-ID / 区域 / 原因 / 遮罩形状（UT-06）'
fi

# 5 验收维度与结论
DIM=$(grep -c -E '^\|.*(PASS|FAIL|UNSTABLE|未执行)' "$F" 2>/dev/null | tr -d ' ')
if [ "${DIM:-0}" -ge 10 ]; then p "验收维度矩阵: $DIM 行判定"; else w "维度判定仅 ${DIM:-0} 行（每 PAGE-ID 需 ≥10 项）"; fi
if has 'UI_TEST_PASS|UI_TEST_FAIL|UI_TEST_PARTIAL|BLOCKED_NO_BASELINE|UNSTABLE|VISUAL_REGRESSION|DOM_TOKEN_CHECK|MANUAL_WALKTHROUGH'; then
    p '结论/模式在封闭枚举内'
else
    f '缺结论或模式' '写模式三选一 + 结论五值之一（UT-09 决策表）'
fi
if has 'BLOCKED_NO_BASELINE'; then w '基线缺失模式：禁判 PASS，只列人工走查'; fi

# 6 a11y 与跨浏览器
if has '4\.5:1|aria|键盘|对比度'; then p '可访问性项存在'; else f '缺可访问性判定' 'a11y 七项逐项达标并检查法（UT-10）'; fi
if has 'Chrome|Edge|Firefox|Safari'; then p '跨浏览器矩阵存在'; else f '缺跨浏览器矩阵' '声明支持范围，未支持写「不适用」（UT-11）'; fi

# 7 凭据零落库（IRON-25）
if has 'figd_|X-Figma-Token|Bearer [A-Za-z0-9]|password=|BEGIN PRIVATE KEY'; then
    f '疑似凭据落文件' '令牌只写变量名，立即轮换并清除文件（IRON-25）'
else
    p '凭据零命中'
fi

# 8 设计变更纪律
if has '以现状为基线|先让它过|以后再补基线'; then f '基线漂移措辞' '禁以现状为新基线；须设计变更单（UT-02）'; else p '无基线漂移措辞'; fi
if has '变更单|change[- ]?request'; then p '设计变更单已登记'; else w '未登记变更单（无变更可写 NONE）'; fi

# 9 图（IRON-22）
if has 'mermaid|flowchart|\+---\+|-->'; then p '含逻辑图'; else f '缺逻辑图' '报告必含 Mermaid/ASCII 图，且与结论一致（IRON-22）'; fi

# 10 占位符
if has '此处省略|其余类似|待补充|TODO:'; then f '存在占位符' '逐条写全'; else p '无占位符'; fi

printf '%s\n' '------------------------------------------------------------------'
printf '通过 %d | 失败 %d | 警告 %d\n' "$PASS_CNT" "$FAIL_CNT" "$WARN_CNT"
if [ "$FAIL_CNT" -eq 0 ]; then printf 'UI_BASELINE_PASS\n'; exit 0; fi
printf 'UI_BASELINE_FAIL\n'
exit 1
