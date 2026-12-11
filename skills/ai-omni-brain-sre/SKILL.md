---
name: ai-omni-brain-sre
description: 当用户要在自己的项目上做软件交付（需求→UI→架构→编码→自验→CR→测试→验收）、查 bug 定位根因、分析业务逻辑、写文档与注释规范、治理 MCP 与工具链、或校验本体系落地合规时使用。仅在软件工程领域触发：闲聊、翻译、文案、通用知识问答、资料检索等非工程任务一律不得加载。严格遵循 v3.0 规约，禁止占位符与跨状态跳跃。
agent_created: true
---

# AI Omni-Brain 三阶段系统工程编排器

## 0. 触发域（IRON-21，先判再加载）

**只有领域命中才加载本技能**，判定公式：`(工程动作词 ∧ 工程对象) ∨ 显式点名本体系`。

| 结论 | 条件 | 动作 |
| :--- | :--- | :--- |
| `STRONG` | 公式成立且对象是用户自己的项目/代码/仓库 | 按 FSM 启动，第一步 `00-profiler` |
| `WEAK` | 公式成立但对象是示例代码、第三方库、他人方案 | 先问一句「走完整三阶段交付，还是只要分析结论」 |
| `NONE` | 公式不成立（闲聊/翻译/文案/通用问答/资料检索/非工程报告） | 输出 `[OUT_OF_SCOPE] 该任务不属于本技能领域，未加载规则、未创建任何文件。` 后按普通问答作答 |

- `NONE` 任务**禁止**读 references、禁止建 `.ai-workflow/`、禁止建产物目录、禁止引用 IRON 编号。
- 工程动作词与对象清单、WRONG 触发示例见 `references/trigger-scope.md`（仅在判定边界模糊时读，常驻不必加载）。

## 1. 何时使用

- 用户要求按 ai-omni-brain 规范推进一个需求从定义到验收（`STRONG`）。
- **查 bug / 定位根因 / 复现 / 影响面 / 业务逻辑分析**（`Task_Type=BUGFIX|ANALYSIS`，由 `role-debug` 执行）。
- **接手存量项目 / 快速熟悉代码 / 改之前评估会不会踩坑与影响面**（`Mode=INCREMENTAL`，由 `role-recon` 执行）。
- **MCP / 工具链接入与治理**（由 `ops-mcp-governance` 执行，横切任意状态）。
- **仓库门面整理 / README 双语 / About 与 Topics / 目录树与徽章**（由 `ops-github-showcase` 执行，横切）。
- **发布帖 / 推广文案 / 社区发帖 / 去 AI 腔标题**（由 `ops-github-growth` 执行，横切；只写本地，禁推送发布）。
- 用户要求生成、校验或修复规约中的 25 个确定性文件（3 安装器 + 22 技能）。
- 用户要求按状态机调度角色、检查互斥锁或上下文总线。
- 用户要求查看「流程执行到了哪个分支、落地是否符合要求」并出合规报告。
- 用户要求整合或查询各角色共用的知识点规范（含文档逻辑图、注释架构意图）。
- 用户要求跨智能体/跨会话接手同一项目（`IRON-24` 记忆同步）。
- 用户要求四端（Codex / Cursor / WorkBuddy / Qwen）兼容路由。

## 2. 不可违背的铁律

1. **单一事实源**：所有规则以 `references/spec-v3.md` 原文为准，禁止凭记忆改写任何 Schema、路径或字数死线。
2. **单一动作 + 断点交接**：每次唤醒只执行 FSM 允许的一个动作；落盘后立即输出交接指令并终止当前对话。
3. **零占位符**：禁止 `...`、`// 其余类似`、`[此处省略]` 及一切省略写法；每个文件必须结构完整、含边界处理与精确校验规则。
4. **三阶段不越界**：定义（产品/需求）→ 构建（研发/拆分/UI-UX/排障）→ 保障（测试/验收），阶段内角色可迭代，阶段间必须过门禁。
5. **产物外置零污染（IRON-17）**：PRD/UI/契约/任务板/自验/验收/报告与**全部 `*.sql`** 一律写 `<Artifact_Dir>/<slug>/`，SQL 进 `db/`；业务项目根只留 `.ai-workflow/POINTER.md` 且 `.gitignore` 含 `.ai-workflow/`。禁止写进项目、禁止 `git add .`。
6. **自验先行（IRON-18）**：任何代码落盘后必须先自验并落 `SELF_VERIFY.md`（六节、前后端八门禁、每条含命令+输出+结论），`VERIFY_PASS` 才可上送架构。
7. **架构预验收（IRON-19）**：架构角色必须独立复跑 ≥1 后端 + ≥1 前端门禁并落 `ARCH_ACCEPT.md`，`ACCEPT` 才可进 `IN_CR` 与测试。
8. **测试可信与冲突裁决（IRON-20）**：缺陷四分类 + 二次独立复跑，`UNSTABLE` 禁打回；测试与产品冲突必须三方证据裁决并落 `REFEREE.md`，`Notify: pm,arch,dev` 同步后方可跃迁。
9. **文档必含逻辑图（IRON-22）+ 注释含架构意图（IRON-23）**：交付 md 无图即不合格；注释只翻译代码字面动作即违规。
10. **跨端先同步（IRON-24）+ MCP 凭据零落库（IRON-25）**：落后于 `SYNC_BUS.Seq` 禁写；凭据只允许环境变量或密钥库。

## 3. 三阶段工作流

| 阶段 | 覆盖步骤 | 主责技能 | 模型层 | 出口门禁 |
| :--- | :--- | :--- | :--- | :--- |
| 定义 DEFINE | 测绘 → 产品 → 需求分析 | `00-profiler` → `role-pm` | Tier-1 旗舰脑 | 微档案 + 产物目录 + POINTER + shard；业务状态机跃迁表 + 5 类异常边界 + 带 `AC-ID` 的可判定验收标准 + 状态机图；禁写实现代码 |
| 构建 BUILD | UI/UX → 架构研发 → 拆分任务 → 编码 → **自验 → 架构预验收** | `role-ui` → `role-arch-0to1`/`role-guard-inc` → `00-tech-lead` → `lang-*`/`db-*`/`mw-*` | Tier-3 极速手（UI/预验收 Tier-1/2） | 架构决策记录（含组件图）+ TASK-N + 幂等/防越权方案 + 四态 + `SELF_VERIFY.md=VERIFY_PASS` + `ARCH_ACCEPT.md=ACCEPT` |
| 构建 BUILD | **排障 / 业务分析**（`Task_Type=BUGFIX`\|`ANALYSIS`） | `role-debug` → 开发技能（BUGFIX 时） | Tier-2 逻辑盾 | `BUG_REPORT.md` 九节 / `ANALYSIS_REPORT.md` 七节，均含根因链或状态机图；SEV-1/2 或根因未明追加 `POSTMORTEM.md`；ANALYSIS 禁改源码 |
| 保障 ASSURE | 零容忍 CR → 测试 → 冲突裁决 → 验收 | `00-tech-lead`(CR) → `role-qa` → 三方裁决 | Tier-2 逻辑盾 | CR 100% 通过 + 五维覆盖 100% + 边界/回归报告 + 冲突已裁决 + 状态置 DONE |
| 横切 CROSS | **MCP / 工具链治理** | `ops-mcp-governance` | Tier-3 极速手 | `MCP_REGISTRY.md` 七列 + `docs/mcp-audit-*.md` + 凭据零落库 |

详见 `references/three-stage-workflow.md`。

## 4. 每次唤醒的执行协议

1. 物理读取 `~/.ai-omni-brain/CORE_ROUTER.md`；若不存在，按 `references/generation-contract.md` 先生成 SSOT。
2. **记忆同步（IRON-24）**：读 `~/.ai-omni-brain/memory/SYNC_BUS.md` 的 `Seq` 与本端 `~/.ai-omni-brain/agents/<agent_id>.state` 的 `Seen_Seq`。落后即按 `SYNC_FULL`/`SYNC_PARTIAL` 同步；`Pending_Writers` 非空或他端持锁未超时 → 输出 `[WAIT_SYNC]`/`[LOCKED]` 并挂起；领先（总线被回退）→ 停止并登记 `Blocking_Issues`。首句声明 `[MEMORY_SYNC] BUS_SEQ=x MY_SEQ=y 策略=… 已同步 n 条`。
3. **解析产物目录**：读 `<项目根>/.ai-workflow/POINTER.md` 的 `Artifact_Dir:`；缺失则扫描 `~/.ai-omni-brain/artifacts/*-<basename>`；仍未命中先由 `00-profiler` 建目录与 POINTER，**禁止退化为写项目根**。
4. 检查 `<Artifact_Dir>/.ai-workflow/.lock`：若存在且 `(当前 Unix 秒 - acquired_at) < ttl`，立即输出 `[LOCKED] 互斥锁正由 <holder> (<agent_client>) 持有（任务 <task_id>），当前操作已安全挂起。` 并终止。
5. 物理重读 `<Artifact_Dir>/.ai-workflow/CONTEXT_BUS.md`，按 `Current_State` + `Task_Type` 查 `references/schemas-and-fsm.md` 的跃迁真值表。
6. 只加载该状态唯一允许的技能；`TODO / CR_REJECTED / QA_REJECTED` 单次加载技能文件数 ≤ 3；`Task_Type=ANALYSIS` 仅加载 `role-debug`。
7. 执行单一动作，覆写更新 `CONTEXT_BUS.md`（≤ 40 行、13 字段）后删除 `.lock`；`TODO` 态内按「编码 → 自验 → 架构预验收」推进 `Self_Verify` 与 `Arch_Accept` 两个字段。
8. **写入收尾（IRON-24）**：追加 `memory/shards/<hash8>.md` 一行（含 `evidence`）→ `SYNC_BUS.Seq` +1 → 更新本端 `Seen_Seq`/`Heartbeat_At`/`Hold_Lock=NONE` → 写 `sessions/<hash8>__<agent>__<时间>.md`（≤12 行）。
9. 每次状态变更并释放锁后，输出 `⏸️ [PAUSE_FOR_HANDOFF] 状态已锁定为 <Next_State> | 任务: <Task_ID> | 请切换至 <Next_Model> 发送"继续"唤醒下一棒。` 并立即终止。

## 5. 生成确定性文件的约定

按 `references/generation-contract.md` 的 Batch 1→2→3→4 顺序输出规约枚举的全部 25 个路径（3 安装器 + 22 技能；原文标称 19/16 与其枚举矛盾，以枚举为准并已追加 5 个领域技能）；每文件独立代码块，代码块上方标注 `### File: <相对路径>`；每批结束输出 `⏸️ [BATCH-N COMPLETE] ...` 并停止，等待用户回复「继续 Batch N+1」。不得跳步或省略。

## 6. 熔断红线

- 不得跨状态跳跃；`QA_REJECTED` 修复后必须重走 CR。
- **产物不得写进业务项目根**（含任何 `*.sql`）；唯一允许残留 `.ai-workflow/POINTER.md`。
- **自验未 PASS 不得上送架构；架构未 ACCEPT 不得进 CR 与测试**。
- 不得以「已自测通过」等无命令无输出的表述充当自验；不得复用开发输出代替架构独立复跑。
- 测试不得未分类、未二次复跑就开缺陷；不得与产品单方争执不下裁决就改代码或改预期。
- 注释中不得出现 `<p>` `</p>` `<ul>` `<li>` `<br>` `<code>` 等任何 HTML 标签；不得写解释代码字面动作的废话注释。
- 集合返回值禁为 `null`；不得在 `for` 循环内查库或调 RPC。
- 增量模式不得删除或修改存量接口既有字段。
- **交付 md 无逻辑图、图与正文不一致 → IRON-22 违规，文档不合格**。
- **注释只翻译代码字面动作、缺文件头或方法五段 → IRON-23/IRON-3 违规，CR 打回**。
- **`Seen_Seq` 落后 `SYNC_BUS.Seq` 仍写入 → IRON-24 违规，本轮写入作废**。
- **凭据出现在任何文件或对话 → IRON-25/IRON-8 违规，立即轮换**。
- **非领域任务被加载并创建目录 → IRON-21 违规，撤销本轮全部产物**。
- **SEV-1/2 未止损就开始深挖根因、未抓三件套就重启、删日志改级别 → IRON-26 违规，本轮排障结论作废**。
- **存量项目未出 `PROJECT_MAP`/`PITFALL_REGISTER`/`IMPACT_MATRIX` 就改源码，或改前无基线 → IRON-27 违规，禁止进 IN_CR**。
- **对外文档只写一侧（无 `X.zh-CN.md` 镜像）、两侧 `rev` 不等、代码块不一致 → IRON-28 违规，文档类交付 FAIL**。
- **文案出现禁词、卖点指不到文件、执行 `git push`/`gh release`/发帖 API → IRON-29 违规，本轮增长任务作废**。
- **文本文件编码不合规（非 UTF-8、md/sh 含 CR、`.ps1` 缺 BOM、末尾缺换行、U+FFFD/NUL）或按字节截断中文 → IRON-30 违规；脚本输出不显式声明编码、重定向写文本带 BOM 或 UTF-16LE、二进制混入文本流 → IRON-31 违规。交付 FAIL，禁同步 SSOT**。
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

校验器读取微档案、产物目录（POINTER 解析）、CONTEXT_BUS.md（含 `Task_Type`）、TRACE.md 与结构产物，输出当前状态/阶段/角色/任务类型、**16 个分支**的落地判定（PASS/FAIL/MISSING/SKIP）、当前分支结论、合规结论与下一步应加载技能。退出码 1 表示当前分支存在不合规项，禁止跃迁。判定规则见 `references/execution-traceability.md`，特别是：QA_REJECTED 直通 IN_QA、未自验就进 IN_CR、架构未 ACCEPT 就进 CR、项目根残留产物、交付 md 无逻辑图、ANALYSIS 类型改了源码、`MCP_REGISTRY` 含明文凭据、`Seen_Seq` 落后仍写入，七类均必被拦截。

每次状态变更必须向 `<Artifact_Dir>/.ai-workflow/TRACE.md` 追加一行七列轨迹（详见 execution-traceability.md），只追加不覆写。

## 8. 全角色知识库（极速索引 + 分片直达）

**检索铁律**：任何知识查询先读 `references/knowledge-base/INDEX.md`（< 8KB 唯一入口），命中后**只读其指向的那一个分片**（均 < 8KB），禁止一次加载多个分片、禁止整篇加载总纲、禁止遍历目录。只知关键词而不知落点时，跑 `sh scripts/kb_query.sh "关键词"` 由两级有序索引返回 `路径:起行-止行`，只读该区间（R24）。仅核对红线时读 `references/IRON-CARD.md`（< 9KB）。未命中即登记 `Blocking_Issues`，禁止凭记忆作答。

INDEX 按六类成熟角色组织分片：产品与页面（`roles/role-pm`、`roles/role-ui`、`product/` 9 片）、架构师含任务分配（role-arch-0to1 / role-guard-inc / 00-tech-lead）、排障与业务分析（role-debug）、后端各语言（java/go/python/db/mw）、前端（web-by-framework）、测试与 UI 测试（role-qa + `testing/` 8 片，其中 UI 测试专章 3 片）。工具事项见 `common/tooling-policy.md`：**扩展功能加工具先问开发者，未授权禁引入**；MCP 与外部工具链见 `common/mcp-governance.md`。

**两份专用分发包**（给产品、给测试）由总库同步生成，详见第 11 节；总库全量依旧保留，包内 `references/` 禁手改。

两层规范事实源，禁止各角色另立标准，冲突优先级：铁律 > 角色排他职责 > 规则。

- **跨角色总纲** `references/knowledge-convergence.md`：铁律 IRON-1～IRON-36（违反即熔断）+ 规则 R1～R29（逐条达标）+ 24 角色 × 65 条索引矩阵。核心硬约束：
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
  - IRON-21 **领域触发域**：非领域任务一律不加载、不建目录、不引用规则（`references/trigger-scope.md`）。
  - IRON-22 **文档必含逻辑图**：交付 md 必有 Mermaid（节点 ≥3）或 ASCII 图，图文同名同义，改文同轮改图。
  - IRON-23 **注释含架构意图**：文件头/类型/方法/分支四层，只翻译代码字面动作判违规。
  - IRON-24 **跨智能体与跨会话记忆同步**：`SYNC_BUS` 序号 + `agents/*.state` 心跳 + `memory/shards/` 分片；落后禁写，可部分同步，收尾必递增。
  - IRON-25 **MCP 治理**：四要素确认、凭据零落库、最小权限、白名单、可退役可降级。
  - IRON-26 **故障先止损后根因**：`SEV-1/2` 先回滚/降级/限流/扩容/修数/重启止血并记录回退方式，禁未止血深挖；重启前抓三件套，禁删日志改级别毁现场。
  - IRON-27 **存量先测绘**：INCREMENTAL 首次接手/影响≥3文件/跨模块必须先出三产物，每变更绑定影响面与回归锚点；未理解代码禁删改，重构与功能分开，写法服从项目既有约定。
  - IRON-28 **双语文档同步**：对外文档成对 `X.md`（英文权威）+ `X.zh-CN.md`（中文镜像），`SYNC` 锚 `rev` 相等、标题层级数相等、代码块逐字相同；冲突以英文为准；代码/命令/路径/编号不译，中文侧禁新增承诺（`common/bilingual-docs.md`）。
  - IRON-29 **开源宣传真实性与禁发布**：卖点必须指到真实文件路径，禁词出现即重写整段；**绝对禁止** `git push`、`gh release`、发帖 API 等远程写操作，发布只能人工执行（`common/growth-posting.md`）。
  - IRON-30 **编码零乱码**：写文本一律 UTF-8 无 BOM + LF + 末尾换行（`.ps1` 例外：必带 BOM，换行 LF/CRLF 均可但不混用）；禁 `cut -c` 等字节截断中文；写后必过五项校验，未过禁判完成禁提交；历史混用同批修复（`common/encoding-hygiene.md`）。
  - IRON-32 **页面规格先行**：无 `UI_SPEC.md`（页面清单 `PAGE-ID` + 七要素 + ASCII 线框）禁写前端代码；一页一职（主区块 ≤ 3、主列表/主表单 ≤ 1、主操作 ≤ 5）；0-1 走正向、存量必走 UI 逆向并附现网证据；页面→接口→任务三向不得断链（`common/ui-spec-first.md`）。
  - IRON-33 **租户隔离**：租户上下文只从令牌/服务端代管凭据解析，禁读 Header/Query/Body 的 tenantId；每条租户查询必带 `tenant_id` 且由数据访问层统一注入；跨租户零容忍；MQ/定时/线程池显式传上下文并清理（`roles/role-admin-multi-tenant.md`）。
  - IRON-34 **技能可执行表达**：每条强制条款带数字或封闭枚举，禁"适当/尽量/合理/必要时"；结构固定为来源→决策表→条款→模板→验收→铁律引用；入口 < 32KB、INDEX < 8KB、CARD < 10KB、单片 < 8KB；锚点只增不改，改片必重建索引并登记 `SOURCES.md`（`common/skill-authoring.md`）。
  - IRON-31 **跨系统输出零乱码**：脚本显式声明输出编码（sh `LC_ALL=C.UTF-8`、PS `[Console]::OutputEncoding`、Python `PYTHONIOENCODING`）；重定向写文本用无 BOM UTF-8（禁裸 `>`/`Out-File -Encoding utf8`）；禁二进制混流；管道两端一致（`common/encoding-hygiene.md`）。
  - IRON-35 **设计基线唯一**：UI 测试须锁版本化 Figma 基线（file key + `version` + `node-id` + 导出 PNG + token 表），缺一 `BLOCKED_NO_BASELINE`；禁「最新稿」/以现状为基线；变更须出变更单（`testing/uitest-figma-baseline.md`）。
  - IRON-36 **项目记忆禁锢**：改文件必走四步闭环（CHANGELOG→域片锚点→重建 INDEX→更新 META），缺一 `MEMORY_DRIFT` 本轮作废；新会话按索引加载 ≤3 域片、≤24KB，禁整库注入；测试与产品各自单独处理（`common/project-memory.md`）。
- **分角色独立库** `references/knowledge-base/`：被加载为某角色时先查 `knowledge-base/ROUTER.md`（首选 `INDEX.md`）定位并物理读取，禁跨角色套用或凭记忆替代。**每库含「铁律」+「规则」两层**，缺层不合格。分五类：
  - `roles/` 13 片：产品、UI/UX、从零/增量架构、后台系统、多租户、存量测绘、任务统筹/CR、排障、门面、增长、QA、测绘（详见 `ROUTER.md`）。
  - `stacks/` 9 片：Java p3c、Java 分层/DTO、接口契约、Web 按框架、Go、Python、db、mw、ops。
  - `common/` 29 片：git、产物、自验、测试可信、工具链、文档图、注释、MCP、跨端记忆、项目记忆；排障 5、存量认知 4、开源 3、安全编码 3、页面前端 3、技能表达 1（详见 `INDEX.md`）。
  - `product/` 9 片：需求发现/PRD/AC/域模型/页面任务 + UI 视觉与四态/线框/Figma 交付。
  - `testing/` 9 片：用例库 + 门禁/裁决/接口数据/性能安全 + 需求追踪 1 + **UI 测试专章 3 片**（Figma 基线、视觉回归、验收矩阵）。

技术栈知识库标注精确来源与版本（如阿里《Java开发手册》嵩山版），并按技术栈分别制定规范，禁止一套规则套所有框架。查询不到对应条目须登记 `Blocking_Issues`，禁止臆造规范。

## 9. 参考资源（按需加载）

- `references/spec-v3.md` — v3.0 规约原文（19 文件拓扑、安装契约、数据 Schema、FSM、分批指令）。
- `references/trigger-scope.md` — 领域触发域：三层判定、动作词/对象清单、NONE 清单（判定边界模糊时才读）。
- `references/three-stage-workflow.md` — 三阶段角色全表（含排障与横切治理）、每步输入/输出、模型层级与门禁。
- `references/schemas-and-fsm.md` — 微档案/互斥锁/上下文总线（13 字段）/FSM 真值表/Task_Type 门禁表。
- `references/generation-contract.md` — 25 文件生成清单、4 批次、结构模板与质量校验清单。
- `references/execution-traceability.md` — TRACE.md Schema、8 状态 21 分支、分支-结构-判定矩阵、FATAL 红线。
- `references/knowledge-convergence.md` — 全角色知识库总纲：铁律 IRON-1～IRON-36 + 规则 R1～R29 + 24 角色 × 65 条索引矩阵。
- `references/IRON-CARD.md` — 铁律速查卡（< 10KB，常驻可读）。
- `references/knowledge-base/INDEX.md` — 知识库唯一入口（< 8KB），意图→分片直达，禁止批量加载。
- `references/knowledge-base/SOURCES.md` — 来源与复审登记（90 天周期，新增分片必须登记）。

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

### 10.4 文档逻辑图与注释架构意图（IRON-22 / IRON-23）

| 对象 | 硬要求 | 判定 |
| :--- | :--- | :--- |
| 任何交付 `.md` | 至少 1 个 Mermaid 块（节点行 ≥3）或 ASCII 图（`+---+`/`\|`/`-->` 三符号齐备）；图紧邻解释段落 | 无图即 `IRON-22 FAIL` |
| `PRD.md` | 业务状态机图（`stateDiagram-v2`），状态名与跃迁表逐行对应 | 缺图或图不符即 FAIL |
| `ARCH_CONTRACT.md` / `SCHEMA.md` | 组件图（含禁止依赖方向）+ `erDiagram`（标主外键索引） | 缺图即 FAIL |
| `BUG_REPORT.md` / `ANALYSIS_REPORT.md` | 根因链因果图 / 领域模型图 + 状态机图 | 缺图即 FAIL |
| 全部源码 | 文件头（职责 + 依赖方向 + 对外契约）、类型（角色 + 不变量 + 线程模型）、方法（做什么 / 参数语义 / 返回差异 / 异常副作用 / 幂等性能）、复杂分支（why，分支体 ≥15 行强制） | 缺层即 `IRON-23` 违规 |

图型选择：流程 `flowchart`、状态 `stateDiagram-v2`、交互 `sequenceDiagram`、数据 `erDiagram`、结构 `flowchart LR + subgraph`、根因 `flowchart TD`。细则见 `common/doc-architecture.md` 与 `common/comment-architecture.md`。

### 10.5 跨智能体与跨会话记忆同步（IRON-24）

```
~/.ai-omni-brain/memory/SYNC_BUS.md            唯一序号源（Seq 单调递增）
~/.ai-omni-brain/memory/shards/<hash8>.md      项目记忆分片（追加式，六字段）
~/.ai-omni-brain/agents/<agent_id>.state       各端 Seen_Seq / Heartbeat / Hold_Lock
~/.ai-omni-brain/sessions/<hash8>__<agent>__<时间>.md   会话交接摘要（≤12 行）
```

- **执行前五步**：读 `Seq` → 读本端 `Seen_Seq` → 比较（等则继续、落后则同步、领先则停）→ 查 `Pending_Writers`（非空则 `[WAIT_SYNC]` 挂起）→ 查 `Hold_Lock`（他端持有则 `[LOCKED]` 挂起）。
- **三策略**：`SYNC_FULL`（首次或落后 >50 条）、`SYNC_PARTIAL`（落后 ≤50 条，只读本项目 shard 的 `seq > MY_SEQ` 增量）、`SYNC_SKIP`（已最新）。
- **写入收尾四步**：追加 shard（含 `evidence`）→ `Seq` +1 → 更新本端 `Seen_Seq`/`Heartbeat_At` → 写交接摘要。shard 只追加，禁改删历史。
- 状态真相仍以物理重读 `CONTEXT_BUS.md` 为准；shard 与 BUS 冲突以 BUS 优先并记 `supersedes`。细则见 `common/cross-agent-memory.md`。

### 10.6 MCP 与工具链治理（IRON-25）

- **四要素先确认**：用途、数据范围、权限级别、凭据来源；缺一不接入，禁止"先装上试试"。
- **凭据零落库**：只允许环境变量或系统密钥库，禁写仓库/产物/`*.md`/配置明文/日志/对话；`MCP_REGISTRY.md` 的 `Credential_Source` 只写变量名。
- **七列登记**：`Name / Purpose / Transport / Tools_Allowed / Permission / Credential_Source / Owner`，另附退役记录。
- **最小权限**：默认 `READ`；写操作逐条登记；禁管理员、禁全库全表全租户通配、禁白名单外调用。
- **五步接入**：四要素确认 → 权限定级 → 凭据外置 → 只读冒烟（记输入输出与耗时）→ 断开降级演练；退役三步：删配置 → 吊销凭据 → 写记录。
- 细则见 `common/mcp-governance.md`；校验器 `B9-MCP` 分支检查七列 + 凭据指纹（`sk-`/`ghp_`/`AKIA`/`xoxb-`/`password=`/`token=`/`BEGIN PRIVATE KEY`）。

## 11. 两份专用分发包（总库同步，新增 IRON-35 / R28）

总库依旧全量保留、是唯一事实源；两份包只是导出的专用副本，不产生第二套标准。

| 包 | 给谁 | 内容 | 入口 |
| :--- | :--- | :--- | :--- |
| `packages/product/` | 产品 / UI | 需求发现、PRD 九节、AC 断言、域模型、页面任务清单、**UI 设计规格**（token / 四态 / 线框密度 / 逆向 / Figma 交付） | `packages/product/SKILL.md` |
| `packages/qa/` | 测试 / 质量 | 用例、门禁、五维 100%、缺陷四分类、接口/数据/性能/安全；**UI 测试专章**在 `references/ui-test/` | `packages/qa/SKILL.md` |

**同步协议**：`sh scripts/sync_packages.sh`（PowerShell 用 `.ps1`），`--check` / `-Check` 只查漂移。清单 `packages/manifest.tsv`（TAB 三列，52 条），摘要 `packages/SYNC.md`（SHA256）。改知识顺序：改总库分片 → 登记 manifest 与 `SOURCES.md` → 重跑同步 → `--check` 零漂移 → 重建 `index/`。缺失、内容不一致、清单外副本任一即 `SYNC_DRIFT`，禁交付该包；安装器末尾自动同步。包内 `references/` 禁手改。

**编号**：产品 `PM-01…12` / `UI-01…12`，测试 `QA-01…14` / `UT-01…12`，显式引用全局 IRON/R；优先级：总库铁律 > 角色排他职责 > 包内编号 > 总库规则。

**UI 测试（Figma）**：IRON-35 要求版本化基线（file key + `version` + `node-id` + 导出 PNG + token 表），缺一 `BLOCKED_NO_BASELINE`，禁「最新稿」、禁以现状为基线；R28 十项阈值（全页像素 ≤0.10%、单区块 ≤0.30%、偏移 ≤1px、ΔE2000 ≤2.0、字体四值精确匹配、遮罩 <20%）每项附实测值。Figma 令牌只写变量名（IRON-25），接入可走 REST / Dev Mode MCP / 离线导出。`UI_TEST_REPORT.md` 不替代 `QA_REPORT.md` 的五维覆盖结论。

## 12. 项目记忆（IRON-36 / R29，防上下文溢出）

**总库维护一套针对项目的记忆来禁锢模型**：模型每次改东西必须同步记忆，下次直接快速查找加载，禁整库注入。

| 项 | 规定 |
| :--- | :--- |
| 协议 | `common/project-memory.md`：五类文件、封闭 6 域、四步闭环、十项预算 |
| 运行态 | `~/.ai-omni-brain/memory/projects/<hash8>/`，不进业务项目根 |
| 分域 | 产品包 `core,product,ui-design`；测试包 `core,qa,ui-test`；**测试与产品单独处理**，禁跨域 |
| 闭环 | `pm_sync.sh <MEM_DIR> <域> <file> <fact> <evidence>`；Seq 复用 SYNC_BUS，缺一步 `MEMORY_DRIFT` |
| 加载 | 入口 ≤ 8KB → `pm_query.sh` 命中 ≤ 3 域片 → 只读 `路径:起行-止行`；总量 ≤ 24KB |
| 校验 | `pm_sync.sh --check` / `check_memory.sh` / `selftest_memory.sh`（18 例）/ 双引擎 INDEX 字节一致 / `B9-MEMORY` |

