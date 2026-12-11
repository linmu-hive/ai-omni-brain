#!/bin/sh
# 排障族夹具自测：B2-DIAG 正向 PASS / 反向 FAIL
# 用法: sh selftest_debug.sh
set -u
LC_ALL=C.UTF-8
export LC_ALL
SH_DIR=$(cd "$(dirname "$0")" && pwd)
VALIDATOR="$SH_DIR/validate_pipeline.sh"
BASE="${TMPDIR:-/tmp}/omni-debug-selftest.$$"
PASS_CNT=0; FAIL_CNT=0

mkcase() {
    CASE="$BASE/$1"; PROJ="$CASE/proj"; ART="$CASE/art/proj"
    mkdir -p "$PROJ/.ai-workflow" "$ART/.ai-workflow"
    printf 'Artifact_Dir: %s\n' "$ART" > "$PROJ/.ai-workflow/POINTER.md"
    printf '%s\n' '.ai-workflow/' > "$PROJ/.gitignore"
    cat > "$ART/.ai-workflow/CONTEXT_BUS.md" <<EOF
# Context Bus
- **Current_State**: \`TODO\`
- **Active_Task_ID**: \`TASK-01\`
- **Last_Actor**: \`role-debug\`
- **Modified_Files**: \`${3:-NONE}\`
- **Blocking_Issues**: \`NONE\`
- **Artifact_Dir**: \`$ART\`
- **Self_Verify**: \`PENDING\`
- **Arch_Accept**: \`PENDING\`
- **Coverage**: \`NONE\`
- **Notify**: \`NONE\`
- **Commit_Authorized**: \`false\`
- **Task_Type**: \`$2\`
- **Seen_Seq**: \`0\`
EOF
    printf '# TRACE\n\n| 时间 | From | To | Gate |\n| :-- | :-- | :-- | :-- |\n' > "$ART/.ai-workflow/TRACE.md"
}

bug_report_ok() {
    cat > "$ART/BUG_REPORT.md" <<'EOF'
# BUG_REPORT 支付回调重复入账

## 1 现象与定级
现象：回调接口 5xx 后重试导致重复入账。定级 `SEV-2`，首报五问已答。
第一异常点：回调幂等校验前即写入流水。

## 2 止损与恢复
动作：关闭自动重试开关并回滚 v1.4.2。回退方式：`git revert` + 开关置 false，耗时 6 分钟。

## 3 最小复现
重放同一 `notify_id` 两次，第二条重复写入。

## 4 证据链与时间线
E1 复现成功；E2 日志 `notify_id=N1` 两条流水。

## 5 根因链
| 假设 | 支撑证据 | 反证条件 | 验证命令 | 结论 |
| :-- | :-- | :-- | :-- | :-- |
| H1 时钟偏移 | 无 | 双机 NTP 一致则假 | `ntpq -p` | 假 |

```mermaid
flowchart TD
    A[回调重试] --> B[无幂等校验]
    B --> C[重复入账]
```

根因分类：`CODE_DEFECT`（E2）

## 6 影响面
同源扫描：3 个回调入口，1 个受影响。

## 7 修复方案
加唯一键 + 幂等表；副作用为写放大；回滚方式为删唯一键。

## 8 回归范围
AC-03 支付回调、重复通知、并发同单。

## 9 结论与遗留风险
结论：幂等缺失。遗留：补监控告警阈值。
EOF
}

postmortem_ok() {
    cat > "$ART/POSTMORTEM.md" <<'EOF'
# POSTMORTEM 支付重复入账

## 1 摘要
重试导致重复入账 12 分钟。

## 2 影响量化
影响 37 笔订单，金额偏差 1,240 元，已冲正。

## 3 时间线
发现 10:02 → 首报 10:05 → 定级 10:06 → 止损 10:11 → 定位 10:40 → 修复 11:20 → 验证 11:50 → 关单 12:00。

## 4 根因链
```mermaid
flowchart TD
    A[重试] --> B[无幂等] --> C[重复入账]
```
分类 `CODE_DEFECT`，等级 E2。

## 5 处置评价
做对：5 分钟内回滚。慢了：定位依赖人工 grep。

## 6 改进项
| 动作 | 负责人 | 截止 | 验收标准 | 复验方式 |
| :-- | :-- | :-- | :-- | :-- |
| 回调加唯一键并补并发用例 | 张某 | 12-20 | 重放 100 次 0 重复 | QA 回归 TC-07 |
EOF
}

check() {
    NAME="$1"; EXPECT="$2"; shift 2
    OUT=$(cd "$PROJ" && AI_OMNI_ARTIFACT_HOME="$BASE/art" sh "$VALIDATOR" "$PROJ" 2>&1)
    LINE=$(echo "$OUT" | grep 'B2-DIAG')
    if echo "$LINE" | grep -q 'FAIL'; then ACTUAL=FAIL; else ACTUAL=PASS; fi
    if [ "$ACTUAL" = "$EXPECT" ]; then
        PASS_CNT=$((PASS_CNT+1)); printf '[OK]   %-28s -> %s\n' "$NAME" "$ACTUAL"
    else
        FAIL_CNT=$((FAIL_CNT+1)); printf '[BAD]  %-28s -> 期望%s 实际%s | %s\n' "$NAME" "$EXPECT" "$ACTUAL" "$LINE"
    fi
}

# 1 正向：SEV-2 全要素 + POSTMORTEM
mkcase t1 BUGFIX
bug_report_ok; postmortem_ok
check "BUGFIX 全要素+复盘" PASS

# 2 反向：缺 SEV 定级
mkcase t2 BUGFIX
bug_report_ok; postmortem_ok
sed -i 's/`SEV-2`//' "$ART/BUG_REPORT.md"
check "缺 SEV 定级" FAIL

# 3 反向：缺止损/回退
mkcase t3 BUGFIX
bug_report_ok; postmortem_ok
sed -i 's/## 2 止损与恢复/## 2 恢复记录/' "$ART/BUG_REPORT.md"
check "缺止损段" FAIL

# 4 反向：缺第一异常点
mkcase t4 BUGFIX
bug_report_ok; postmortem_ok
sed -i 's/第一异常点/最外层报错点/' "$ART/BUG_REPORT.md"
check "缺第一异常点" FAIL

# 5 反向：缺假设矩阵反证
mkcase t5 BUGFIX
bug_report_ok; postmortem_ok
sed -i 's/反证条件/描述/; s/验证命令/备注/' "$ART/BUG_REPORT.md"
check "假设无验证" FAIL

# 6 反向：SEV-2 缺 POSTMORTEM
mkcase t6 BUGFIX
bug_report_ok
check "SEV-2 缺复盘" FAIL

# 7 反向：复盘含空项改进
mkcase t7 BUGFIX
bug_report_ok; postmortem_ok
sed -i 's/回调加唯一键并补并发用例/加强监控/' "$ART/POSTMORTEM.md"
check "复盘空项" FAIL

# 8 反向：根因分类缺失
mkcase t8 BUGFIX
bug_report_ok; postmortem_ok
sed -i 's/`CODE_DEFECT`（E2）/综合原因（E2）/' "$ART/BUG_REPORT.md"
check "无根因六分类" FAIL

# 9 反向：缺逻辑图
mkcase t9 BUGFIX
bug_report_ok; postmortem_ok
sed -i '/```mermaid/,/```/d' "$ART/BUG_REPORT.md"
check "缺根因链图" FAIL

# 10 正向：SEV-3 无需复盘
mkcase t10 BUGFIX
bug_report_ok
sed -i 's/`SEV-2`/`SEV-3`/' "$ART/BUG_REPORT.md"
check "SEV-3 不需复盘" PASS

# 11 反向：ANALYSIS 改源码
mkcase t11 ANALYSIS "src/main/App.java"
cat > "$ART/ANALYSIS_REPORT.md" <<'EOF'
# ANALYSIS_REPORT

## 1 目标
## 2 领域
## 3 状态
## 4 规则 RULE-01
## 5 数据流
## 6 边界
## 7 结论

```mermaid
stateDiagram-v2
    [*] --> 待支付
    待支付 --> 已支付
```
EOF
check "ANALYSIS 改源码" FAIL

echo "----------------------------------------"
echo "通过 $PASS_CNT / 失败 $FAIL_CNT"
echo "夹具目录: $BASE （确认无误后可手动清理）"
[ "$FAIL_CNT" -eq 0 ]
