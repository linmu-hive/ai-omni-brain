<!-- SYNC: readme | rev: 5 | src: en | updated: 2026-12-11 -->
# ai-omni-brain

![skills](https://img.shields.io/badge/skills-22-blue)
![iron rules](https://img.shields.io/badge/iron_rules-36-critical)
![knowledge shards](https://img.shields.io/badge/knowledge_shards-69-informational)
![runtime deps](https://img.shields.io/badge/runtime_deps-0-brightgreen)
![validators](https://img.shields.io/badge/validators-2_native-success)
![PRs](https://img.shields.io/badge/PRs-welcome-brightgreen)

**给 AI 编码智能体的角色化软件工程体系**：8 状态机、36 条铁律、69 个知识分片、两份同步专用包、一套两级检索索引，外加两个原生校验器——任一阶段被跳过，校验器直接拒绝放行。零运行时依赖：规则是纯 Markdown，校验只依赖系统自带的 POSIX `sh` 或 Windows PowerShell。

[English](README.md) · [安装](INSTALL.md) · [路由](CORE_ROUTER.md) · [铁律全文](skills/ai-omni-brain-sre/references/knowledge-convergence.md)

## 解决什么问题

AI 写代码很快，跳步骤更快。真正的故障很少是语法错，而是**某个阶段被跳过了**：没有 PRD、没做影响面分析、测试"通过"是因为根本没跑、一次"修复"悄悄改坏了三个调用方。

| 平时怎么坏 | 这套怎么拦 |
| :--- | :--- |
| 一句话直接跳到写代码 | 3 阶段 8 状态，每轮只允许一个动作 |
| "测试通过了"但磁盘上没有文件 | `IRON-10`：没有物理文件不得判 PASS |
| 评审靠感觉 | 零容忍 CR：违规必须给 `[文件:行号->规则]` |
| 重启一下就算修好了 | `IRON-26`：先止血再找根因，禁毁现场 |
| 没读懂就改老代码 | `IRON-27`：先测绘出三份产物，才允许动源码 |
| 英文 README 和中文版说的事不一样 | `IRON-28`：成对文件、`rev` 相等、结构等价 |

以上每一条都有机器判定：校验器逐分支打印结论，任一不合规立即退出码 `1`。

## 架构

```mermaid
flowchart LR
    U["User request"] --> G{"Domain match?<br/>IRON-21"}
    G -- "no" --> N["OUT_OF_SCOPE<br/>no files created"]
    G -- "yes" --> P["00-profiler<br/>micro-profile + Mode"]
    P --> D["Stage 1 · Define<br/>pm / ui / arch / tech-lead"]
    D --> B["Stage 2 · Build<br/>lang / db / mw skills"]
    B --> V["Self-verify<br/>+ arch pre-accept"]
    V --> C["Stage 3 · Assure<br/>CR then QA then REFEREE"]
    C --> F["DONE"]
    B --> R["role-recon<br/>recon before legacy edits"]
    C -.-> S["showcase / growth<br/>bilingual docs"]
```

让它"能被执行"而不是"写在纸上"的，是三个性质：

- **每轮只做一个动作**：每次唤醒只完成 FSM 允许的那一步，落盘后立即交接并停止。
- **产物就是证据**：磁盘上没有文件，结论一律不认。
- **规则靠查不靠记**：每个角色按索引命中**唯一一个**分片并物理读取全文，禁止凭记忆作答。

## 快速开始

### Windows

```powershell
cd D:\ai-omni-brain
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### macOS / Linux

```bash
cd /path/to/ai-omni-brain
bash install.sh
```

安装器做四件事：建立 `~/.ai-omni-brain` 单一事实源；把 23 个技能目录联接进智能体技能目录；把 `CORE_ROUTER.md` 映射为 Codex / Cursor / Qwen 的入口文件；把 `.ai-workflow/` 追加进全局 gitignore。手动步骤见 [INSTALL.md](INSTALL.md)。

## 目录结构

```
ai-omni-brain/
├── CORE_ROUTER.md                 四端统一入口（Codex / Cursor / WorkBuddy / Qwen）
├── install.sh                     POSIX 安装器（macOS / Linux / Git Bash / WSL）
├── install.ps1                    Windows 安装器（PowerShell 5.1+）
├── README.md                      英文版（权威执行版）
├── README.zh-CN.md                中文版（结构等价镜像）
├── docs/REPO_PRESENTATION.md      About 文案、Topics、徽章、事实清点表
├── docs/GROWTH_DRAFTS.md          发布文案：About、Codex、Reddit、V2EX（仅本地）
└── skills/
    ├── ai-omni-brain-sre/         元技能：编排 + 知识库 + 校验器
    │   ├── SKILL.md
    │   ├── references/            FSM、Schema、铁律、69 个分片
    │   └── scripts/               validate_pipeline.sh / validate_pipeline.ps1
    ├── 00-profiler/               微档案与 Mode 判定
    ├── 00-tech-lead/              任务拆分、零容忍 CR、预验收
    ├── role-pm/                   需求、状态跃迁、AC 编号
    ├── role-ui/                   UI 规格、四态、防连点
    ├── role-arch-0to1/            从零架构与数据模型
    ├── role-guard-inc/            增量守护：复用、兼容、性能
    ├── role-recon/                存量测绘：结构、坑表、影响面、基线
    ├── role-debug/                分诊、取证、根因、复盘
    ├── role-github-showcase/      README、About、Topics、目录树
    ├── role-github-growth/        发布文案、标题、真实性核对
    ├── role-qa/                   用例设计、100% 覆盖、冲突裁决
    ├── lang-java-core/            Java（阿里嵩山版）
    ├── lang-java-comment/         Java 注释架构意图
    ├── lang-ts-core/              TypeScript
    ├── lang-ts-comment/           TypeScript 注释架构意图
    ├── lang-go-core/              Go（uber-go）
    ├── lang-python-core/          Python（google style）
    ├── db-mysql-redis/            MySQL / Redis
    ├── mw-es-mq/                  Elasticsearch / 消息队列
    ├── ops-ssh-log/               只读远程排障
    ├── ops-deploy-audit/          部署审计与回滚
    ├── ops-mcp-governance/        MCP 登记、凭据、退役
    └── ops-github-showcase/       仓库门面技能入口
```

## 三阶段与八状态

| 阶段 | 状态 | 主责 | 产物 |
| :--- | :--- | :--- | :--- |
| 1 · 定义 | `UNPROFILED` | `00-profiler` | 微档案、Mode |
| 1 · 定义 | `NEW` | `role-pm` → `role-ui` → 架构 → `00-tech-lead` | PRD、UI 规格、架构契约、任务板 |
| 2 · 构建 | `TODO` | `lang-*` / `db-*` / `mw-*` | 代码与意图注释 |
| 2 · 构建 | `TODO`（自验） | 开发技能自查 | `SELF_VERIFY.md`，`VERIFY_PASS` |
| 2 · 构建 | `TODO`（预验收） | 架构角色 | `ARCH_ACCEPT.md`，`ACCEPT` |
| 3 · 保障 | `IN_CR` | `00-tech-lead` | 审查记录 |
| 3 · 保障 | `CR_REJECTED` | 对应开发技能 | 修复后回 `IN_CR` |
| 3 · 保障 | `IN_QA` | `role-qa` | `QA_REPORT.md`，覆盖率 100% |
| 3 · 保障 | `IN_QA`（冲突） | 产品 + 架构 + 测试 | `REFEREE.md` |
| 3 · 保障 | `QA_REJECTED` | 对应开发技能 | 修复后**必须**重回 `IN_CR` |
| 完成 | `DONE` | 无 | 验收报告 |

横切分支可在任意状态运行：`B2-DIAG`（排障/业务分析）、`B9-MCP`、`B9-SHOWCASE`、`B9-GROWTH`、`B9-BILINGUAL`。校验器对全部 21 个分支逐条判定。

## 知识库怎么查

只读一个分片，不加载整个库。`INDEX.md` 是唯一常驻文件，命中一行只对应一个分片。

```text
references/knowledge-base/INDEX.md     唯一常驻入口（< 8KB）
references/knowledge-base/ROUTER.md    按角色精确定位的备用路由表
references/IRON-CARD.md                36 条铁律一句话速查卡
```

69 个分片、单片均小于 8KB：13 个角色片、9 个技术栈片、9 个测试片（其中 3 片 UI 测试专章、1 片需求追踪）、29 个通用片、9 个产品/UI 规格片（git、产物、自验、测试可信、工具链、文档、注释、MCP、记忆、项目记忆、编码、数据安全、检索索引、排障 5 片、存量认知 4 片、开源 3 片）。分片由两级有序索引（`scripts/kb_query.sh`）定位，返回 `路径:起行-止行`，模型只读命中段落而不是整篇文件。查不到就停：登记 `Blocking_Issues: 知识库无覆盖`，不许临场发挥。

## 36 条铁律

| 分组 | 铁律 | 谁来拦 |
| :--- | :--- | :--- |
| 流程完整性 | `IRON-1` 打回必重走 CR · `IRON-2` 读写前查锁 · `IRON-10` 无文件不判 PASS | 分支判定 |
| 代码卫生 | `IRON-3` 注释禁 HTML · `IRON-4` 集合禁 null · `IRON-6` 禁 `SELECT *` · `IRON-7` MQ 幂等 | `B2-CODE` 扫描 |
| 变更安全 | `IRON-5` 禁改存量字段 · `IRON-15` 复用 + 兼容 + 性能 · `IRON-27` 存量先测绘 | `B1-RECON`、`B1-ARCH` |
| 证据链 | `IRON-18` 写完自验 · `IRON-19` 架构预验收 · `IRON-20` 缺陷四分类裁决 | `B2-VERIFY`、`B2-ACCEPT`、`B5-REF` |
| 交付 | `IRON-16` 五维 100% · `IRON-17` 产物外置 · `IRON-13` 默认禁提交 | `B5-QA`、污染扫描 |
| 文档与记忆 | `IRON-22` 文档必含逻辑图 · `IRON-23` 注释含意图 · `IRON-24` 先同步后写 · `IRON-28` 双语成对 · `IRON-30` 编码零乱码（UTF-8 / LF / 禁字节截断）· `IRON-31` 跨系统输出编码 · `IRON-36` 改东西必同步项目记忆 | `B9-BILINGUAL`、`B9-ENCODING`、`B9-MEMORY` |
| 产品界面 | `IRON-32` 先页面规格后代码 · `IRON-34` 技能必须可执行表达 · `IRON-35` UI 测试须有版本化 Figma 基线 | `B1-UI` 扫描、`check_ui_baseline` |
| 多租户 | `IRON-33` 租户上下文只取可信源 · 每条查询带 `tenant_id` | `B1-ARCH` 扫描 |
| 运维 | `IRON-26` 先止血后根因 · `IRON-25` 凭据零落库 · `IRON-29` 禁远程发布 | `B2-DIAG`、`B9-MCP`、`B9-GROWTH` |

全文、违反后果与 24 角色 × 65 条索引矩阵见 `references/knowledge-convergence.md`。

## 两份专用分发包

总库依旧全量保留、是唯一事实源。每次同步从总库导出两份包：给产品/UI 人员一份，给测试人员一份。UI 测试放在测试包内部（Figma 基线、视觉回归、a11y 与跨浏览器矩阵），不另立第三套标准。

```text
packages/manifest.tsv            sync manifest (TAB: source / bundle / destination)
packages/SYNC.md                 generated SHA256 record (52 entries)
packages/product/SKILL.md        product + UI spec bundle
packages/qa/SKILL.md             testing + UI-test bundle
packages/qa/references/ui-test/  UI testing chapter (6 shards)
packages/product/references/ui-design/  UI design spec chapter (5 shards)
packages/qa/references/qa-requirement-trace.md  requirement-to-result trace
scripts/sync_packages.sh         sync from total library
scripts/sync_packages.ps1        PowerShell equivalent
```

包内 `references/` 是逐字节副本，**禁手改**：改知识一律改总库分片 → 登记 `manifest.tsv` → 重跑同步 → `sh scripts/sync_packages.sh --check` 确认零漂移。缺失、内容不一致、清单外副本任一即报 `SYNC_DRIFT`，禁止交付该包。安装器会自动执行一次同步。

项目记忆（`IRON-36` / `R29`）与跨智能体同步总线是两套机制：每个项目在 `~/.ai-omni-brain/memory/projects/<hash8>/` 下有一份版本化、分域的记忆。模型每次改东西必须追加 CHANGELOG 一行、域片锚点、重建索引并更新 META，`scripts/pm_sync.sh --check` 否则判 `MEMORY_DRIFT`。新会话只读入口索引，再用 `scripts/pm_query.sh` 加载最多三片域记忆（`路径:起行-止行`），防止上下文溢出。产品包与测试包各带自己隔离的域镜像。

## 产物不进你的仓库

```
~/.ai-omni-brain/artifacts/<项目名>-<hash8>/     全部流程产物都在这里
├── PRD.md  UI_SPEC.md  ARCH_CONTRACT.md  SCHEMA.md  TASK_BOARD.md
├── SELF_VERIFY.md  ARCH_ACCEPT.md  QA_REPORT.md  REFEREE.md
├── db/*.sql                   建表、迁移、修数一律不落业务仓库
└── .ai-workflow/              状态、轨迹、互斥锁

你的项目/.ai-workflow/POINTER.md     唯一残留：五行指路，已被 gitignore
```

校验器跑完给出逐分支结论、铁律横切检查与下一步应加载技能：

```text
[PASS] TODO          BUILD   dev:self-verify                SELF_VERIFY.md
[PASS] TODO          BUILD   arch:pre-accept                ARCH_ACCEPT.md
[PASS] IN_QA         ASSURE  role-qa                        QA_REPORT.md
[PASS] IRON-17  项目根零产物残留，产物位于外置目录
```

反向用例全部退出码 `1`：PRD 里某个 `AC-xx` 未被引用 → `B5-QA` FAIL；有冲突标记却无 `REFEREE.md` → `B5-REF` FAIL；项目根出现 `PRD.md` → `IRON-17` FAIL；改了代码没自验 → `B2-VERIFY` FAIL。

## 零依赖

| 组件 | 运行环境 |
| :--- | :--- |
| 22 个技能、69 个分片、2 份专用包、全部规则 | **无**，纯 Markdown |
| `install.ps1`、`validate_pipeline.ps1` | Windows PowerShell 5.1+（系统自带） |
| `install.sh`、`validate_pipeline.sh` | POSIX `sh` + `awk` + `grep`（系统自带） |

本仓库不含任何 `.py` 文件。Python 只作为**被支持的目标语言**出现在 `stacks/python-google.md` 与 `skills/lang-python-core`。

## 双语文档

英文是智能体执行的权威版，中文是人审阅的镜像版。两侧都带同步锚 `<!-- SYNC: slug | rev: n | src: en -->`，校验器会拒绝 `rev` 不等、标题数不等、代码块不一致的配对。代码、命令、路径、错误码、规则编号一律不译。代价是每份对外文档多一个文件；换来的是智能体与评审者不可能读到两份不同的契约。

## 边界与不支持

- **不是通用助手**：闲聊、翻译、通用问答、资料检索明确不在范围内（`IRON-21`），命中即回 `[OUT_OF_SCOPE]` 且不建任何文件。
- **不是代码生成器**：它管的是"智能体怎么干活"——阶段、证据、拒绝权，不管你选哪个框架。
- **单写者假设**：跨端协作需要 `SYNC_BUS` 与 agent 锁；同一份产物被并发写入不会自动合并。
- **必须有人参与**：没有你的明确确认，任何阶段都不推进。
- **校验器只管产物不管意图**：它能判断 PRD 该有的章节、数字、图是否齐全，判断不了这份 PRD 写得好不好。

## 参与与许可

- 欢迎 Issue 与 PR，尤其是新的技术栈分片（语言、中间件、云厂商）。
- 提 PR 前先读 `common/git-workflow.md`：禁逆向合并、冲突按 7 步处理、未授权禁提交。
- 文档必须成对（`X.md` + `X.zh-CN.md`）且结构等价；`sh scripts/validate_pipeline.sh <repo>` 必须退出 `0`。
- 许可：MIT（见 `LICENSE`）。
