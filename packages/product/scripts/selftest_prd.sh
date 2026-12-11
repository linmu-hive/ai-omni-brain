#!/bin/sh
# selftest_prd.sh — 产品套件 check_prd.sh 夹具（正向 1 + 反向 7）
# 用法：sh selftest_prd.sh
LC_ALL=C.UTF-8
export LC_ALL

DIR=$(cd "$(dirname "$0")" && pwd)
CHK="$DIR/check_prd.sh"
BASE="${TMPDIR:-/tmp}/pm-selftest.$$"
PASS_CNT=0
FAIL_CNT=0

mk_file() {
    CASE="$BASE/$1"
    mkdir -p "$CASE"
    F="$CASE/PRD.md"
    rm -f "$F"
    cat > "$F" <<'EOF'
# PRD 用户管理 v1.0

## 1 目标与范围
让租户管理员自助维护账号。本期做：用户列表、新建、编辑。
out-of-scope：不做批量导入、不做审批流。

## 2 角色
- 租户管理员：目标 管账号；痛点 现在找运维改；触发 入职/离职。
- 只读审计员：目标 查操作；痛点 无入口；触发 月度检查。

## 3 需求条目
| ID | 描述 | 角色 | 优先级 |
| :--- | :--- | :--- | :--- |
| R-01 | 查看用户列表 | 租户管理员 | P0 |
| R-02 | 新建用户 | 租户管理员 | P0 |
| R-03 | 编辑用户 | 租户管理员 | P1 |

## 4 业务状态机跃迁表
| 源状态 | 触发事件 | 守卫条件 | 目标状态 | 动作 |
| :--- | :--- | :--- | :--- | :--- |
| 待启用 | 管理员启用 | 角色=租户管理员 且 手机号非空 | 已启用 | 写审计、发通知 |
| 已启用 | 管理员禁用 | 角色=租户管理员 且 非本人 | 已禁用 | 清会话、写审计 |
| 已禁用 | 管理员启用 | 角色=租户管理员 | 已启用 | 写审计 |

## 5 五类异常边界
### 并发重复
触发：1 秒内两次提交。预期：只落一条。可观测：列表 1 条、审计 1 条。
### 超时断网
触发：提交 30s 无响应。预期：提示结果未知并可查。可观测：状态可查、无脏数据。
### 空数据
触发：新租户无用户。预期：Empty 文案 + 新建入口。可观测：出现 Empty 区。
### 越权
触发：改 URL 访问他人用户。预期：拒绝且不泄露存在性。可观测：403 + 审计。
### 状态回退
触发：已禁用用户再禁用。预期：提示当前状态。可观测：状态不变。

## 6 验收标准
- AC-01 给定租户管理员，当打开用户页，则列表返回 ≤ 20 行且首屏 LCP ≤ 2.5s。
- AC-02 给定必填项为空，当提交新建，则逐字段提示且不产生记录。
- AC-03 给定已存在用户名，当提交新建，则提示「用户名已存在」且列表条数不变。
- AC-04 给定只读审计员，当访问新建按钮，则按钮不渲染且接口返回 403。

## 7 非功能约束
性能：列表接口 p95 ≤ 300ms；首屏 LCP ≤ 2.5s。
安全：手机号展示 138****8000；密码 bcrypt cost ≥ 10。
兼容：Chrome 100+ / Edge 100+，1440×900 与 1920×1080。
可访问性：正文对比度 ≥ 4.5:1；全部操作可键盘完成。

## 8 页面任务清单
| PAGE-ID | 主任务 | 动作 | 角色 | 成功可见结果 |
| :--- | :--- | :--- | :--- | :--- |
| PAGE-01 | 本页让租户管理员查看用户 | 查询/筛选 | 租户管理员 | 列表按条件刷新 |
| PAGE-02 | 本页让租户管理员新建用户 | 填写/提交 | 租户管理员 | 抽屉关闭、列表 +1 行 |
| PAGE-03 | 本页让租户管理员编辑用户 | 修改/保存 | 租户管理员 | 行内字段更新 |

## 9 状态机图
```mermaid
stateDiagram-v2
  [*] --> 待启用
  待启用 --> 已启用: 管理员启用
  已启用 --> 已禁用: 管理员禁用
  已禁用 --> 已启用: 管理员启用
```
EOF
}

run() {
    NAME="$1"
    EXPECT="$2"
    OUT=$(sh "$CHK" "$F" 2>&1)
    if printf '%s' "$OUT" | tail -n 1 | grep -q 'PRD_PASS'; then ACT=PASS; else ACT=FAIL; fi
    if [ "$ACT" = "$EXPECT" ]; then
        PASS_CNT=$((PASS_CNT + 1))
        printf '[OK]   %-30s -> %s\n' "$NAME" "$ACT"
    else
        FAIL_CNT=$((FAIL_CNT + 1))
        printf '[BAD]  %-30s -> 期望%s 实际%s\n' "$NAME" "$EXPECT" "$ACT"
        printf '%s\n' "$OUT" | grep '^\[FAIL\]' | sed 's/^/       /'
    fi
}

printf '产品套件 check_prd 夹具\n'
printf '%s\n' '----------------------------------------'

mk_file t1
run "正向：完整 PRD" PASS

mk_file t2
sed 's/守卫条件/条件/g' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
run "反向：跃迁表缺守卫条件" FAIL

mk_file t3
sed 's/### 越权/### 权限/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
run "反向：缺越权边界" FAIL

mk_file t4
sed 's/out-of-scope：不做批量导入、不做审批流。/本期范围见上。/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
run "反向：缺范围外声明" FAIL

mk_file t5
printf '\nCREATE TABLE t_user (id bigint);\n' >> "$F"
run "反向：含实现细节" FAIL

mk_file t6
sed 's/则逐字段提示且不产生记录。/则体验友好且不产生记录。/' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
run "反向：AC 含主观词" FAIL

mk_file t7
sed 's/PAGE-/PG-/g' "$F" > "$F.tmp" && mv "$F.tmp" "$F"
run "反向：缺 PAGE-ID" FAIL

mk_file t8
cat >> "$F" <<'EOF'
| R-04 | 导出用户 | 租户管理员 | P0 |
| R-05 | 批量导入 | 租户管理员 | P0 |
| R-06 | 审批流 | 租户管理员 | P0 |
| R-07 | 数据看板 | 租户管理员 | P0 |
EOF
run "反向：P0 超 5 条" FAIL

printf '%s\n' '----------------------------------------'
printf '通过 %d / %d\n' "$PASS_CNT" "$((PASS_CNT + FAIL_CNT))"
rm -rf "$BASE" 2>/dev/null || true
[ "$FAIL_CNT" -eq 0 ] || exit 1
