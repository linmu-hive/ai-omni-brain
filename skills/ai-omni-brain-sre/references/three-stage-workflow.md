# 三阶段角色工作流（ai-omni-brain v3.0）

三阶段是对 7 个业务步骤的组织视图，FSM 与 Tier 模型以 `spec-v3.md` 为准，二者按下表对齐。任何阶段内的迭代都必须通过 `CONTEXT_BUS.md` 的 `Current_State` 落地，不得口头推进。

## 0. 阶段—步骤—角色—状态总表

| 阶段 | 步骤 | 角色技能 | FSM 状态 | 模型层 | 必有输出 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 定义 DEFINE | 测绘 | `00-profiler` | UNPROFILED → NEW | Tier-3极速手 | `~/.ai-omni-brain/memory/<hash8>-<basename>.md`（≤22 行，Mode 判定） |
| 定义 DEFINE | 产品 | `role-pm` | NEW | Tier-1旗舰脑 | PRD、业务状态机跃迁表、5 类异常边界 |
| 定义 DEFINE | 需求分析 | `role-pm` | NEW | Tier-1旗舰脑 | 验收标准、原子任务输入、非功能约束 |
| 构建 BUILD | UI/UX 规格 | `role-ui` | NEW（设计） | Tier-1旗舰脑 | 中性灰阶 + 单一主色规范、四态矩阵、防连点规则 |
| 构建 BUILD | 研发/架构 | `role-arch-0to1` 或 `role-guard-inc` | TODO | Tier-3极速手 | `ARCH_CONTRACT.md`、幂等/防越权方案、兼容边界 |
| 构建 BUILD | 拆分任务 | `00-tech-lead` | TODO | Tier-3极速手 | `TASK_BOARD.md`、原子任务清单 TASK-N、依赖图 |
| 构建 BUILD | 编码实现 | `lang-*` + `db-*` + `mw-*`（单次 ≤3 文件） | TODO / CR_REJECTED / QA_REJECTED | Tier-3极速手 | 源码变更、注释合规、无 N+1 |
| 构建 BUILD | 开发自验 | 同上（自验模式） | TODO | Tier-3极速手 | `SELF_VERIFY.md`（六节、八门禁、命令+输出+结论） |
| 构建 BUILD | 架构预验收 | `role-arch-0to1` / `role-guard-inc` / `00-tech-lead` | TODO | Tier-2逻辑盾 | `ARCH_ACCEPT.md`（五节、独立复跑、ACCEPT/REJECT） |
| 构建 BUILD | **排障/业务分析** | `role-debug` | TODO（`Task_Type=BUGFIX/ANALYSIS`） | Tier-2逻辑盾 | `BUG_REPORT.md` 六节 / `ANALYSIS_REPORT.md` 七节（必含逻辑图） |
| 横切 CROSS | **工具链治理** | `ops-mcp-governance` | 任意态 | Tier-3极速手 | `MCP_REGISTRY.md` 七列 + `docs/mcp-audit-*.md` |
| 保障 ASSURE | 零容忍 CR | `00-tech-lead` | IN_CR | Tier-2逻辑盾 | 放行至 IN_QA 或写入 `[文件:行号->违规项]` |
| 保障 ASSURE | 测试 | `role-qa` | IN_QA | Tier-2逻辑盾 | 五维 100% 用例矩阵、回归报告、四分类缺陷 |
| 保障 ASSURE | 冲突裁决 | `role-pm` + 架构 + `role-qa` | IN_QA | Tier-1旗舰脑 | `REFEREE.md`（五节、三方签署、Notify 同步） |
| 保障 ASSURE | 验收 | `role-qa` | IN_QA → DONE | Tier-2逻辑盾 | 验收报告；若仍有 TODO 任务则状态重置为 TODO |

注：规约 FSM 将 `role-ui` 归入 `NEW` 态的顺序执行链；三阶段视图把 UI/UX 归入构建阶段是组织划分，不改变 FSM 的加载顺序：`role-pm` -> `role-ui` -> (`role-arch-0to1` 或 `role-guard-inc`) -> `00-tech-lead`。

## 1. 定义阶段 DEFINE

### 1.1 00-profiler（测绘）
- 触发：全局微档案不存在（`Current_State=UNPROFILED`）。
- 动作：计算项目根绝对路径 SHA-256 前 8 位 + basename；统计 `.java/.ts/.tsx/.vue/.go/.py` 源码数并检查历史业务提交；判定 Mode 为 `0-TO-1` 或 `INCREMENTAL`；识别 Languages / Databases / Middleware / Ops_Target。
- 输出：严格 7 字段微档案，总行数 ≤ 22。
- 门禁：写入后状态置 `NEW`，输出断点交接指令并终止。

### 1.2 role-pm（产品与需求分析）
- 源：`bmadcode/BMAD-METHOD`。
- 输入：用户原始诉求、微档案 Mode、业务背景。
- 输出：业务状态机跃迁表（含触发条件、守卫、结果状态）；5 类异常边界——并发重复、超时断网、空数据、越权、状态回退——每类给出预期行为；可验收的 Done 标准。
- 禁止：编写任何实现代码、技术选型细节。
- 门禁：验收标准落盘后状态置 `TODO`，进入构建阶段。

## 2. 构建阶段 BUILD

### 2.1 role-ui（UI/UX 规格）
- 源：`nextlevelbuilder/ui-ux-pro-max-skill`、`shadcn-ui/ui`。
- 强制：中性灰阶 + 单一主色；禁高饱和廉价渐变；`Loading / Empty / Error / Success` 四态完整规格；表单提交防连点（禁用态 + 幂等 Token）。
- 输出：组件清单、状态矩阵、交互时序、无障碍与响应式约束。
- 禁止：输出与业务状态机不一致的界面状态。

### 2.2 role-arch-0to1（从零架构）
- 源：`OWASP/CheatSheetSeries`、`google/eng-practices`。
- 适用：Mode = `0-TO-1`。
- 强制：全局幂等 Token、防越权校验、防缓存穿透（空值缓存 + 布隆过滤策略）。
- 输出：`ARCH_CONTRACT.md`，含模块边界、接口契约、错误码规范、幂等键生成规则。

### 2.3 role-guard-inc（增量守护）
- 适用：Mode = `INCREMENTAL`。
- 铁律：严禁删除或修改存量接口既有字段；新增字段必须兼容旧客户端；变更必须有回滚方案。
- 输出：`ARCH_CONTRACT.md`（增量版），含存量接口影响面清单与兼容策略。

### 2.4 00-tech-lead（任务拆分）
- 输入：`ARCH_CONTRACT.md` + PRD + UI 规格。
- 输出：`TASK_BOARD.md`，原子任务 TASK-01…TASK-N，每项含目标、涉及文件、依赖、验收点、模型层。
- 约束：单个任务可被单次唤醒完成；任务间依赖显式声明；不得生成无法独立验收的任务。

### 2.5 开发技能组
- `lang-java-core` / `lang-java-comment` / `lang-ts-core` / `lang-ts-comment` / `lang-go-core` / `lang-python-core`
- `db-mysql-redis` / `mw-es-mq`
- 单次唤醒仅加载 `Active_Skills` 中匹配项且 ≤ 3 个文件；代码落盘后**不得直接置 IN_CR**，必须先自验（IRON-18）。
- 产物纪律：源码写项目；任何 `*.sql`、迁移脚本、说明文档写 `<Artifact_Dir>/db/`、`docs/`（IRON-17）。

### 2.6 开发自验（IRON-18，状态仍为 TODO）
- 后端四门禁：编译、静态检查、受影响单测、接口自测；前端四门禁：类型检查、规范检查、构建、页面四态与关键交互（控制台无报错）。
- 输出 `<Artifact_Dir>/SELF_VERIFY.md` 六节，每条门禁含实际命令 + 输出摘要 ≥1 行 + 结论；结论 `VERIFY_PASS` 才可上送。
- 自验结论与 `CONTEXT_BUS.Self_Verify` 必须一致；`VERIFY_FAIL` 时自行修复后重验，禁止上送架构。

### 2.7 架构预验收（IRON-19，状态仍为 TODO）
- 输入 `SELF_VERIFY.md` + 代码 + 契约；输出 `<Artifact_Dir>/ARCH_ACCEPT.md` 五节。
- 必须独立复跑 ≥1 后端 + ≥1 前端门禁；与自验不一致即 `REJECT`（判自验不可信），写 `Blocking_Issues`，同步 `Notify: pm,dev`。
- 结论 `ACCEPT` 且 `CONTEXT_BUS.Arch_Accept=ACCEPT` 后，才允许跃迁 `IN_CR`。

### 2.8 排障与业务分析（`role-debug`，Task_Type=BUGFIX/ANALYSIS）
- 进入条件：`CONTEXT_BUS.Task_Type` ∈ `BUGFIX` | `ANALYSIS`；`FEATURE` 时本步 SKIP。
- BUGFIX 顺序固定：`role-debug` 定根因 → 开发技能按方案改 → 自验（须含「复现用例 FAIL→PASS」与回归证据）→ 架构预验收 → `IN_CR`。
- ANALYSIS 顺序：仅 `role-debug` 出 `ANALYSIS_REPORT.md`（七节 + 领域模型图 + 状态机图 + `RULE-xx` 规则表）→ `IN_CR` 只审报告不审代码；本类型下**禁止改业务源码**。
- 证据等级：`E1 实测复现 > E2 日志 trace > E3 代码推导 > E4 经验推断`；`E4` 不得作为根因结论。
- 根因必须归入六类之一（CODE/DATA/CONFIG/DEPENDENCY/ENV/SPEC_DEFECT）；`SPEC_DEFECT` 中止修复转 `role-pm`。
- 与 role-qa 的边界：debug 判「为什么不符合」，qa 判「是否符合需求」；两者结论冲突时走 `REFEREE.md`，禁止单方改判。

## 3. 保障阶段 ASSURE

### 3.1 00-tech-lead（零容忍 CR）
- 源：`google/eng-practices`。
- 前置：`SELF_VERIFY.md=VERIFY_PASS` 且 `ARCH_ACCEPT.md=ACCEPT`，缺一直接打回 `CR_REJECTED`（IRON-19）。
- 检查项：函数 ≤ 50 行、嵌套 ≤ 3 层、无魔法值、DTO/VO/Entity 隔离、集合不返回 null、无循环内查库/RPC、注释零 HTML 标签、无废话注释、项目根无产物残留（IRON-17）。
- 放行：`Blocking_Issues` 清空 → `IN_QA`。
- 打回：写入 `[文件:行号->违规项]` 清单 → `CR_REJECTED`。

### 3.2 role-qa（测试与验收）
- 输入：CR 100% 通过、自验与架构验收双绿的变更。
- 动作：五维 100% 覆盖（AC 逐条/接口逐个/迁移逐条/五类边界/四态 4/4）；缺陷四分类 + 二次独立复跑；报告显式写 `覆盖率: 100%`。
- 冲突：与产品/架构结论冲突时中止打回，走三方证据裁决并落 `REFEREE.md`，`Notify: pm,arch,dev`。
- 放行：验收报告落盘 → `DONE`；若 `TASK_BOARD.md` 仍有未完成原子任务，自动重置为 `TODO` 解锁下一任务。
- 打回：写入 `[复现步骤->预期vs实际]` 清单 → `QA_REJECTED`；修复后**强制重走 CR**，严禁直通 QA。

## 4. 断点交接协议

每次状态变更并释放 `.lock` 后，必须原样输出：`⏸️ [PAUSE_FOR_HANDOFF] 状态已锁定为 <Next_State> | 任务: <Task_ID> | 请切换至 <Next_Model> 发送"继续"唤醒下一棒。` 然后立即终止当前对话。`<Next_Model>` 取 `Tier-1旗舰脑` / `Tier-2逻辑盾` / `Tier-3极速手` 之一，与下一状态的推荐模型层级一致。

## 5. 打回回路

- `CR_REJECTED` → 对应开发技能仅修复 `[文件:行号->违规项]` → 自验 → `IN_CR`。
- `QA_REJECTED` → 对应开发技能修复 `[复现步骤->预期vs实际]` → 自验 → **`IN_CR`（强制重走 CR）** → `IN_QA`。
- 架构预验收 `REJECT`（仍在 `TODO`）→ 修复 → 重跑自验 → 重新预验收，禁止跳过预验收直接进 `IN_CR`。
- 裁决 `SPEC_WINS` → 回 `TODO` 修复后重走全链；`TEST_WINS` → 产品递增 PRD 版本并重编 AC，必要时重走 UI 与契约。
- 任何回路不得跳过 CR 直接回到 `IN_QA`；不得跳过自验与架构预验收直接进 `IN_CR`。
