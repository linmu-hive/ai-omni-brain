#!/bin/sh
# 存量认知族夹具自测：B1-RECON 与 B2-CODE(IRON-27) 判定
# 用法: sh selftest_recon.sh
set -u
LC_ALL=C.UTF-8
export LC_ALL
SH_DIR=$(cd "$(dirname "$0")" && pwd)
VALIDATOR="$SH_DIR/validate_pipeline.sh"
BASE="${TMPDIR:-/tmp}/omni-recon-selftest.$$"
PASS_CNT=0; FAIL_CNT=0
SSOT="$BASE/ssot"

mkcase() {
    CASE="$BASE/$1"; PROJ="$CASE/proj"; ART="$CASE/art/proj"; SSOT="$CASE/ssot"
    mkdir -p "$PROJ/.ai-workflow" "$ART/.ai-workflow" "$SSOT/memory"
    printf 'Artifact_Dir: %s\nSlug: %s\nProject_Root: %s\nHash8: deadbeef\nSchema: 1\n' "$ART" "proj" "$PROJ" > "$PROJ/.ai-workflow/POINTER.md"
    printf '%s\n' '.ai-workflow/' > "$PROJ/.gitignore"
    printf '# Project Profile\n- **Root**: `%s`\n- **Mode**: `%s`\n- **Languages**: `[java]`\n- **Databases**: `[mysql]`\n- **Middleware**: `[]`\n- **Active_Skills**: `lang-java-core`\n- **Ops_Target**: `NONE`\n' "$PROJ" "$2" > "$SSOT/memory/deadbeef-proj.md"
    cat > "$ART/.ai-workflow/CONTEXT_BUS.md" <<EOF
# Context Bus
- **Current_State**: \`$3\`
- **Active_Task_ID**: \`TASK-01\`
- **Last_Actor**: \`role-recon\`
- **Modified_Files**: \`${4:-NONE}\`
- **Blocking_Issues**: \`NONE\`
- **Artifact_Dir**: \`$ART\`
- **Self_Verify**: \`PENDING\`
- **Arch_Accept**: \`PENDING\`
- **Coverage**: \`NONE\`
- **Notify**: \`NONE\`
- **Commit_Authorized**: \`false\`
- **Task_Type**: \`FEATURE\`
- **Seen_Seq**: \`0\`
EOF
    printf '# TRACE\n\n| 时间 | From | To | Gate |\n| :-- | :-- | :-- | :-- |\n' > "$ART/.ai-workflow/TRACE.md"
}

recon_ok() {
    cat > "$ART/PROJECT_MAP.md" <<'EOF'
# PROJECT_MAP 订单服务

## 1 形态与边界
Java 单体，三层结构。

## 2 模块依赖
```mermaid
flowchart LR
    A[web] --> B[service]
    B --> C[dao]
```

## 3 入口清单
HTTP 6 个（鉴权 JWT）、定时任务 2 个、MQ 消费者 1 个。

## 4 数据与状态
表 12 张，订单状态 0/1/2/3。

## 5 契约与约定
统一返回体 `code/msg/data`，错误码段位 1xxxx。

## 6 关键链路
下单：web -> service -> dao -> mysql。
EOF
    cat > "$ART/PITFALL_REGISTER.md" <<'EOF'
# PITFALL_REGISTER

| ID | 位置 | 类型 | 证据 | 触发条件 | 影响面 | 处置 |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| P-01 | `[OrderService.java:88]` | 3 硬编码 | `timeout=3000` 写死 | 下游慢时全量超时 | 下单失败率 | `BLOCK` |
| P-02 | `[PayDao.java:42]` | 11 事务边界 | catch 后提交 | 支付回调异常 | 数据不一致 | `DEFER` |
EOF
    cat > "$ART/IMPACT_MATRIX.md" <<'EOF'
# IMPACT_MATRIX

| 变更点 | 影响对象 | 层 | 影响类型 | 兼容性 | 证据 | 结论 |
| :-- | :-- | :-- | :-- | :-- | :-- | :-- |
| 订单状态新增 4 | 前端列表/报表 | 契约 | S签名 | 需兼容改造 | `[OrderDTO.java:12]` | 需保护 |
| 状态字段扩展 | 订单表 | 数据 | W写 | 兼容 | `[order.sql:30]` | 放行 |
| 新增配置项 | 配置中心 | 配置 | R读 | 兼容 | `[app.yml:9]` | 放行 |
| 缓存 key 变更 | Redis | 运行时 | W写 | 破坏 | `[CacheKey.java:7]` | 阻断 |
| 调用方 3 处 | service | 代码 | R读 | 兼容 | `[OrderService.java:88]` | 放行 |
EOF
}

check() {
    NAME="$1"; KEY="$2"; EXPECT="$3"
    OUT=$(cd "$PROJ" && AI_OMNI_SSOT="$SSOT" AI_OMNI_ARTIFACT_HOME="$BASE/art" sh "$VALIDATOR" "$PROJ" 2>&1)
    LINE=$(echo "$OUT" | grep "$KEY")
    if echo "$LINE" | grep -q 'FAIL'; then ACTUAL=FAIL
    elif echo "$LINE" | grep -q 'SKIP'; then ACTUAL=SKIP
    else ACTUAL=PASS; fi
    if [ "$ACTUAL" = "$EXPECT" ]; then
        PASS_CNT=$((PASS_CNT+1)); printf '[OK]   %-30s -> %s\n' "$NAME" "$ACTUAL"
    else
        FAIL_CNT=$((FAIL_CNT+1)); printf '[BAD]  %-30s -> 期望%s 实际%s | %s\n' "$NAME" "$EXPECT" "$ACTUAL" "$LINE"
    fi
}

mkcase t1 INCREMENTAL NEW; recon_ok
check "三产物齐全" "B1-RECON" PASS

mkcase t2 INCREMENTAL NEW
check "未测绘 NEW 态" "B1-RECON" PASS
mkcase t3 INCREMENTAL TODO "src/Demo.java"
check "TODO 态缺测绘(拦截)" "B1-RECON" FAIL
check "改源码缺 PROJECT_MAP" "B2-CODE" FAIL

mkcase t4 INCREMENTAL NEW; recon_ok; printf '# PITFALL_REGISTER\n\n（尚未登记）\n' > "$ART/PITFALL_REGISTER.md"
check "坑表为空/未登记" "B1-RECON" FAIL

mkcase t5 INCREMENTAL NEW; recon_ok
sed -i 's/`BLOCK`/待定/; s/`DEFER`/以后再说/' "$ART/PITFALL_REGISTER.md"
check "处置非四策略" "B1-RECON" FAIL

mkcase t6 INCREMENTAL NEW; recon_ok
grep -v '| 配置 |' "$ART/IMPACT_MATRIX.md" | grep -v '| 运行时 |' | grep -v '| 契约 |' > "$ART/_im.tmp" && cat "$ART/_im.tmp" > "$ART/IMPACT_MATRIX.md"
check "影响层覆盖不足" "B1-RECON" FAIL

mkcase t7 INCREMENTAL NEW; recon_ok
sed -i 's/`\[OrderService.java:88\]`/OrderService.java/; s/`\[PayDao.java:42\]`/PayDao.java/' "$ART/PITFALL_REGISTER.md"
check "坑表缺文件行号" "B1-RECON" FAIL

mkcase t8 0-TO-1 NEW
check "0-TO-1 跳过测绘" "B1-RECON" SKIP

echo "----------------------------------------"
echo "通过 $PASS_CNT / 失败 $FAIL_CNT"
echo "夹具目录: $BASE （确认无误后可手动清理）"
[ "$FAIL_CNT" -eq 0 ]
