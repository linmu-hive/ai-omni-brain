# 执行可追溯性与分支落地合规判定

本文件回答两个问题：当前流程「执行到了哪个逻辑分支的哪个结构」，以及「该结构的落地是否符合要求」。所有判定必须基于磁盘上的物理文件与 grep 证据，禁止凭对话记忆断言。

## 0. 产物目录（一切判定的前提）

启动工作流后，全部产物与状态文件都在**外置产物目录**，不在业务项目根（IRON-17）：

```
<AI_OMNI_ARTIFACT_HOME>/<slug>/     默认 ~/.ai-omni-brain/artifacts/<slug>/
├── PRD.md UI_SPEC.md ARCH_CONTRACT.md SCHEMA.md TASK_BOARD.md
├── SELF_VERIFY.md ARCH_ACCEPT.md QA_REPORT.md REFEREE.md
├── db/*.sql
└── .ai-workflow/{CONTEXT_BUS.md, TRACE.md, .lock}
<项目根>/.ai-workflow/POINTER.md     唯一允许的项目根残留（五行 Key: Value）
```

解析顺序：读 POINTER 的 `Artifact_Dir:` → 否则扫描 `AI_OMNI_ARTIFACT_HOME` 下 `*-<basename>` 目录 → 仍未命中判 `MISSING`（工作流未启动）。详情见 `knowledge-base/common/artifacts-location.md`。

## 1. 执行轨迹文件 Schema：`<Artifact_Dir>/.ai-workflow/TRACE.md`

每次 FSM 状态变更，在更新 CONTEXT_BUS 的同时追加一行轨迹。总行数不限，只追加不覆写。格式为管道分隔的七列：

```
<序号> | <Unix秒> | <From_State> | <To_State> | <Actor> | <Task_ID> | <Gate_Result>
```

- `Gate_Result` 取值：`PASS` / `REJECT:<类别>` / `INIT`。
- `Actor` 为触发跃迁的 skill 名；`INIT` 行 Actor 填 `system`。
- 轨迹必须与 CONTEXT_BUS 的 `Current_State` 一致；不一致时以 TRACE 最后一行的 `To_State` 为准并报错修正。

示例：

```
1 | 1765362000 | INIT | UNPROFILED | system | NONE | INIT
2 | 1765362060 | UNPROFILED | NEW | 00-profiler | NONE | PASS
3 | 1765362200 | NEW | TODO | 00-tech-lead | TASK-01 | PASS
```

## 2. 逻辑分支全集（8 状态 → 14 个落地分支）

| 分支代号 | 状态 | 阶段 | 进入条件 | 唯一主责技能 | 结构产物 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| B0 | `UNPROFILED` | 定义 | 微档案不存在 | `00-profiler` | 微档案 + 产物目录 + POINTER |
| B1-PM | `NEW` | 定义 | 产物目录已建 | `role-pm` | PRD.md |
| B1-UI | `NEW` | 构建 | PRD 已落盘 | `role-ui` | UI_SPEC.md |
| B1-ARCH | `NEW` | 构建 | UI 规格已落盘 | `role-arch-0to1` 或 `role-guard-inc` | ARCH_CONTRACT.md / SCHEMA.md |
| B1-LEAD | `NEW` | 构建 | 架构契约已落盘 | `00-tech-lead` | TASK_BOARD.md |
| B2-CODE | `TODO` | 构建 | TASK_BOARD 有待办 | `lang-*` / `db-*` / `mw-*`（≤3） | 源码变更 |
| B2-VERIFY | `TODO` | 构建 | 源码已落盘 | 开发技能（自验） | SELF_VERIFY.md |
| B2-ACCEPT | `TODO` | 构建 | 自验 `VERIFY_PASS` | 架构角色（预验收） | ARCH_ACCEPT.md |
| B3-CR | `IN_CR` | 保障 | 架构验收 `ACCEPT` | `00-tech-lead`（CR） | Blocking_Issues 清空 + TRACE 放行 |
| B4 | `CR_REJECTED` | 保障回退 | CR 写入 Blocking_Issues | 对应开发技能 | 修复后回 IN_CR |
| B5-QA | `IN_QA` | 保障 | CR 100% 通过 | `role-qa` | QA_REPORT.md（五维 100%） |
| B5-REF | `IN_QA` | 保障 | 出现测试/产品冲突标记 | 三方裁决（pm+arch+qa） | REFEREE.md |
| B6 | `QA_REJECTED` | 保障回退 | QA 写入可复现缺陷 | 对应开发技能 | 修复后**强制**回 IN_CR |
| B7 | `DONE` | 完成 | 验收报告放行 | 无 | TRACE 末态 DONE + 任务全完成 |

> `NEW` 态四子分支权威顺序：`role-pm` → `role-ui` → (`role-arch-0to1` | `role-guard-inc`) → `00-tech-lead`。
> `TODO` 态三子分支权威顺序：编码 → 自验 → 架构预验收；三者全绿才允许跃迁 `IN_CR`。

## 3. 分支落地结构判定矩阵（核心）

每个分支必须落地特定结构并满足判定规则才算「符合要求」。校验器按此矩阵逐项输出 PASS / FAIL / MISSING / SKIP。

### B0 定义—测绘
- 结构：`~/.ai-omni-brain/memory/<hash8>-<basename>.md` + `<Artifact_Dir>/` + `<项目根>/.ai-workflow/POINTER.md`
- 合格判定：微档案存在；字段行恰好 7 个（Root/Mode/Languages/Databases/Middleware/Active_Skills/Ops_Target）；总行数 ≤ 22；Mode ∈ `0-TO-1|INCREMENTAL`；hash 与项目根路径 SHA-256 前 8 位一致；POINTER 含 `Artifact_Dir:`；`.gitignore` 含 `.ai-workflow/`。

### B1-PM 定义—产品与需求
- 结构：`<Artifact_Dir>/PRD.md`
- 合格判定：含「业务状态机跃迁表」；五类异常边界关键词全部命中；含验收标准且**至少 1 个 `AC-数字` 编号**；不出现实现代码关键字（class/def/func/SELECT）。任一缺失判 FAIL。

### B1-UI 构建—UI 规格
- 结构：`<Artifact_Dir>/UI_SPEC.md`
- 合格判定：命中 `Loading` `Empty` `Error` `Success` 四态；命中中性灰阶与单一主色；命中防连点（禁用态或幂等 Token）。

### B1-ARCH 构建—架构契约
- 结构：`<Artifact_Dir>/ARCH_CONTRACT.md`（0-TO-1 另需 `SCHEMA.md`）
- 合格判定：0-TO-1 命中「幂等 Token」「越权」「缓存穿透」；INCREMENTAL 命中「兼容」「回滚」且无删字段授权；含模块边界与错误码规范；SQL 文件位于 `<Artifact_Dir>/db/`。

### B1-LEAD 构建—任务拆分
- 结构：`<Artifact_Dir>/TASK_BOARD.md`
- 合格判定：≥1 个 `TASK-NN`；每任务含目标/涉及文件/依赖/验收点；编号连续无断号。

### B2-CODE 构建—编码
- 结构：源码文件（`*.java/*.ts/*.tsx/*.go/*.py`）+ 微档案 `Active_Skills`
- 合格判定：`Modified_Files` 至少 1 个源码文件且物理存在；单函数 ≤ 50 行；嵌套 ≤ 3；无魔法值散落；注释无 HTML 标签、无废话注释；集合返回非 null；无循环内查库调 RPC；无 TODO/FIXME/空 pass。

### B2-VERIFY 构建—开发自验（IRON-18）
- 结构：`<Artifact_Dir>/SELF_VERIFY.md`
- 合格判定：六节齐全（验证元信息 / 后端门禁 / 前端门禁 / 契约与数据一致性 / 失败项闭环 / 自验结论）；结论含 `VERIFY_PASS`；后端与前端各 ≥2 条门禁记录；全文命令（代码块）≥3 处；输出摘要行 ≥3 行（含退出码或结果）；不适用项写「不适用」。任一缺失判 FAIL 或 MISSING。

### B2-ACCEPT 构建—架构预验收（IRON-19）
- 结构：`<Artifact_Dir>/ARCH_ACCEPT.md`
- 合格判定：五节齐全（验收元信息 / 契约一致性 / 自验可信度抽检 / 红线复核 / 结论）；结论为 `ACCEPT`（或 `REJECT` 但状态已回 TODO）；含独立复跑证据（≥2 条命令块）；含 `[文件:行号->` 形式的偏离项或明确「无偏离」。

### B3-CR 保障—CR
- 结构：CONTEXT_BUS 的 `Blocking_Issues` + TRACE 中 IN_CR 行 + 前置两文件
- 合格判定：`SELF_VERIFY.md` = VERIFY_PASS 且 `ARCH_ACCEPT.md` = ACCEPT（缺一即 FAIL）；若 `Gate_Result=PASS`，Blocking_Issues 必须 `NONE` 且下一状态 IN_QA；若 REJECT，Blocking_Issues 必须为 `[文件:行号->违规项]` 非空且下一状态 CR_REJECTED。

### B4/B6 打回修复
- 结构：`Blocking_Issues` 清单 + 修复后 TRACE
- 合格判定：B4 修复后必须回 IN_CR；B6 修复后必须回 IN_CR（严禁直通 IN_QA）。校验器检查 QA_REJECTED 之后是否出现越过 IN_CR 直达 IN_QA 的跃迁，发现即 CRITICAL FAIL。

### B5-QA 保障—QA 验收（IRON-16）
- 结构：`<Artifact_Dir>/QA_REPORT.md`
- 合格判定：含边界与回归章节；含用例矩阵（`TC-` 编号）；显式含 `覆盖率: 100%`；PRD 中每个 `AC-数字` 均在报告中被引用（全命中才合格）；缺陷按 `[复现步骤->预期vs实际]` 且已四分类；若放行则 Current_State 为 DONE 或重置 TODO。

### B5-REF 保障—冲突裁决（IRON-20）
- 结构：`<Artifact_Dir>/REFEREE.md`
- 触发：`QA_REPORT.md` 出现「冲突」「裁决」或 `SPEC_DEFECT` 标记。
- 合格判定：五节齐全（争议点 / 证据清单 / 优先级判定 / 裁决结论 / 三方签署）；结论 ∈ `SPEC_WINS` / `TEST_WINS` / `BOTH_PARTIAL`；CONTEXT_BUS 的 `Notify:` 含 `pm,arch,dev`。未触发时输出 SKIP。

### B7 完成
- 结构：TRACE 末行 To_State = DONE；TASK_BOARD 全部任务完成。
- 合格判定：TASK_BOARD 全部任务状态为已完成；QA_REPORT 存在且结论为通过。

## 4. 校验输出格式（校验器固定输出）

```
=== ai-omni-brain 执行可追溯性报告 ===
项目根: <path>
产物目录: <Artifact_Dir> | POINTER: 存在/缺失
当前位置: <State> | 阶段: <阶段> | 主责: <skill> | 任务: <Task_ID>
轨迹一致性: PASS | FAIL(<说明>)

分支落地检查:
[PASS]    B0 定义-测绘         微档案 7 字段/产物目录/POINTER 齐全
[PASS]    B2-CODE 构建-编码     3 个源码文件注释+留痕初检通过
[FAIL]    B2-VERIFY 构建-自验   SELF_VERIFY.md 缺前端门禁节
[MISS]    B2-ACCEPT 架构预验收  ARCH_ACCEPT.md 未落地
...

铁律横切检查: IRON-17 污染扫描 / IRON-11 自由发挥 / IRON-13 提交拦截

合规结论: PASS | FAIL
下一步应加载: <skill-name>
```

## 5. 校验红线

- 禁止在无物理文件时判定 PASS；判定必须给出文件路径与命中关键词作为证据。
- 禁止把 TRACE 与 CONTEXT_BUS 不一致的状态判为合规。
- 禁止跳过 B4/B6 直接回到 B5；发现即判 FATAL 并要求重走 CR。
- 禁止在 `SELF_VERIFY` 未 PASS 或 `ARCH_ACCEPT` 未 ACCEPT 时判 B3-CR 通过。
- 禁止项目根存在流程文档或 `*.sql`；发现即 IRON-17 FAIL。
- 禁止以对话中声称「已完成」代替结构落地检查。
