# 机器级数据 Schema 与 FSM 真值表（零歧义）

本文件为 `spec-v3.md` 第二部分的精确抽取。所有 Agent 每次唤醒必须物理重读 `<Artifact_Dir>/.ai-workflow/CONTEXT_BUS.md`，禁止凭缓存判断状态。

## 0. 产物目录与指路文件

- 产物根：`<AI_OMNI_ARTIFACT_HOME>/<slug>/`，默认 `~/.ai-omni-brain/artifacts/<slug>-<hash8>/`（`slug` 规则见 `knowledge-base/common/artifacts-location.md`）。
- 项目根唯一残留：`.ai-workflow/POINTER.md`，五行 Key: Value：

```markdown
Artifact_Dir: <产物目录绝对路径>
Slug: <basename-hash8>
Project_Root: <项目根绝对路径>
Hash8: <hash8>
Schema: 1
```

- `.gitignore` 必须含 `.ai-workflow/`；项目根禁止出现任何流程文档与 `*.sql`（IRON-17）。

## 1. 全局项目微档案

路径：`~/.ai-omni-brain/memory/<project-hash>.md`

`<project-hash>` = 项目根目录绝对路径（统一正斜杠 `/`、去除末尾斜杠）的 SHA-256 前 8 位小写十六进制 + `-` + 目录 basename。示例：`a1b2c3d4-order-service`。

严格格式（总行数 ≤ 22，禁止增删字段）：

```markdown
# Project Profile: <basename> (<hash8>)
- **Root**: `<绝对路径>`
- **Mode**: `0-TO-1` | `INCREMENTAL`
- **Languages**: `[java, ts, go, python]`
- **Databases**: `[mysql, redis]`
- **Middleware**: `[elasticsearch, rabbitmq, rocketmq, kafka]`
- **Active_Skills**: `<逗号分隔的精确技能名列表>`
- **Ops_Target**: `<SSH别名或Docker容器名，未知填 NONE>`
```

Mode 判定：源码文件（`.java/.ts/.tsx/.vue/.go/.py`）总数 `< 5` 且无历史业务提交 → `0-TO-1`；否则 → `INCREMENTAL`。

## 2. 文件互斥锁

路径：`<Artifact_Dir>/.ai-workflow/.lock`

结构（单行合法 JSON）：

```
{"holder":"<skill-name>","agent_client":"<codex|cursor|workbuddy|qwen>","task_id":"<TASK-ID>","acquired_at":<Unix时间戳秒>,"ttl":600}
```

抢占与恢复协议：

1. 任何 Agent 读写 `.ai-workflow/` 或源码前必须检查 `.lock`。
2. 若存在且 `(当前Unix时间 - acquired_at) < ttl`：立即静默暂停（PAUSE），严禁读取任何项目源码，输出 `[LOCKED] 互斥锁正由 <holder> (<agent_client>) 持有（任务 <task_id>），当前操作已安全挂起。` 并终止输出。
3. 若不存在或已超时（`>= ttl` 视为僵尸锁）：强制覆写新锁，执行当前阶段单一动作，数据落盘后必须删除 `.ai-workflow/.lock`。

## 3. 共享上下文总线

路径：`<Artifact_Dir>/.ai-workflow/CONTEXT_BUS.md`，总行数 ≤ 40。

```markdown
# Context Bus
- **Current_State**: `UNPROFILED | NEW | TODO | IN_CR | CR_REJECTED | IN_QA | QA_REJECTED | DONE`
- **Active_Task_ID**: `TASK-01`（无则填 `NONE`）
- **Last_Actor**: `<skill-name>`
- **Modified_Files**: `<本轮新增或修改的文件相对路径列表>`
- **Blocking_Issues**: `<CR或QA打回的具体缺陷清单，无则填 NONE>`
- **Artifact_Dir**: `<产物目录绝对路径>`
- **Self_Verify**: `PENDING | VERIFY_PASS | VERIFY_FAIL`
- **Arch_Accept**: `PENDING | ACCEPT | REJECT`
- **Coverage**: `<需求/接口/迁移/边界/四态 五维分子分母，或 NONE>`
- **Notify**: `<需要同步的角色，如 pm,arch,dev；无则 NONE>`
- **Commit_Authorized**: `false`（默认 false，用户当次明确授权后置 true）
- **Task_Type**: `FEATURE | BUGFIX | ANALYSIS`（默认 `FEATURE`；`NONE` 表示尚未判定）
- **Seen_Seq**: `<本端已同步的 SYNC_BUS 序号，无则 0>`
```

`Self_Verify` / `Arch_Accept` 在 `TODO` 态内推进，二者任一不为通过时禁止跃迁 `IN_CR`（IRON-18/19）。`Notify` 非 `NONE` 时必须已在交接指令中复述，否则闭环未完成（IRON-20）。

`Task_Type` 决定 `TODO` 态的加载技能与门禁文件：

| Task_Type | 加载技能 | 必需产物 | 是否需自验/架构预验收 | 是否允许改业务源码 |
| :--- | :--- | :--- | :--- | :--- |
| `FEATURE` | `lang-*` / `db-*` / `mw-*` | 源码 + `SELF_VERIFY.md` + `ARCH_ACCEPT.md` | 是（八门禁 + 五节） | 是 |
| `BUGFIX` | `role-debug` 定级止损+定根因 → `lang-*` 修复 | `BUG_REPORT.md`（九节）+（SEV-1/2 或根因未明时）`POSTMORTEM.md` + 自验含「复现用例 FAIL→PASS」与回归证据 | 是 | 是（仅修复范围） |
| `ANALYSIS` | `role-debug` | `ANALYSIS_REPORT.md`（七节） | 否（只审报告） | **否**（改动即 FAIL） |

## 4. FSM 跃迁真值表

任何状态跃迁必须 100% 匹配下表，禁止跨状态跳跃。每次状态变更并释放 `.lock` 后，必须输出标准断点交接指令并立即终止当前对话：`⏸️ [PAUSE_FOR_HANDOFF] 状态已锁定为 <Next_State> | 任务: <Task_ID> | 请切换至 <Next_Model> 发送"继续"唤醒下一棒。`

| 当前状态 | 前置条件 | 唯一允许加载的技能 | 推荐模型层级 | 成功后的下一状态 | 打回/异常后的下一状态 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `UNPROFILED` | 全局微档案不存在 | `00-profiler` | `Tier-3极速手` | `NEW` | — |
| `NEW` | 收到用户新需求 | `Mode=INCREMENTAL` 且（首次接手或影响≥3文件或跨模块/契约变更）先 `role-recon`；再顺序执行 `role-pm` -> `role-ui` -> (`role-arch-0to1` 或 `role-guard-inc`) -> `00-tech-lead` | `Tier-1旗舰脑`（recon 为 `Tier-2逻辑盾`） | `TODO`（生成 `PROJECT_MAP`/`PITFALL_REGISTER`/`IMPACT_MATRIX` 与 `ARCH_CONTRACT.md`、`TASK_BOARD.md`） | — |
| `TODO` | 存在待开发原子任务 | 仅加载 `Active_Skills` 中匹配的 `lang-*` + `db-*` + `mw-*`（单次 ≤3 个文件）；`Task_Type=BUGFIX` 先 `role-debug` 再开发技能；`Task_Type=ANALYSIS` 仅 `role-debug`；完成后依次自验、架构预验收（ANALYSIS 除外） | `Tier-3极速手`（预验收 Tier-2） | `IN_CR`（自验 `VERIFY_PASS` + 架构 `ACCEPT` 双绿；ANALYSIS 需 `ANALYSIS_REPORT.md` 齐全） | — |
| `CR_REJECTED` | `Blocking_Issues` 非空 | 同 `TODO` 对应开发技能（仅修复阻塞缺陷） | `Tier-3极速手` | `IN_CR` | — |
| `QA_REJECTED` | `Blocking_Issues` 非空 | 同 `TODO` 对应开发技能（修复 QA 缺陷） | `Tier-3极速手` | **`IN_CR`（强制重走CR，严禁直通QA）** | — |
| `IN_CR` | 代码已提交待审 | `00-tech-lead`（执行零容忍 CR 模式） | `Tier-2逻辑盾` | `IN_QA`（`Blocking_Issues` 清空） | `CR_REJECTED`（写入 `[文件:行号->违规项]`） |
| `IN_QA` | CR 已 100% 通过 | `role-qa`（执行边界与回归验收） | `Tier-2逻辑盾` | `DONE`（若还有 `TODO` 任务则自动重置为 `TODO` 解锁下一任务） | `QA_REJECTED`（写入 `[复现步骤->预期vs实际]`） |

## 5. 校验清单

- 微档案字段数 = 7，且行数 ≤ 22。
- `POINTER.md` 五行齐全且含 `Artifact_Dir:`；`.gitignore` 含 `.ai-workflow/`；项目根无流程文档与 `*.sql`。
- `.lock` 为单行 JSON，字段数 = 5，`ttl` = 600。
- `CONTEXT_BUS.md` 行数 ≤ 40，字段数 = 13（含 `Task_Type` 与 `Seen_Seq`）。
- `Current_State` 取值必须属于 8 个枚举值之一；`Task_Type` 必须属于 `FEATURE|BUGFIX|ANALYSIS`。
- `TODO` → `IN_CR` 必须 `Self_Verify=VERIFY_PASS` 且 `Arch_Accept=ACCEPT`；`Task_Type=ANALYSIS` 时以 `ANALYSIS_REPORT.md` 七节齐全替代双门禁。
- 打回后下一状态必须匹配真值表「打回/异常后的下一状态」列，特别地 `QA_REJECTED` 只能到 `IN_CR`。
