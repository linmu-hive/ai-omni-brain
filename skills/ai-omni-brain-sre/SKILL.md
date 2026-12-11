---
name: ai-omni-brain-sre
description: 当需要在 ai-omni-brain 体系下执行「产品→需求→研发→拆分任务→UI/UX→测试→验收」三阶段全流程、按 FSM 驱动多角色断点交接、生成或校验规约枚举的全部确定性文件（20 路径）、或兼容 Codex/Cursor/WorkBuddy/Qwen 四端时使用。严格遵循 v3.0 规约，禁止占位符与跨状态跳跃。
agent_created: true
---

# AI Omni-Brain 三阶段系统工程编排器

## 1. 何时使用

- 用户要求按 ai-omni-brain 规范推进一个需求从定义到验收。
- 用户要求生成、校验或修复规约中的 20 个确定性文件（3 安装器 + 17 技能）。
- 用户要求按状态机调度角色、检查互斥锁或上下文总线。
- 用户要求查看「流程执行到了哪个分支/结构、落地是否符合要求」并出合规报告。
- 用户要求整合或查询各角色共用的知识点规范。
- 用户要求四端（Codex / Cursor / WorkBuddy / Qwen）兼容路由。

## 2. 不可违背的铁律

1. **单一事实源**：所有规则以 `references/spec-v3.md` 原文为准，禁止凭记忆改写任何 Schema、路径或字数死线。
2. **单一动作 + 断点交接**：每次唤醒只执行 FSM 允许的一个动作；落盘后立即输出交接指令并终止当前对话。
3. **零占位符**：禁止 `...`、`// 其余类似`、`[此处省略]` 及一切省略写法；每个文件必须结构完整、含边界处理与精确校验规则。
4. **三阶段不越界**：定义（产品/需求）→ 构建（研发/拆分/UI-UX）→ 保障（测试/验收），阶段内角色可迭代，阶段间必须过门禁。
5. **产物外置零污染（IRON-17）**：PRD/UI/契约/任务板/自验/验收/报告与**全部 `*.sql`** 一律写 `<Artifact_Dir>/<slug>/`，SQL 进 `db/`；业务项目根只留 `.ai-workflow/POINTER.md` 且 `.gitignore` 含 `.ai-workflow/`。禁止写进项目、禁止 `git add .`。
6. **自验先行（IRON-18）**：任何代码落盘后必须先自验并落 `SELF_VERIFY.md`（六节、前后端八门禁、每条含命令+输出+结论），`VERIFY_PASS` 才可上送架构。
7. **架构预验收（IRON-19）**：架构角色必须独立复跑 ≥1 后端 + ≥1 前端门禁并落 `ARCH_ACCEPT.md`，`ACCEPT` 才可进 `IN_CR` 与测试。
8. **测试可信与冲突裁决（IRON-20）**：缺陷四分类 + 二次独立复跑，`UNSTABLE` 禁打回；测试与产品冲突必须三方证据裁决并落 `REFEREE.md`，`Notify: pm,arch,dev` 同步后方可跃迁。

## 3. 三阶段工作流

| 阶段 | 覆盖步骤 | 主责技能 | 模型层 | 出口门禁 |
| :--- | :--- | :--- | :--- | :--- |
| 定义 DEFINE | 测绘 → 产品 → 需求分析 | `00-profiler` → `role-pm` | Tier-1 旗舰脑 | 微档案 + 产物目录 + POINTER；业务状态机跃迁表 + 5 类异常边界 + 带 `AC-ID` 的可判定验收标准；禁写实现代码 |
| 构建 BUILD | UI/UX → 架构研发 → 拆分任务 → 编码 → **自验 → 架构预验收** | `role-ui` → `role-arch-0to1`/`role-guard-inc` → `00-tech-lead` → `lang-*`/`db-*`/`mw-*` | Tier-3 极速手（UI/预验收 Tier-1/2） | 架构决策记录 + TASK-N + 幂等/防越权方案 + 四态 + `SELF_VERIFY.md=VERIFY_PASS` + `ARCH_ACCEPT.md=ACCEPT` |
| 保障 ASSURE | 零容忍 CR → 测试 → 冲突裁决 → 验收 | `00-tech-lead`(CR) → `role-qa` → 三方裁决 | Tier-2 逻辑盾 | CR 100% 通过 + 五维覆盖 100% + 边界/回归报告 + 冲突已裁决 + 状态置 DONE |

详见 `references/three-stage-workflow.md`。

## 4. 每次唤醒的执行协议

1. 物理读取 `~/.ai-omni-brain/CORE_ROUTER.md`；若不存在，按 `references/generation-contract.md` 先生成 SSOT。
2. **解析产物目录**：读 `<项目根>/.ai-workflow/POINTER.md` 的 `Artifact_Dir:`；缺失则扫描 `~/.ai-omni-brain/artifacts/*-<basename>`；仍未命中先由 `00-profiler` 建目录与 POINTER，**禁止退化为写项目根**。
3. 检查 `<Artifact_Dir>/.ai-workflow/.lock`：若存在且 `(当前 Unix 秒 - acquired_at) < ttl`，立即输出 `[LOCKED] 互斥锁正由 <holder> (<agent_client>) 持有（任务 <task_id>），当前操作已安全挂起。` 并终止。
4. 物理重读 `<Artifact_Dir>/.ai-workflow/CONTEXT_BUS.md`，按 `Current_State` 查 `references/schemas-and-fsm.md` 的跃迁真值表。
5. 只加载该状态唯一允许的技能；`TODO / CR_REJECTED / QA_REJECTED` 单次加载技能文件数 ≤ 3。
6. 执行单一动作，覆写更新 `CONTEXT_BUS.md`（≤ 40 行）后删除 `.lock`；`TODO` 态内按「编码 → 自验 → 架构预验收」推进 `Self_Verify` 与 `Arch_Accept` 两个字段。
7. 每次状态变更并释放锁后，输出 `⏸️ [PAUSE_FOR_HANDOFF] 状态已锁定为 <Next_State> | 任务: <Task_ID> | 请切换至 <Next_Model> 发送"继续"唤醒下一棒。` 并立即终止。

## 5. 生成确定性文件的约定

按 `references/generation-contract.md` 的 Batch 1→2→3→4 顺序输出规约枚举的全部 20 个路径（3 安装器 + 17 技能；原文标称 19/16 与其枚举矛盾，以枚举为准）；每文件独立代码块，代码块上方标注 `### File: <相对路径>`；每批结束输出 `⏸️ [BATCH-N COMPLETE] ...` 并停止，等待用户回复「继续 Batch N+1」。不得跳步或省略。

## 6. 熔断红线

- 不得跨状态跳跃；`QA_REJECTED` 修复后必须重走 CR。
- **产物不得写进业务项目根**（含任何 `*.sql`）；唯一允许残留 `.ai-workflow/POINTER.md`。
- **自验未 PASS 不得上送架构；架构未 ACCEPT 不得进 CR 与测试**。
- 不得以「已自测通过」等无命令无输出的表述充当自验；不得复用开发输出代替架构独立复跑。
- 测试不得未分类、未二次复跑就开缺陷；不得与产品单方争执不下裁决就改代码或改预期。
- 注释中不得出现 `<p>` `</p>` `<ul>` `<li>` `<br>` `<code>` 等任何 HTML 标签；不得写解释代码字面动作的废话注释。
- 集合返回值禁为 `null`；不得在 `for` 循环内查库或调 RPC。
- 增量模式不得删除或修改存量接口既有字段。
- UI 禁高饱和廉价渐变，强制中性灰阶 + 单一主色。
- MySQL 禁 `SELECT *`；ES 禁动态映射；MQ 强制全局唯一 ID 幂等消费；SSH 仅限只读白名单命令。

## 7. 执行可追溯与落地合规校验

当用户询问「执行到哪一步/落地是否符合要求」时，运行校验器。

校验器为**双原生零依赖**实现，按操作系统选用，判定逻辑逐分支一致，**不需要 Python、Node 或任何第三方运行时**：

```
# Windows：PowerShell 5.1+ 自带
powershell -NoProfile -ExecutionPolicy Bypass -File <技能目录>/scripts/validate_pipeline.ps1 <项目根路径>

# macOS / Linux / Git Bash / WSL：sh + awk + grep 自带
sh <技能目录>/scripts/validate_pipeline.sh <项目根路径>
```

Windows 默认执行策略禁止运行本地脚本，故需 `-ExecutionPolicy Bypass`；ps1 已存为 UTF-8 with BOM，中文正常显示。sh 版为 POSIX 语法，兼容 macOS 自带 bash 3.2 与 Linux dash。

校验器读取微档案、产物目录（POINTER 解析）、CONTEXT_BUS.md、TRACE.md 与结构产物，输出当前状态/阶段/角色、**14 个分支**的落地判定（PASS/FAIL/MISSING/SKIP）、当前分支结论、合规结论与下一步应加载技能。退出码 1 表示当前分支存在不合规项，禁止跃迁。判定规则见 `references/execution-traceability.md`，特别是：QA_REJECTED 直通 IN_QA、未自验就进 IN_CR、架构未 ACCEPT 就进 CR、项目根残留产物，四类均必被拦截。

每次状态变更必须向 `<Artifact_Dir>/.ai-workflow/TRACE.md` 追加一行七列轨迹（详见 execution-traceability.md），只追加不覆写。

## 8. 全角色知识库（极速索引 + 分片直达）

**检索铁律**：任何知识查询先读 `references/knowledge-base/INDEX.md`（< 5KB 唯一入口），命中后**只读其指向的那一个分片**（均 < 6KB），禁止一次加载多个分片、禁止整篇加载 15KB 总纲、禁止遍历目录。仅核对红线时读 `references/IRON-CARD.md`（< 3KB）。未命中即登记 `Blocking_Issues`，禁止凭记忆作答。

INDEX 按六类成熟角色组织分片：产品工程师（role-pm）、UI/UX（role-ui）、架构师含任务分配（role-arch-0to1 / role-guard-inc / 00-tech-lead）、后端各语言（java/go/python/db/mw）、前端（web-by-framework）、测试工程师（role-qa + testing/test-cases 高效用例库）。工具事项见 `common/tooling-policy.md`：**扩展功能加工具先问开发者，未授权禁引入，其余不用考虑**。

两层规范事实源，禁止各角色另立标准，冲突优先级：铁律 > 角色排他职责 > 规则。

- **跨角色总纲** `references/knowledge-convergence.md`：铁律 IRON-1～IRON-20（违反即熔断）+ 规则 R1～R14（逐条达标）+ 17 角色索引矩阵。核心硬约束：
  - IRON-11 **禁止 AI 自由发挥写代码**：代码必须依据 ARCH_CONTRACT + TASK-N + 验收标准 + 技术栈库，禁凭记忆发明接口/字段/算法/版本；契约未覆盖即登记 `Blocking_Issues` 暂停。
  - IRON-12 **注释必写**：公共类/方法/函数/接口/复杂分支必写纯文本注释（格式 R2、禁 HTML/废话见 IRON-3）。
  - IRON-13 **默认禁止提交代码**：未经用户当次明确授权，禁 git add/commit/push/合并/tag/发布；授权须 CR+QA 全绿并走 git-workflow.md。
  - IRON-14 **0-TO-1 架构 + 数据表**：必须先产出整套架构设计与全面数据表设计（字段/键值/索引/审计/分库分表评估），否则禁止编码。
  - IRON-15 **INCREMENTAL 优先复用 + 兼容 + 性能**：优先结合现有项目，变更必附兼容性判定与性能评估，缺一禁止进 IN_CR。
  - IRON-16 **测试五维 100%**：AC 逐条 / 接口逐个 / 状态迁移逐条 / 五类边界 / 四态 4/4，报告显式写 `覆盖率: 100%`；代码覆盖率不可替代需求覆盖。
  - IRON-17 **产物外置零污染**：产物与全部 `*.sql` 写产物目录（SQL 进 `db/`），项目根只留 POINTER。
  - IRON-18 **自验先行**：写完必自验，`SELF_VERIFY.md` 六节 + 前后端八门禁 + 命令/输出/结论，`VERIFY_PASS` 才可上送。
  - IRON-19 **架构预验收**：`ARCH_ACCEPT.md` 五节 + 独立复跑，`ACCEPT` 才可进 CR 与测试。
  - IRON-20 **测试可信与冲突裁决**：缺陷四分类 + 二次独立复跑，`UNSTABLE` 禁打回；冲突走三方证据裁决落 `REFEREE.md` 并 `Notify` 同步。
- **分角色独立库** `references/knowledge-base/`：智能体被加载为某角色时，必须先查 `knowledge-base/ROUTER.md` 定位对应知识库并物理读取全文，禁止跨角色套用或凭记忆替代查询。**每个库均含「铁律」+「规则」两层**，缺层即视为知识库不合格。分三类：
  - `knowledge-base/roles/` — 7 个产研测/中枢角色，其中 role-qa 含测试三层 + 用例矩阵 + 冲突裁决、role-arch-0to1/role-guard-inc 含架构与数据表设计 + 预验收、role-pm 源自 BMAD-METHOD 且强制 `AC-ID`、role-ui 源自 ui-ux-pro-max + shadcn-ui、00-tech-lead 含三重职责（拆分/预验收/CR），均严格筛选。
  - `knowledge-base/stacks/` — 7 个技术栈（Java 阿里嵩山版 p3c、Web 按框架制定规范源自 airbnb/antfu/阿里F2E、Go uber-go、Python google、db、mw、ops）。
  - `knowledge-base/common/` — 5 份通用规范：`git-workflow.md`（默认禁提交/禁逆向合并/冲突 7 步/查日志）、`artifacts-location.md`（产物外置 + SQL 落库 + POINTER 协议）、`self-verify-and-accept.md`（自验六节八门禁 + 预验收五节）、`test-trust-and-referee.md`（缺陷四分类 + 二次复跑 + 冲突裁决 + 五维覆盖）、`tooling-policy.md`（加工具先问开发者）。

技术栈知识库标注精确来源与版本（如阿里《Java开发手册》嵩山版），并按技术栈分别制定规范，禁止一套规则套所有框架。查询不到对应条目须登记 `Blocking_Issues`，禁止臆造规范。

## 9. 参考资源（按需加载）

- `references/spec-v3.md` — v3.0 规约原文（19 文件拓扑、安装契约、数据 Schema、FSM、分批指令）。
- `references/three-stage-workflow.md` — 三阶段角色全表、每步输入/输出、模型层级与门禁。
- `references/schemas-and-fsm.md` — 微档案/互斥锁/上下文总线精确格式与 FSM 真值表。
- `references/generation-contract.md` — 20 文件生成清单、4 批次、结构模板与质量校验清单。
- `references/execution-traceability.md` — TRACE.md Schema、8 状态 14 分支、分支-结构-判定矩阵、FATAL 红线。
- `references/knowledge-convergence.md` — 全角色知识库总纲：铁律 IRON-1～IRON-20 + 规则 R1～R14 + 17 角色索引矩阵。
- `references/IRON-CARD.md` — 铁律速查卡（< 4KB，常驻可读）。
- `references/knowledge-base/INDEX.md` — 知识库唯一入口（< 5KB），意图→分片直达，禁止批量加载。

## 10. 产物外置与「自验 → 架构验收 → 测试」闭环

### 10.1 产物目录（IRON-17）

```
<AI_OMNI_ARTIFACT_HOME>/<slug>/        默认 ~/.ai-omni-brain/artifacts/<basename>-<hash8>/
├── PRD.md UI_SPEC.md ARCH_CONTRACT.md SCHEMA.md TASK_BOARD.md
├── SELF_VERIFY.md ARCH_ACCEPT.md QA_REPORT.md REFEREE.md
├── db/*.sql                            全部 DDL / 迁移 / 修数脚本
├── docs/*                              排障记录、评审纪要
└── .ai-workflow/{CONTEXT_BUS.md, TRACE.md, .lock}
<项目根>/.ai-workflow/POINTER.md        唯一允许残留（五行 Key: Value）
```

- 项目根禁止出现任何流程文档与 `*.sql`；`.gitignore` 必须含 `.ai-workflow/`（校验器强制检查，命中即 FAIL）。
- SQL 一律 `db/`，命名 `V<n>__<用途>.sql`；仅当项目已内置 Flyway/Liquibase 且用户明确要求入库时，才在 `ARCH_CONTRACT.md` 登记豁免。
- 详细规则与 slug 生成命令见 `knowledge-base/common/artifacts-location.md`。

### 10.2 三个新增门禁文件（缺一即拦截）

| 文件 | 产出角色 | 必备结构 | 通过标记 |
| :--- | :--- | :--- | :--- |
| `SELF_VERIFY.md` | 开发技能（含 db/mw） | 六节：元信息 / 后端门禁 / 前端门禁 / 契约与数据一致性 / 失败项闭环 / 结论 | `VERIFY_PASS` |
| `ARCH_ACCEPT.md` | 架构角色（0-1 / 增量 / 统筹） | 五节：元信息 / 契约一致性 / 自验可信度抽检 / 红线复核 / 结论 | `ACCEPT` |
| `REFEREE.md` | 产品 + 架构 + 测试三方 | 五节：争议点 / 证据清单 / 优先级判定 / 裁决结论 / 三方签署 | `SPEC_WINS`、`TEST_WINS` 或 `BOTH_PARTIAL` |

### 10.3 闭环顺序（禁止调换）

```
编码 → 自验(VERIFY_PASS) → 架构预验收(ACCEPT) → CR → 测试(五维100%) → DONE
```

- 自验必须含真实命令 + 输出摘要 + 结论；「已自测通过」类空话判自验造假。
- 架构必须独立复跑 ≥1 后端 + ≥1 前端门禁；与自验不一致即判「自验不可信」并回 `TODO`。
- 测试缺陷四分类（CODE/SPEC/TEST/ENV）+ 二次独立复跑；`UNSTABLE` 禁止打回；测试自身出错必须撤回并记误报。
- 测试与产品冲突：中止打回 → 三方证据裁决（契约与 PRD 断言 > 用户指令 > 两次一致复现 > 行业惯例）→ 落 `REFEREE.md` → `Notify: pm,arch,dev`。
- 覆盖率五维必须 100%，报告写 `覆盖率: 100%` 并附 `AC-xx → TC-xx` 映射。
- 细则见 `knowledge-base/common/self-verify-and-accept.md` 与 `knowledge-base/common/test-trust-and-referee.md`。
