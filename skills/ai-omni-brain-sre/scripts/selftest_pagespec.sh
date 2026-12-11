#!/bin/sh
# selftest_pagespec.sh — IRON-32/33 夹具（页面规格 + 多租户隔离，7 例）
# 用法：sh selftest_pagespec.sh
LC_ALL=C.UTF-8
export LC_ALL

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
VALIDATOR="$SCRIPT_DIR/validate_pipeline.sh"
BASE="${TMPDIR:-/tmp}/omni-page-selftest.$$"
PASS_CNT=0
FAIL_CNT=0

mk() {
    CASE="$BASE/$1"
    PROJ="$CASE/proj"
    ART="$CASE/art/proj"
    mkdir -p "$PROJ/.ai-workflow" "$ART" "$CASE/ssot/memory"
    printf 'Artifact_Dir: %s\nSlug: proj\nProject_Root: %s\nHash8: deadbeef\nSchema: 1\n' "$ART" "$PROJ" > "$PROJ/.ai-workflow/POINTER.md"
    printf '.ai-workflow/\n' > "$PROJ/.gitignore"
    printf '%s\n' '# demo' '' 'clean' > "$PROJ/README.md"
}

spec() {
    cat > "$ART/UI_SPEC.md" <<'EOF'
# UI_SPEC 用户管理

## 页面清单
| PAGE-ID | 路由 | 主任务 | 角色 | 权限点 |
| :--- | :--- | :--- | :--- | :--- |
| PAGE-01 | /sys/user | 本页让租户管理员维护用户账号 | 租户管理员 | sys:user:list |

## 一页一职
主区块 2 个；主列表 1 个；首屏主操作 4 个；默认筛选 3 个。

## 线框
```text
┌ PAGE-01 用户管理 ┐
│ [B1] 筛选 + 主列表 │
│ [B2] 新建抽屉       │
└───────────────────┘
```

## 七要素
Loading / Empty / Error / Success 四态文案齐全；中性灰阶 + 单一主色；提交防连点 + 幂等 Token。

## 性能预算
首屏 LCP ≤ 2.5s；列表接口 p95 ≤ 300ms。
EOF
}

arch() {
    cat > "$ART/ARCH_CONTRACT.md" <<'EOF'
# ARCH_CONTRACT

## 边界
幂等 Token、越权防护、缓存穿透防护三项齐备。

```mermaid
graph LR
  A[Controller] --> B[Service] --> C[Repository]
```
EOF
    cat > "$ART/SCHEMA.md" <<'EOF'
# SCHEMA

```mermaid
erDiagram
  SYS_USER ||--o{ SYS_ROLE : has
```
EOF
}

check() {
    NAME="$1"
    BRANCH="$2"
    EXPECT="$3"
    OUT=$(AI_OMNI_SSOT="$CASE/ssot" AI_OMNI_ARTIFACT_HOME="$CASE/art" sh "$VALIDATOR" "$PROJ" 2>&1)
    LINE=$(printf '%s\n' "$OUT" | grep "$BRANCH")
    if printf '%s' "$LINE" | grep -q 'FAIL'; then
        ACT=FAIL
    elif printf '%s' "$LINE" | grep -q 'SKIP'; then
        ACT=SKIP
    else
        ACT=PASS
    fi
    if [ "$ACT" = "$EXPECT" ]; then
        PASS_CNT=$((PASS_CNT + 1))
        printf '[OK]   %-34s %-10s -> %s\n' "$NAME" "$BRANCH" "$ACT"
    else
        FAIL_CNT=$((FAIL_CNT + 1))
        printf '[BAD]  %-34s %-10s -> 期望%s 实际%s | %s\n' "$NAME" "$BRANCH" "$EXPECT" "$ACT" "$LINE"
    fi
}

echo "IRON-32 / IRON-33 夹具"
echo "----------------------------------------"

# t1 正向：UI 规格与架构齐全
mk t1; spec; arch
check "规格齐全（非多租户）" "B1-UI" PASS
check "架构齐全（非多租户）" "B1-ARCH" PASS

# t2 缺页面清单
mk t2; spec; arch
python -c "
import sys
p=sys.argv[1]
s=open(p,encoding='utf-8').read().replace('## 页面清单','## 页面').replace('PAGE-01','P-01')
open(p,'w',encoding='utf-8',newline='').write(s)
" "$ART/UI_SPEC.md"
check "缺页面清单 PAGE-ID" "B1-UI" FAIL

# t3 缺线框
mk t3; spec; arch
python -c "
import sys
p=sys.argv[1]
s=open(p,encoding='utf-8').read().replace('## 线框','## 结构').replace('┌','[').replace('┐',']').replace('└','[').replace('┘',']').replace('│','|').replace('─','-')
open(p,'w',encoding='utf-8',newline='').write(s)
" "$ART/UI_SPEC.md"
check "缺 ASCII 线框" "B1-UI" FAIL

# t4 缺密度约束
mk t4; spec; arch
python -c "
import sys
p=sys.argv[1]
s=open(p,encoding='utf-8').read().replace('## 一页一职','## 布局').replace('主区块','区块').replace('主列表','列表')
open(p,'w',encoding='utf-8',newline='').write(s)
" "$ART/UI_SPEC.md"
check "缺一页一职/密度" "B1-UI" FAIL

# t5 缺性能预算
mk t5; spec; arch
python -c "
import sys
p=sys.argv[1]
s=open(p,encoding='utf-8').read().replace('## 性能预算','## 其他').replace('LCP','首屏').replace('p95','响应')
open(p,'w',encoding='utf-8',newline='').write(s)
" "$ART/UI_SPEC.md"
check "缺性能预算" "B1-UI" FAIL

# t6 多租户但架构缺隔离方案
mk t6; spec; arch
printf '%s\n' '' '本系统为多租户 SaaS，一套部署服务多个客户组织。' >> "$ART/UI_SPEC.md"
check "多租户缺隔离方案" "B1-ARCH" FAIL

# t7 多租户齐全
mk t7; spec; arch
printf '%s\n' '' '本系统为多租户 SaaS。' >> "$ART/UI_SPEC.md"
printf '%s\n' '' '隔离模型：共享表 + tenant_id；数据访问层统一注入租户条件。' >> "$ART/ARCH_CONTRACT.md"
printf '%s\n' '' '业务表含 tenant_id BIGINT NOT NULL。' >> "$ART/SCHEMA.md"
check "多租户隔离齐全" "B1-ARCH" PASS

echo "----------------------------------------"
printf '通过 %d / %d\n' "$PASS_CNT" "$((PASS_CNT + FAIL_CNT))"
[ "$FAIL_CNT" -eq 0 ] || exit 1
