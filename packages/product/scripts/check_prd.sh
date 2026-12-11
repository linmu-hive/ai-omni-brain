#!/bin/sh
# ============================================================================
# 产品套件 PRD 校验器（POSIX sh 零依赖版，与 check_prd.ps1 逐分支等价）
#
# 用法：sh check_prd.sh <PRD.md 路径>
# 退出码：0 = PRD_PASS；1 = 存在 FAIL（禁止交接）；2 = 参数/文件错误
# 判定依据：SKILL.md 第 3 节九节结构 + PM-02/03/04/05/06/07/08
# ============================================================================

LC_ALL=C.UTF-8
export LC_ALL

F="$1"
if [ -z "$F" ]; then
    printf '[ERROR] 用法: sh check_prd.sh <PRD.md 路径>\n'
    exit 2
fi
if [ ! -f "$F" ]; then
    printf '[ERROR] 文件不存在: %s\n' "$F"
    exit 2
fi

FAIL_CNT=0
WARN_CNT=0
PASS_CNT=0

p() { PASS_CNT=$((PASS_CNT + 1)); printf '[PASS] %s\n' "$1"; }
f() { FAIL_CNT=$((FAIL_CNT + 1)); printf '[FAIL] %s\n[FIX]  %s\n' "$1" "$2"; }
w() { WARN_CNT=$((WARN_CNT + 1)); printf '[WARN] %s\n' "$1"; }

has() { grep -q -E -- "$1" "$F" 2>/dev/null; }
cnt() { grep -o -E -- "$1" "$F" 2>/dev/null | wc -l | tr -d ' '; }

printf 'PRD 校验: %s\n' "$F"
printf '%s\n' '------------------------------------------------------------------'

# 1 占位符（IRON 零占位符）
if has '此处省略|其余类似|待补充|TODO:|FIXME|<!-- *补'; then
    f '存在占位符' '删除省略式写法，逐条写全；禁「其余类似」「待补充」'
else
    p '无占位符'
fi

# 2 九节结构（逐节判定）
sec() {
    KEY="$1"; DESC="$2"
    if has "$KEY"; then p "结构: $DESC"; else f "缺结构: $DESC" "补「$DESC」一节，见 references/prd-spec.md"; fi
}
sec '^#+[[:space:]]*.*(目标|范围)' '目标与范围'
sec '^#+[[:space:]]*(二|2|)[[:space:]]*.*(角色|用户画像|persona|Persona)' '角色'
sec '(需求条目|需求列表|用户故事)' '需求条目'
sec '(状态机|跃迁表|状态迁移)' '状态机跃迁表'
sec '(异常边界|边界场景|异常场景)' '五类异常边界'
sec '(验收标准|AC-|Acceptance)' '验收标准'
sec '(非功能|性能要求|NFR)' '非功能约束'
sec '(页面任务|页面清单|PAGE-)' '页面任务清单'

# 3 跃迁表五列
COL_OK=1
for c in 源状态 触发事件 守卫条件 目标状态 动作; do
    if ! has "$c"; then COL_OK=0; f "跃迁表缺列: $c" "补「$c」列；守卫条件须可判定（禁「条件满足」）"; fi
done
[ "$COL_OK" -eq 1 ] && p '跃迁表五列齐全'

# 4 五类异常边界
B_OK=1
check_b() {
    if has "$1"; then p "边界: $2"; else B_OK=0; f "缺边界: $2" "补「触发 / 预期 / 可观测」三行，见 prd-spec.md 第三节"; fi
}
check_b '并发' '并发重复'
check_b '超时|断网' '超时断网'
check_b '空数据|空态|无数据' '空数据'
check_b '越权|未授权|无权限' '越权'
check_b '状态回退|回退|反向流转' '状态回退'

# 5 AC 数量与编号
AC_N=$(cnt 'AC-[0-9]{2}')
if [ "$AC_N" -ge 3 ]; then
    p "验收标准编号: $AC_N 条 AC"
else
    f "验收标准不足（AC=${AC_N}，需 ≥3）" '每条验收标准写 AC-01、AC-02…，无编号视为无效需求（PM-05）'
fi

# 6 P0 数量（表格单元格计数）
P0_N=$(grep -c -E '\|[[:space:]]*P0[[:space:]]*\|' "$F" 2>/dev/null | tr -d ' ')
P0_N=${P0_N:-0}
if [ "$P0_N" -le 5 ]; then
    p "P0 条数: $P0_N（≤5）"
else
    f "P0 超限: $P0_N 条（≤5）" '先砍范围或合并同页功能，禁全部标 P0（PM-06）'
fi

# 7 out-of-scope
if has 'out-of-scope|范围外|不做什么|Out of Scope'; then
    p '范围外声明存在'
else
    f '缺范围外声明' '补「本期不做」至少 1 条具体功能（PM-02）'
fi

# 8 页面任务
PG_N=$(cnt 'PAGE-[0-9]{2}')
if [ "$PG_N" -ge 1 ]; then
    p "页面任务: $PG_N 个 PAGE-ID"
else
    f '缺 PAGE-ID 页面任务清单' '每个业务动作映射唯一 PAGE-ID（PM-08 / IRON-32）'
fi

# 9 状态机图（IRON-22）
if has 'stateDiagram'; then
    p '状态机图: Mermaid stateDiagram'
elif has '-->|──>|\+---\+'; then
    p '状态机图: ASCII'
else
    f '缺状态机图' '补 stateDiagram-v2，状态名与跃迁表逐字一致（IRON-22）'
fi

# 10 禁实现细节（PM-07）
if has 'CREATE TABLE|ALTER TABLE|@RestController|@Service|@Entity|public class|interface .*\{|SELECT \*|npm install|pip install'; then
    f '出现实现细节' '删建表/类名/注解/接口签名/依赖安装命令；PRD 只写业务（PM-07）'
else
    p '无实现细节'
fi

# 11 AC 行禁用词（主观断言）
SUBJ=$(grep -E 'AC-[0-9]{2}' "$F" 2>/dev/null | grep -c -E '尽快|尽量|友好|美观|合理|稳定|流畅|好用' 2>/dev/null | tr -d ' ')
if [ "${SUBJ:-0}" -eq 0 ]; then
    p 'AC 无主观词'
else
    f "AC 含主观词 $SUBJ 处" '改为阈值/集合/状态/文件式断言（PM-05 与 acceptance-ac.md 第三节）'
fi

# 12 版本与变更
if has 'v[0-9]+\.[0-9]+|版本'; then
    p '版本号存在'
else
    w '未发现版本号（建议 v1.0）'
fi

printf '%s\n' '------------------------------------------------------------------'
printf '通过 %d | 失败 %d | 警告 %d\n' "$PASS_CNT" "$FAIL_CNT" "$WARN_CNT"
if [ "$FAIL_CNT" -eq 0 ]; then
    printf 'PRD_PASS\n'
    exit 0
fi
printf 'PRD_FAIL\n'
exit 1
