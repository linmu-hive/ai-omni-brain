# 角色知识库路由表（智能体查询入口）

> **首选入口是 `INDEX.md`（< 5KB 极速索引）**：智能体任何查询先读 `INDEX.md`，命中后只读其指向的唯一分片。本 ROUTER 作为「按角色精确定位」的备用表与协议说明，两者冲突时以 `INDEX.md` 的直达映射为准。禁止一次性加载多个分片或总纲全文，禁止凭记忆替代查询。

本目录按角色拆分独立知识库。智能体被加载为某角色时，**必须**先查定位到对应知识库文件，物理读取后才可执行。禁止跨角色套用他人规范，禁止凭记忆替代查询。

## 路由规则

| 角色 skill | 必查知识库文件 | 补充查询 |
| :--- | :--- | :--- |
| `00-profiler` | `roles/00-profiler.md` | `common/artifacts-location.md`（建产物目录与 POINTER） |
| `00-tech-lead` | `roles/00-tech-lead.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md`、`common/test-trust-and-referee.md` |
| `role-pm` | `roles/role-pm.md` | `common/test-trust-and-referee.md`（冲突裁决时段） |
| `role-ui` | `roles/role-ui.md` | — |
| `role-arch-0to1` | `roles/role-arch-0to1.md` | `common/self-verify-and-accept.md`（预验收）、`common/artifacts-location.md` |
| `role-guard-inc` | `roles/role-guard-inc.md` | `common/self-verify-and-accept.md`、`common/git-workflow.md` |
| `role-qa` | `roles/role-qa.md` | `common/test-trust-and-referee.md`（冲突与覆盖） |
| `lang-java-core` | `stacks/java-alibaba-p3c.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md` |
| `lang-java-comment` | `stacks/java-alibaba-p3c.md` | — |
| `lang-ts-core` | `stacks/web-by-framework.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md` |
| `lang-ts-comment` | `stacks/web-by-framework.md` | — |
| `lang-go-core` | `stacks/go-uber.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md` |
| `lang-python-core` | `stacks/python-google.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md` |
| `db-mysql-redis` | `stacks/db-mysql-redis.md` | `common/artifacts-location.md`（SQL 落 `db/`）、`common/self-verify-and-accept.md` |
| `mw-es-mq` | `stacks/mw-es-mq.md` | `common/self-verify-and-accept.md` |
| `ops-ssh-log` | `stacks/ops-safety.md` | — |
| `ops-deploy-audit` | `stacks/ops-safety.md` | `common/git-workflow.md`（发布前日志核查） |

## 通用知识库（所有涉及代码/版本操作的角色共享）

- `common/git-workflow.md` — Git 版本操作规范：**默认禁止提交代码（IRON-13）**、禁止逆向合并、冲突正常解决流程、查询 Git 日志。凡涉及分支合并、冲突处理、提交、回退、发布前核查的角色必查。
- `common/artifacts-location.md` — **产物外置（IRON-17）**：产物目录布局、slug 生成、`*.sql` 落 `db/`、项目根只留 `.ai-workflow/POINTER.md` 且 `.gitignore` 含 `.ai-workflow/`。任何写产物的角色必查。
- `common/self-verify-and-accept.md` — **自验（IRON-18）+ 架构预验收（IRON-19）**：`SELF_VERIFY.md` 六节与八门禁、`ARCH_ACCEPT.md` 五节与独立复跑。开发角色与架构角色必查。
- `common/test-trust-and-referee.md` — **测试可信与冲突裁决（IRON-16/20）**：缺陷四分类、二次独立复跑、三方证据裁决与 `REFEREE.md`、五维 100% 覆盖。role-qa / role-pm / 架构必查。
- `../knowledge-convergence.md` — 总纲：全部 IRON 铁律与 R 规则。以下新增强制项所有角色均须遵守：
  - **IRON-11 禁 AI 自由发挥写代码**：一切代码依据契约与规范，禁凭记忆发明接口/字段/算法/版本。
  - **IRON-12 注释必写**：公共类/方法/函数/复杂分支必写纯文本注释。
  - **IRON-13 默认禁提交**：未经用户当次明确授权，禁 git add/commit/push/发布。
  - **IRON-14 0-TO-1**：必须产出整套架构设计 + 全面数据表设计。
  - **IRON-15 INCREMENTAL**：优先复用现有项目，变更必附兼容性判定 + 性能评估。
  - **IRON-16 测试全覆盖**：五维覆盖 100%，报告写 `覆盖率: 100%`。
  - **IRON-17 产物外置**：产物与 SQL 一律写产物目录，项目根零污染。
  - **IRON-18 自验先行**：写完必自验，前后端八门禁，`VERIFY_PASS` 才可上送。
  - **IRON-19 架构预验收**：`ARCH_ACCEPT` 为 `ACCEPT` 才可进 CR 与测试。
  - **IRON-20 测试可信与裁决**：四分类 + 二次复跑 + 三方证据裁决 + `Notify` 同步。

> 每个专属库均含「铁律（零容忍）」+「规则（逐条达标）」两层，缺层即视为知识库不合格。

## 查询协议

1. 角色被加载 → 读本表确定知识库路径。
2. 物理读取对应 `.md` 全文，不可只读标题。
3. 若知识库内标注「补充查询」，一并读取补充文件。
4. 执行时以知识库中的铁律与规则为准；与角色 SKILL.md 冲突时，按 `../knowledge-convergence.md` 的优先级（铁律 > 排他职责 > 规则）消解。
5. 查询不到对应条目时，禁止臆造规范，须在 `Blocking_Issues` 登记「知识库缺失：<路径>」。

## 目录结构

```
knowledge-base/
├── INDEX.md                     ★ 极速索引：唯一入口（< 5KB），意图→分片直达
├── ROUTER.md                    本文件：按角色精确定位备用表 + 查询协议
├── common/                      通用规范
│   ├── git-workflow.md          Git：默认禁提交/禁逆向合并/冲突解决/查日志
│   ├── tooling-policy.md        加工具先问开发者（扩展功能）
│   ├── artifacts-location.md    产物外置目录 + SQL 落 db/ + POINTER 协议
│   ├── self-verify-and-accept.md 自验六节八门禁 + 架构预验收五节
│   └── test-trust-and-referee.md 缺陷四分类 + 二次复跑 + 冲突裁决 + 100% 覆盖
├── roles/                       产品·UI·架构·测试角色知识库
│   ├── 00-profiler.md           测绘（产品前置）
│   ├── role-pm.md               产品工程师（PRD/边界/验收）
│   ├── role-ui.md               UI/UX（配色/四态/交互）
│   ├── role-arch-0to1.md        架构师·从零（架构设计+数据表设计）
│   ├── role-guard-inc.md        架构师·增量（复用/兼容/性能）
│   ├── 00-tech-lead.md          架构师·任务分配（TASK-N/CR 审查）
│   └── role-qa.md               测试流程（验收/报告/打回）
├── stacks/                      后端·前端语言规范（按语言/框架拆分）
│   ├── java-alibaba-p3c.md      Java 资深后端（阿里嵩山版）
│   ├── go-uber.md               Go 后端（uber-go）
│   ├── python-google.md         Python 后端（google）
│   ├── db-mysql-redis.md        数据存储（MySQL/Redis）
│   ├── mw-es-mq.md              中间件（MQ/ES）
│   ├── web-by-framework.md      前端工程师（React/Vue/Next/Nuxt/Svelte/TS）
│   └── ops-safety.md            运维安全
└── testing/                     测试工程师
    └── test-cases.md            ★ 高效测试用例库（七方法+九场景模板+P0/P1/P2）
```
