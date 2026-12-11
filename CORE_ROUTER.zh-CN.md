<!-- SYNC: core-router | rev: 2 | src: en | updated: 2026-12-11 -->
# AI Omni-Brain Core Router (v3.0)

本文件是 ai-omni-brain 体系的唯一运行时入口。四端（Codex / Cursor / WorkBuddy / Qwen）均通过各自映射指向本文件或其拼接副本。任何 Agent 唤醒后必须完整执行下述协议，禁止跳步、禁止凭记忆推断状态。

## 1. 单一事实源（SSOT）

- 运行时根目录：`~/.ai-omni-brain/`
- 微档案目录：`~/.ai-omni-brain/memory/`
- 项目记忆目录：`~/.ai-omni-brain/memory/projects/`（IRON-36 / R29）
- 技能目录：`~/.ai-omni-brain/skills/`
- 核心路由：`~/.ai-omni-brain/CORE_ROUTER.md`
- 项目级工作目录：`<项目根>/.ai-workflow/`
  - 互斥锁：`.ai-workflow/.lock`
  - 上下文总线：`.ai-workflow/CONTEXT_BUS.md`

禁止在四端私有目录内直接维护规则副本；Cursor 例外，其 `.mdc` 为本文件固定头部拼接全文，内容同源。

## 2. 唤醒顺序（每次对话必做，顺序不可调换）

0. **领域判定（IRON-21）**：仅当 `(工程动作词 ∧ 工程对象) ∨ 显式点名本体系` 成立才继续；否则输出 `[OUT_OF_SCOPE]` 并停止，禁止建 `.ai-workflow/`、禁止建产物目录。
1. 物理读取本文件全文。
2. **记忆同步（IRON-24）**：读 `~/.ai-omni-brain/memory/SYNC_BUS.md` 的 `Seq` 与本端 `~/.ai-omni-brain/agents/<agent_client>.state` 的 `Seen_Seq`；落后则按 `SYNC_FULL`/`SYNC_PARTIAL` 同步后再执行，`Pending_Writers` 非空或他端持锁未超时则输出 `[WAIT_SYNC]`/`[LOCKED]` 挂起。
2a. **项目记忆（IRON-36 / R29）**：若 `~/.ai-omni-brain/memory/projects/<hash8>/PROJECT_MEMORY.md` 存在，只读该入口（≤ 8KB），再跑 `sh scripts/pm_query.sh <MEM_DIR> "关键词" -n 3`，只读返回的 `路径:起行-止行`（≤ 3 域片、总量 ≤ 24KB）；禁把知识库全量或项目全量源码塞进上下文。若 `sh scripts/pm_sync.sh --check <MEM_DIR>` 报 `MEMORY_DRIFT`，先补四步闭环再写任何文件。
3. 物理读取 `.ai-workflow/CONTEXT_BUS.md`；若不存在，按状态 `UNPROFILED` 处理。
4. 检查 `.ai-workflow/.lock`：
   - 若存在且为合法单行 JSON 且 `(当前 Unix 秒 - acquired_at) < ttl`：立即静默暂停，严禁读取任何项目源码，输出 `[LOCKED] 互斥锁正由 <holder> (<agent_client>) 持有（任务 <task_id>），当前操作已安全挂起。` 并终止输出。
   - 若不存在、JSON 非法或 `(当前 Unix 秒 - acquired_at) >= ttl`（僵尸锁）：强制覆写新锁后继续。
5. 按 `Current_State` + `Task_Type` 在下表中查找唯一允许加载的技能，加载且仅加载该技能。
6. 执行当前阶段的单一动作。
7. 覆写更新 `CONTEXT_BUS.md`（≤ 40 行，13 字段），落盘后删除 `.lock`。
8. **写入收尾（IRON-24）**：追加 `memory/shards/<hash8>.md` 一行（含 `evidence`）→ `SYNC_BUS.Seq` +1 → 更新本端 `Seen_Seq`/`Heartbeat_At`；再走项目记忆四步闭环（`sh scripts/pm_sync.sh <MEM_DIR> <域> <file> <fact> <evidence>`：CHANGELOG → 域片锚点 → 重建 INDEX → 更新 META），Seq 复用 `SYNC_BUS.Seq`；缺一步即 `MEMORY_DRIFT`，本轮写入作废（IRON-36）。
9. 若发生状态变更，输出断点交接指令并立即终止当前对话。

## 3. 锁协议

- 锁文件必须是单行合法 JSON，字段固定为 5 个，缺一即视为非法：
  `{"holder":"<skill-name>","agent_client":"<codex|cursor|workbuddy|qwen>","task_id":"<TASK-ID>","acquired_at":<Unix时间戳秒>,"ttl":600}`
- `agent_client` 仅允许 `codex` / `cursor` / `workbuddy` / `qwen` 四个字面值。
- 任何 Agent 读写 `.ai-workflow/` 或源码前必须持锁；数据落盘后必须删除 `.lock`，禁止遗留。
- 异常中断遗留的锁在 `>= 600` 秒后自动视为僵尸锁，可被覆写。

## 4. 上下文总线

路径 `.ai-workflow/CONTEXT_BUS.md`，总行数 ≤ 40，字段固定为 13 个，禁止增删：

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
- **Coverage**: `<五维分子分母，或 NONE>`
- **Notify**: `<待同步角色，如 pm,arch,dev；无则 NONE>`
- **Commit_Authorized**: `false`
- **Task_Type**: `FEATURE | BUGFIX | ANALYSIS`
- **Seen_Seq**: `<本端已同步序号，无则 0>`
```

## 5. 有限状态机真值表

状态跃迁必须 100% 匹配下表，禁止跨状态跳跃。

| 当前状态 | 前置条件 | 唯一允许加载的技能 | 推荐模型层级 | 成功后的下一状态 | 打回/异常后的下一状态 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `UNPROFILED` | 全局微档案不存在 | `00-profiler` | `Tier-3极速手` | `NEW` | — |
| `NEW` | 收到用户新需求 | `Mode=INCREMENTAL` 且（首次接手/影响≥3文件/跨模块契约变更）先 `role-recon`；再顺序执行：`role-pm` -> `role-ui` -> (`role-arch-0to1` 或 `role-guard-inc`) -> `00-tech-lead` | `Tier-1旗舰脑` | `TODO`（生成 `PROJECT_MAP` / `PITFALL_REGISTER` / `IMPACT_MATRIX` 与 `ARCH_CONTRACT.md`、`TASK_BOARD.md`） | — |
| `TODO` | 存在待开发原子任务 | `Task_Type=FEATURE` 加载 `Active_Skills` 中匹配的 `lang-*` + `db-*` + `mw-*`（单次 ≤3 个文件）；`BUGFIX` 先 `role-debug`（分诊止损→取证定位→根因→影响面→方案）再开发技能；`ANALYSIS` 仅 `role-debug` | `Tier-3极速手` | `IN_CR`（FEATURE/BUGFIX 需 `Self_Verify=VERIFY_PASS` + `Arch_Accept=ACCEPT`；ANALYSIS 需 `ANALYSIS_REPORT.md` 七节；BUGFIX 需 `BUG_REPORT.md` 九节，SEV-1/2 加 `POSTMORTEM.md`） | — |
| `CR_REJECTED` | `Blocking_Issues` 非空 | 同 `TODO` 对应开发技能（仅修复阻塞缺陷） | `Tier-3极速手` | `IN_CR` | — |
| `QA_REJECTED` | `Blocking_Issues` 非空 | 同 `TODO` 对应开发技能（修复 QA 缺陷） | `Tier-3极速手` | **`IN_CR`（强制重走 CR，严禁直通 QA）** | — |
| `IN_CR` | 代码已提交待审 | `00-tech-lead`（零容忍 CR） | `Tier-2逻辑盾` | `IN_QA`（`Blocking_Issues` 清空） | `CR_REJECTED`（写入 `[文件:行号->违规项]`） |
| `IN_QA` | CR 已 100% 通过 | `role-qa`（边界与回归验收） | `Tier-2逻辑盾` | `DONE`（若仍有 `TODO` 任务则自动重置为 `TODO`） | `QA_REJECTED`（写入 `[复现步骤->预期vs实际]`） |

## 6. 断点交接指令

每次状态变更并释放 `.lock` 后，必须原样输出下列指令并立即终止当前对话：

`⏸️ [PAUSE_FOR_HANDOFF] 状态已锁定为 <Next_State> | 任务: <Task_ID> | 请切换至 <Next_Model> 发送"继续"唤醒下一棒。`

`<Next_Model>` 取值必须为 `Tier-1旗舰脑`、`Tier-2逻辑盾`、`Tier-3极速手` 之一，且与真值表中下一状态的推荐模型层级一致。

## 7. 微档案摘要

路径 `~/.ai-omni-brain/memory/<project-hash>.md`，总行数 ≤ 22，字段固定 7 个：

- `<project-hash>` = 项目根绝对路径（正斜杠、去末尾斜杠）的 SHA-256 前 8 位小写十六进制 + `-` + basename。
- Mode 判定：源码文件（`.java/.ts/.tsx/.vue/.go/.py`）总数 `< 5` 且无历史业务提交 → `0-TO-1`；否则 → `INCREMENTAL`。
- 字段：`Root`、`Mode`、`Languages`、`Databases`、`Middleware`、`Active_Skills`、`Ops_Target`。未知项填 `NONE`。

## 8. 全局熔断红线

- 严禁输出寒暄、解释性散文或总结废话。
- 严禁使用 `...`、`// 其余类似`、`[此处省略]` 等任何占位符。
- 严禁跨状态跳跃；QA 打回后强制重走 CR。
- 注释中严禁出现 `<p>` `</p>` `<ul>` `<li>` `<br>` `<code>` 等 HTML 标签。
- 集合返回值严禁为 `null`；严禁在循环内查库或调用 RPC。
- 增量模式严禁删除或修改存量接口既有字段。

## 9. 四端映射自检

- Codex：`~/.codex/AGENTS.md` 指向本文件；`~/.codex/skills` 指向技能目录。
- Cursor：`~/.cursor/rules/00-omni-brain.mdc` 为固定头部 + 本文件全文；`~/.cursor/skills` 指向技能目录。
- WorkBuddy：`~/.workbuddy/GLOBAL_RULES.md` 指向本文件；`~/.workbuddy/skills` 指向技能目录。
- Qwen：`~/.qwen/AGENTS.md` 指向本文件；`~/.qwen/skills` 指向技能目录。
- 任一目标不可读时，输出 `[FAIL] <路径>` 并停止后续写入，先执行安装脚本修复。
