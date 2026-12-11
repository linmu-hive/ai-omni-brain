# ai-omni-brain

一套面向 AI 编码智能体的**三阶段软件工程体系**：把「产品 → 需求 → 研发 → 拆分任务 → UI/UX → 测试 → 验收」整条链路，固化成可被智能体严格执行的角色技能、状态机、铁律与知识库。

不需要 Python、Node 或任何第三方运行时——全部为纯 Markdown，配两枚操作系统原生的校验脚本。

---

## 这套东西解决什么问题

让智能体写代码时不再自由发挥：

| 常见失控 | 本体系的约束 |
| :--- | :--- |
| 智能体凭记忆编接口、字段、依赖版本 | `IRON-11` 禁止 AI 自由发挥，一切以契约与对应技术栈知识库为准 |
| 需求没边界，越做越发散 | `role-pm` 强制输出业务状态机跃迁表 + 5 类异常边界 + 可判定验收断言 |
| 0-1 项目跳过架构直接写码 | `IRON-14` 强制架构契约 + 全面数据表设计（九要素），未产出禁止进入编码 |
| 扩展功能破坏存量契约 | `IRON-15` 强制影响面清单 + 兼容策略 + 性能评估 + 回滚方案 |
| 注释要么没有、要么 HTML 标签与废话 | `IRON-3` / `IRON-12`：禁 `<p>` 等标签与字面动作注释，公共 API 必写纯文本注释 |
| 智能体擅自提交推送 | `IRON-13` 默认禁止 commit / push / 发布，需当次明确授权且 CR + QA 全绿 |
| QA 打回后直接跳回 QA | `IRON-1` 打回必须重回 `IN_CR` 重走代码审查，校验器自动拦截直通 |
| PRD / 验收报告 / SQL 写进业务项目被误提交 | `IRON-17` 产物与全部 `*.sql` 外置到 `~/.ai-omni-brain/artifacts/<项目名-hash8>/`，项目根只留一个被 gitignore 的 `POINTER.md` |
| 写完不验证就丢给下一棒 | `IRON-18` 必须先落 `SELF_VERIFY.md`（前后端八门禁，命令 + 输出 + 结论），`VERIFY_PASS` 才可上送 |
| 架构没过就直接送测试 | `IRON-19` 架构角色必须独立复跑门禁并落 `ARCH_ACCEPT.md`，`ACCEPT` 才可进 CR 与测试 |
| 测试与产品各说各话，靠嗓门定对错 | `IRON-20` 缺陷四分类 + 二次独立复跑；冲突走三方证据裁决并落 `REFEREE.md`，同步 pm/arch/dev |
| 测试只测了一半就放行 | `IRON-16` 五维覆盖必须 100%，报告显式写 `覆盖率: 100%` 并附 AC→TC 映射 |
| 规则写在文档里没人执行 | 校验器双原生实现，14 个分支逐条实测，不合规直接退出码 1 |

---

## 目录结构

```
ai-omni-brain/
├── CORE_ROUTER.md                 四端统一路由入口（Codex / Cursor / WorkBuddy / Qwen）
├── install.sh                     POSIX 安装器（macOS / Linux / Git Bash / WSL）
├── install.ps1                    Windows 安装器（PowerShell 5.1+）
├── README.md                      本文件
├── INSTALL.md                     详细安装与使用说明
└── skills/
    ├── ai-omni-brain-sre/         ★ 元技能：编排入口 + 知识库 + 校验器
    │   ├── SKILL.md
    │   ├── references/
    │   │   ├── spec-v3.md          规约原文
    │   │   ├── three-stage-workflow.md  三阶段 × 角色 × 门禁全表
    │   │   ├── schemas-and-fsm.md  微档案/互斥锁/上下文总线 Schema + FSM 真值表
    │   │   ├── execution-traceability.md  分支-结构-判定矩阵
    │   │   ├── generation-contract.md     20 路径生成契约
    │   │   ├── knowledge-convergence.md   总纲：IRON-1~16 + R1~12
    │   │   ├── IRON-CARD.md        铁律速查卡
    │   │   └── knowledge-base/     分角色独立知识库（19 分片）
    │   └── scripts/
    │       ├── validate_pipeline.ps1   Windows 原生校验器
    │       └── validate_pipeline.sh    macOS/Linux 原生校验器
    ├── 00-profiler/               项目微档案与 Mode 判定
    ├── 00-tech-lead/              任务拆分与零容忍 CR
    ├── role-pm/                   需求与 PRD
    ├── role-ui/                   UI/UX 规格
    ├── role-arch-0to1/            从零架构与数据表设计
    ├── role-guard-inc/            增量守护与兼容演进
    ├── role-qa/                   测试与验收
    ├── lang-java-core/            Java 编码（阿里嵩山版）
    ├── lang-java-comment/         Java 注释规范
    ├── lang-ts-core/              TypeScript 编码
    ├── lang-ts-comment/           TypeScript 注释规范
    ├── lang-go-core/              Go 编码（uber-go）
    ├── lang-python-core/          Python 编码（google style）
    ├── db-mysql-redis/            MySQL / Redis
    ├── mw-es-mq/                  Elasticsearch / 消息队列
    ├── ops-ssh-log/               远程排障
    └── ops-deploy-audit/          部署审计
```

---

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

安装器会做四件事：建立 `~/.ai-omni-brain` 事实源、把 18 个技能装到 WorkBuddy 技能目录、把 `CORE_ROUTER.md` 映射为 Codex / Cursor / Qwen 的入口文件、追加 `.ai-workflow/` 到全局 gitignore。

详细步骤与手动安装见 [INSTALL.md](INSTALL.md)。

---

## 怎么用

**触发全流程**

```
用 ai-omni-brain 推进「用户下单后自动生成对账单」这个需求
```

智能体会按 FSM 逐棒推进：`UNPROFILED → NEW → TODO → IN_CR → IN_QA → DONE`，每个状态结束输出断点交接并停下等你确认。

**单独调用某个角色**

```
/role-pm        做需求
/role-ui        出 UI 规格
/role-qa        做测试验收
```

**查落地合规**

```
跑一下 ai-omni-brain 的合规校验，项目路径 D:\my-project
```

或直接执行：

```bash
# Windows
powershell -NoProfile -ExecutionPolicy Bypass -File skills/ai-omni-brain-sre/scripts/validate_pipeline.ps1 D:\my-project

# macOS / Linux
sh skills/ai-omni-brain-sre/scripts/validate_pipeline.sh /path/to/my-project
```

输出包含：产物目录、当前状态 / 任务 / 执行者、14 个分支的落地判定（PASS / FAIL / MISSING / SKIP）、铁律横切检查（IRON-17 污染 / IRON-11 自由发挥 / IRON-13 提交拦截）、合规结论、下一步应加载技能。退出码 `1` 表示当前分支不合规，禁止跃迁。

---

## 三阶段与八状态

| 阶段 | 状态 | 主责角色 | 产出 |
| :--- | :--- | :--- | :--- |
| 一 · 定义 | `UNPROFILED` | `00-profiler` | 项目微档案（Mode 判定） |
| 一 · 定义 | `NEW` | `role-pm` → `role-ui` → 架构 → `00-tech-lead` | PRD / UI 规格 / 架构契约 / 任务板 |
| 二 · 构建 | `TODO` | `lang-*` / `db-*` / `mw-*` | 代码与注释 |
| 二 · 构建 | `TODO`（自验） | 开发技能自查 | `SELF_VERIFY.md`（前后端八门禁，`VERIFY_PASS`） |
| 二 · 构建 | `TODO`（预验收） | `role-arch-0to1` / `role-guard-inc` / `00-tech-lead` | `ARCH_ACCEPT.md`（独立复跑，`ACCEPT`） |
| 三 · 保障 | `IN_CR` | `00-tech-lead`（零容忍 CR） | 审查结论 |
| 三 · 保障 | `CR_REJECTED` | 对应开发技能 | 缺陷修复后回 `IN_CR` |
| 三 · 保障 | `IN_QA` | `role-qa` | `QA_REPORT.md`（五维覆盖 100%） |
| 三 · 保障 | `IN_QA`（冲突） | 产品 + 架构 + 测试 | `REFEREE.md`（证据裁决，三方同步） |
| 三 · 保障 | `QA_REJECTED` | 对应开发技能 | 修复后**强制回 `IN_CR`** |
| 完成 | `DONE` | 无 | 验收报告 |

---

## 知识库怎么查

**只读一页索引，命中后只读那一个分片**，不整篇加载、不遍历目录。

```
references/knowledge-base/INDEX.md     ← 唯一常驻入口（意图 → 分片直达表）
references/knowledge-base/ROUTER.md    ← 按角色精确定位的备用路由表
references/IRON-CARD.md                ← 铁律速查卡（IRON-1~16 + R1~12 一句话）
```

19 个分片按六类成熟角色组织：

| 类别 | 分片 |
| :--- | :--- |
| 产品工程师 | `roles/role-pm.md` |
| UI/UX | `roles/role-ui.md` |
| 架构师（含任务分配） | `roles/role-arch-0to1.md`、`roles/role-guard-inc.md`、`roles/00-tech-lead.md` |
| 后端各语言 | `stacks/java-alibaba-p3c.md`（阿里嵩山版）、`stacks/go-uber.md`、`stacks/python-google.md`、`stacks/db-mysql-redis.md`、`stacks/mw-es-mq.md` |
| 前端 | `stacks/web-by-framework.md`（React / Vue / Svelte / Next / Nuxt 按栈制定） |
| 测试工程师 | `roles/role-qa.md`、`testing/test-cases.md`（7 种设计方法 + 9 类场景模板） |

另有 `common/git-workflow.md`（禁逆向合并 / 冲突解决 7 步 / 查日志命令）与 `common/tooling-policy.md`（加工具先问开发者）。

---

## 铁律一览

| 编号 | 铁律 |
| :--- | :--- |
| `IRON-1` | QA 打回必须重回 `IN_CR`，严禁直通 QA |
| `IRON-2` | 互斥锁未释放或状态跳跃，禁止加载下游技能 |
| `IRON-3` | 注释禁 HTML 标签、禁字面动作废话 |
| `IRON-4` | 集合返回禁 null、禁循环内查库（N+1） |
| `IRON-5` | 全局幂等 Token、防越权、防缓存穿透 |
| `IRON-6` | 禁 `SELECT *`、禁索引列用函数 |
| `IRON-7` | MQ 全局唯一 ID 幂等消费、失败进死信 |
| `IRON-8` | SSH 只读白名单；带密钥禁发布 |
| `IRON-9` | UI 四态齐备（Loading / Empty / Error / Success）+ 防连点 |
| `IRON-10` | 无物理文件不得判 PASS |
| `IRON-11` | 禁止 AI 自由发挥写代码 |
| `IRON-12` | 公共 API 必写纯文本注释 |
| `IRON-13` | 默认禁止提交代码，需当次明确授权 |
| `IRON-14` | 0-TO-1 必做架构设计 + 全面数据表设计 |
| `IRON-15` | 增量优先复用现有实现 + 兼容性 + 性能 |
| `IRON-16` | 测试五维覆盖 100%（AC/接口/迁移/边界/四态） |
| `IRON-17` | 产物与 SQL 外置，项目根零污染 |
| `IRON-18` | 写完必自验（前后端八门禁 + 命令输出结论） |
| `IRON-19` | 架构预验收 ACCEPT 才可进 CR 与测试 |
| `IRON-20` | 测试四分类 + 二次复跑 + 冲突证据裁决 |

完整违反后果、边界细则与 17 角色 × 28 条索引矩阵见 `references/knowledge-convergence.md`。

---

## 产物与业务项目彻底隔离

流程产物、SQL、验收报告**不写进你的代码仓库**，避免被 `git add .` 顺带提交：

```
~/.ai-omni-brain/artifacts/<项目名>-<hash8>/      ← 全部流程产物都在这里
├── PRD.md  UI_SPEC.md  ARCH_CONTRACT.md  SCHEMA.md  TASK_BOARD.md
├── SELF_VERIFY.md  ARCH_ACCEPT.md  QA_REPORT.md  REFEREE.md
├── db/*.sql                  建表 / 迁移 / 修数，一律不落地业务项目
└── .ai-workflow/             状态机、轨迹、互斥锁

你的项目/.ai-workflow/POINTER.md      ← 唯一残留，五行指路文件，已 gitignore
```

- `POINTER.md` 只有 5 行 `Key: Value`（Artifact_Dir / Slug / Project_Root / Hash8 / Schema），任何智能体据此定位产物目录。
- `.gitignore` 必须含 `.ai-workflow/`；校验器会检查，缺失或项目根出现流程文档、`*.sql` 直接判 FAIL。
- 唯一例外：项目本就用 Flyway / Liquibase 且你明确要求迁移入库时，须在 `ARCH_CONTRACT.md` 登记豁免条目。

校验器实测输出（正向夹具，sh 与 ps1 判定一致）：

```
[PASS] TODO          BUILD   dev:self-verify                SELF_VERIFY.md
[PASS] TODO          BUILD   arch:pre-accept                ARCH_ACCEPT.md
[PASS] IN_QA         ASSURE  role-qa                        QA_REPORT.md
[PASS] IRON-17  项目根零产物残留，产物位于外置目录
```

反向用例同样被拦截：QA 漏覆盖某个 `AC-xx` → `B5-QA FAIL`；有冲突标记却无 `REFEREE.md` → `B5-REF FAIL`；项目根出现 `PRD.md` → `IRON-17 FAIL`；已改代码无自验 → `B2-VERIFY FAIL`。四种情况均返回退出码 1。

---

## 零依赖声明

| 组件 | 依赖 |
| :--- | :--- |
| 18 个技能、全部知识库、索引、铁律 | **无**，纯 Markdown |
| `install.ps1` | Windows PowerShell 5.1+（系统自带） |
| `install.sh` | POSIX sh + 常用 coreutils（系统自带） |
| `validate_pipeline.ps1` | Windows PowerShell 5.1+（系统自带） |
| `validate_pipeline.sh` | POSIX sh + awk + grep（系统自带） |

本仓库**不含任何 `.py` 文件**。Python 仅作为「被支持的目标编码语言」出现在 `stacks/python-google.md` 与 `lang-python-core` 中，与运行时无关。

---

## 开源准备

- 许可证按需补充 `LICENSE`
- 欢迎提交 Issue 与 Pull Request
- 提交前请遵循 `common/git-workflow.md`：禁止逆向合并，冲突按 7 步处理
