#!/bin/sh
# selftest_qa.sh — 测试包夹具（QA_REPORT 5 例 + UI 基线 4 例 + 同步漂移 1 例）
# 用法：sh selftest_qa.sh
LC_ALL=C.UTF-8
export LC_ALL

DIR=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$DIR/../../.." && pwd)
CHK_QA="$DIR/check_qa_report.sh"
CHK_UI="$DIR/check_ui_baseline.sh"
SYNC="$REPO/scripts/sync_packages.sh"
BASE="${TMPDIR:-/tmp}/qa-selftest.$$"
PASS_CNT=0
FAIL_CNT=0
CASE=""

mk_qa() {
    CASE="$BASE/qa_$1"
    mkdir -p "$CASE"
    F="$CASE/QA_REPORT.md"
    rm -f "$F"
    cat > "$F" <<'EOF'
# QA_REPORT 用户管理 rev1

## 一、用例矩阵
| 用例 ID | 维度 | 前置条件 | 操作步骤 | 预期结果 | 实际结果 | 判定 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| TC-USER-01 | 需求 AC-01 | 已登录 | 打开列表 | <=20 行 | 20 行 | PASS |
| TC-USER-02 | 边界 越权 | 只读用户 | 调创建接口 | 403 | 403 | PASS |
| TC-USER-03 | 状态迁移 | 待启用 | 启用 | 已启用 | 已启用 | PASS |

## 二、覆盖率统计
覆盖率: 100%
需求 12/12；接口 8/8；状态迁移 3/3；边界 5/5；四态 4/4。
输入契约：PRD.md 的 AC-NN；状态机跃迁表；ARCH_CONTRACT.md 接口清单；UI_SPEC.md 四态文案。
AC 总数 3；关联用例 3；孤儿 AC 0；孤儿 TC 0；已执行 3；未执行 0。
AC-01 -> TC-USER-01
AC-02 -> TC-USER-03
AC-03 -> TC-USER-02
代码行覆盖：新增 92%、变更 85%。

## 三、边界用例与回归验证
五类边界逐类登记；回归覆盖用户模块与角色上下游。

## 四、UI 四态证据
Loading/Empty/Error/Success 各附截图路径与请求响应。

## 五、技术栈规范与注释核查结论
按 Java 分片核查 IRON-11/12 与 R1/R2，注释四层齐全。

## 六、缺陷清单与误报记录
CODE_DEFECT 1 条，复跑 2 次（清缓存/换数据），证据见 logs/defect-01.txt。
SPEC_DEFECT 已走裁决，REFEREE.md 五节齐全，Notify: pm,arch,dev。

## 七、放行结论
结论 DONE，报告路径给出且命中证据可查。

```mermaid
flowchart LR
  A[用例矩阵] --> B[覆盖率] --> C[放行结论]
```
EOF
}

mk_ui() {
    CASE="$BASE/ui_$1"
    mkdir -p "$CASE"
    F="$CASE/UI_TEST_REPORT.md"
    rm -f "$F"
    cat > "$F" <<'EOF'
# UI_TEST_REPORT 用户管理 rev1

## 1 模式与基线
模式 VISUAL_REGRESSION；file_key=AbCdEf123；version=738291045；变更单 CR-2026-12-01。
基线清单 UI_TEST_BASELINE.md；Figma 路径 figma.com/design/AbCdEf123/管理后台。
| PAGE-ID | 帧名 | node-id | 状态 | 断点 | 导出文件 |
| PAGE-03 | PAGE-03__list__empty__1440 | 12-345 | Empty | 1440 | PAGE-03__list__empty__1440__1x.png |
| PAGE-03 | PAGE-03__list__loading__1440 | 12-346 | Loading | 1440 | PAGE-03__list__loading__1440__2x.png |

## 2 验收维度矩阵
token 映射表：color/primary/default <-> --color-primary 同名同值。
| 维度 | 判定 | 证据 |
| PASS | PASS | e01.png |
| PASS | PASS | e02.png |
| PASS | PASS | e03.png |
| PASS | PASS | e04.png |
| PASS | PASS | e05.png |
| PASS | PASS | e06.png |
| PASS | PASS | e07.png |
| PASS | PASS | e08.png |
| PASS | PASS | e09.png |
| PASS | PASS | e10.png |
| PASS | PASS | e11.png |

## 3 视觉回归实测
全页像素差异 0.05% ≤ 0.10%；单区块 0.12% ≤ 0.30%；元素位置偏移 1px；ΔE2000 1.2 ≤ 2.0。
字体四值精确匹配；圆角/阴影精确匹配；间距 token 取整 1px。
遮罩清单：动态区时间戳、随机头像；遮罩面积 8% < 20%。
截图 1440×900，PNG，@1x 主比 @2x 核查，关动画固定字体。

## 4 a11y 与跨浏览器
对比度 4.8:1 ≥ 4.5:1，aria 与键盘可达；Chrome 100+ / Edge 100+ 通过。

## 5 缺陷清单
无 CODE_DEFECT；复跑 2 次一致。

## 6 结论
UI_TEST_PASS

```mermaid
flowchart LR
  F[Figma 基线] --> E[导出] --> D[比对] --> R[结论]
```
EOF
}

expect() {
    NAME="$1"; CHK="$2"; EXPECT="$3"
    OUT=$(sh "$CHK" "$F" 2>&1)
    LAST=$(printf '%s\n' "$OUT" | tail -n 1)
    case "$LAST" in *PASS) ACT=PASS ;; *) ACT=FAIL ;; esac
    if [ "$ACT" = "$EXPECT" ]; then
        PASS_CNT=$((PASS_CNT + 1)); printf '[OK]   %-32s -> %s\n' "$NAME" "$ACT"
    else
        FAIL_CNT=$((FAIL_CNT + 1)); printf '[BAD]  %-32s -> 期望%s 实际%s\n' "$NAME" "$EXPECT" "$ACT"
        printf '%s\n' "$OUT" | grep '^\[FAIL\]' | sed 's/^/       /'
    fi
}

printf '测试包夹具\n'
printf '%s\n' '----------------------------------------'

mk_qa t1; expect "QA 正向：七节齐全" "$CHK_QA" PASS
mk_qa t2; sed 's/覆盖率: 100%/覆盖率: 未达标/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "QA 反向：覆盖率未达标" "$CHK_QA" FAIL
mk_qa t3; sed 's/复跑 2 次/只跑一次/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "QA 反向：缺二次复跑" "$CHK_QA" FAIL
mk_qa t4; sed 's/REFEREE.md 五节齐全，Notify: pm,arch,dev/无同步/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "QA 反向：裁决未同步" "$CHK_QA" FAIL
mk_qa t5; sed 's/| 判定 |/| 结果 |/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "QA 反向：R10 缺判定列" "$CHK_QA" FAIL
mk_qa t6; sed 's/孤儿 AC 0/孤儿 AC 1/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "QA 反向：孤儿 AC 非 0" "$CHK_QA" FAIL
mk_qa t7; sed '/输入契约：/d' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "QA 反向：缺输入契约" "$CHK_QA" FAIL

mk_ui u1; expect "UI 正向：基线三件套齐" "$CHK_UI" PASS
mk_ui u2; sed 's/version=738291045/version=latest/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "UI 反向：版本写 latest" "$CHK_UI" FAIL
mk_ui u3; sed 's/遮罩清单：动态区时间戳、随机头像；遮罩面积 8% < 20%。/环境已固定。/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
expect "UI 反向：缺遮罩清单" "$CHK_UI" FAIL
mk_ui u4; printf '\nFIGMA_TOKEN=figd_abc123def456\n' >> "$F"
expect "UI 反向：凭据落文件" "$CHK_UI" FAIL

# 同步漂移与自愈
TARGET="$REPO/packages/qa/references/test-cases.md"
printf '\n<!-- drift -->\n' >> "$TARGET"
OUT=$(sh "$SYNC" --check 2>&1)
if printf '%s' "$OUT" | grep -q 'SYNC_DRIFT'; then ACT=DRIFT; else ACT=OK; fi
if [ "$ACT" = DRIFT ]; then
    PASS_CNT=$((PASS_CNT + 1)); printf '[OK]   %-32s -> %s\n' "同步：漂移被检出" "DRIFT"
else
    FAIL_CNT=$((FAIL_CNT + 1)); printf '[BAD]  %-32s -> 未检出漂移\n' "同步：漂移被检出"
fi
sh "$SYNC" > /dev/null 2>&1
OUT=$(sh "$SYNC" --check 2>&1)
if printf '%s' "$OUT" | grep -q 'SYNC_OK'; then
    PASS_CNT=$((PASS_CNT + 1)); printf '[OK]   %-32s -> %s\n' "同步：重跑后零漂移" "SYNC_OK"
else
    FAIL_CNT=$((FAIL_CNT + 1)); printf '[BAD]  %-32s -> 未恢复\n' "同步：重跑后零漂移"
fi

printf '%s\n' '----------------------------------------'
printf '通过 %d / %d\n' "$PASS_CNT" "$((PASS_CNT + FAIL_CNT))"
rm -rf "$BASE" 2>/dev/null || true
[ "$FAIL_CNT" -eq 0 ] || exit 1
