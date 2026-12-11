# 全量扫描与专用包抽离映射（SUITE-SPLIT）

> 目的：回答「全量里有哪些知识、分别给谁用、怎么保证副本不漂移、怎么防上下文溢出」。**总库全量保留并继续同步**；**只有两份**从总库导出的专用副本（给产品、给测试），一整套流程装总库、单角色装专用包；UI 测试并入测试包，不另立第三套。

## 一、扫描口径与结果

扫描范围：仓库 `skills/`、`packages/`、`scripts/`、`docs/`、根级 `*.md` 与安装器；逐文件核对编码（UTF-8 无 BOM + LF + 末尾换行，`.ps1` 必带 BOM 且换行不混用）、分片体积（< 8KB）、入口体积（< 32KB）、索引卡体积（< 10KB）。

| 项 | 本轮扫描前 | 本轮扫描后 |
| :--- | :--- | :--- |
| 知识分片 | 67 | **69**（新增 `common/project-memory.md`、`testing/qa-requirement-trace.md`） |
| 铁律 / 规则 | 35 / 28 | **36 / 29**（IRON-36 项目记忆禁锢、R29 记忆加载预算） |
| 角色矩阵 | 24 角色 × 63 条 | 24 角色 × **65** 条 |
| 技能目录 | 23（1 元技能 + 22 角色/领域） | 不变（未新增第三套技能） |
| 专用分发包 | 2 | **不变，仅两份**；UI 测试专章并进测试包，UI 设计规格并进产品包 |
| 同步清单条目 | 35 | **52**（product 24 + qa 28） |
| 项目记忆域镜像 | 0 | **2 包 × 3 域** + 各自 `PROJECT_MEMORY.md` / `DOMAINS.txt` / `check_memory.sh` / `pm_query.sh` |
| 项目记忆脚本 | 0 | `pm_sync.sh` / `.ps1`、`pm_query.sh`、`selftest_memory.sh`（18 例） |

```mermaid
flowchart LR
  KB[总库 knowledge-base<br/>69 分片 / 唯一事实源] --> M[manifest.tsv 52 条]
  M --> P[packages/product<br/>产品 + UI 设计规格]
  M --> Q[packages/qa<br/>测试 + UI 测试专章]
  KB --> IDX[index/ 两级有序索引]
  KB --> PM[common/project-memory.md<br/>IRON-36 / R29]
  PM --> MS[pm_sync / pm_query<br/>四步闭环 + 按需加载]
  MS --> MP[产品包记忆域<br/>core/product/ui-design]
  MS --> MQ[测试包记忆域<br/>core/qa/ui-test]
  Q --> UT[references/ui-test/<br/>Figma 基线 · 视觉回归 · 验收矩阵]
  P -.基线交付规格.-> UT
```

## 二、归属决策表（先判再抽）

| 知识域 | 分片 | 归属 |
| :--- | :--- | :--- |
| 需求发现 / PRD / AC / 域模型 / 页面任务清单 | `product/*.md` 5 片 | **产品包** + 总库 |
| UI 视觉体系 / 四态 a11y / 线框密度逆向 / Figma 设计交付 | `product/ui-*.md`、`figma-design-handoff.md` 4 片 | **产品包** + 总库 |
| 页面规格 / 前端契约 / 性能预算 / 文档图 / 裁决 / 角色片 | `common/ui-spec-first.md` 等 7 片 | **产品包**（同源副本）+ 总库 |
| 用例设计 / 质量门禁 / 缺陷裁决 / 接口数据 / 性能安全 | `testing/*.md` 5 片（新）+ `test-cases.md` | **测试包** + 总库 |
| **UI 测试专章** | `testing/uitest-*.md` 3 片 + `product/ui-states-a11y.md`、`ui-visual-system.md`、`figma-design-handoff.md` | **测试包 `references/ui-test/`** + 总库 |
| 测试可信 / 自验预验收 / 数据脱敏 / 接口契约 / 角色片 | `common/`、`stacks/` 8 片 | **测试包**（同源副本）+ 总库 |
| 需求→用例→结果追踪 | `testing/qa-requirement-trace.md` | **测试包**（针对需求写用例、输出测试结果）+ 总库 |
| 项目记忆协议 | `common/project-memory.md` | **两包各一份同源副本** + 总库（唯一事实源） |
| 架构 / 排障 / 存量认知 / 开源门面增长 / 语言栈其余分片 | 其余 ~32 片 | **仅总库**（不给专用包，避免包变臃肿） |

判定原则四条：① 专用包只收「该岗位每天要用」的分片；② 同一份知识可以有多个副本，但**只能有一个事实源**；③ UI 测试不单独成包，放在测试包内用 `references/ui-test/` 子目录标识专用性；UI 设计规格同理放进产品包 `references/ui-design/`；④ **测试与产品的项目记忆各自单独处理**，记忆域互不串、互不读写。

## 三、新增分片清单（16 片）

`product/`：`discovery-wish.md`（许愿六问 / P0 ≤ 5）、`prd-spec.md`（PRD 九节 / 跃迁表五列 / 边界模板）、`acceptance-ac.md`（AC 断言五种写法 / 出票）、`domain-admin.md`（后台域模型 / 权限三问）、`handoff-pages.md`（页面任务清单 / 三向追溯）、`ui-visual-system.md`（灰阶 6 档 / 单主色 / token 数值）、`ui-states-a11y.md`（四态 / 防连点 / a11y 七项）、`ui-reverse-wireframe.md`（线框 / 密度 / 逆向六步）、`figma-design-handoff.md`（帧命名 / 版本三件套 / 导出 / token 映射）。

`testing/`：`qa-quality-gate.md`（双门禁 / 五维 100% / 报告七节）、`qa-defect-referee.md`（四分类 / 二次复跑 / 裁决）、`test-api-data.md`（8 类状态码 / 幂等并发 / 多租户 8 格）、`test-perf-security.md`（十一项预算证据 / 安全矩阵）、`uitest-figma-baseline.md`（Figma 基线三件套 / 三种验收模式 / 接入与降级）、`uitest-visual-regression.md`（十项阈值 / 截图规格 / 遮罩）、`uitest-acceptance-matrix.md`（14 项维度矩阵 / a11y / 跨浏览器 / 报告六节）。

## 三之二、本轮新增分片与模板（2 片 + 9 个模板文件）

- `common/project-memory.md`（IRON-36 / R29）：五类文件、封闭 6 域、四步同步闭环、十项加载预算、分域镜像表、B9-MEMORY 验收。
- `testing/qa-requirement-trace.md`（QA-14~QA-18）：四项输入、`AC-NN → TC-` 追踪矩阵、六统计数字、孤儿判定、报告与矩阵一致、落盘写 `domain=qa` 记忆锚点。
- `templates/memory/`（**不计入知识分片**，同步给两包做域镜像）：`PROJECT_MEMORY.tpl.md`、`DOMAINS_product.txt`、`DOMAINS_qa.txt`、`check_memory.sh`、`domains/` 下 6 个域模板。

## 四、同步机制（每次从总库同步一份）

```
sh scripts/sync_packages.sh                 # 逐字节复制 manifest 列出的 52 条
sh scripts/sync_packages.sh --check         # 缺失 / 不一致 / 清单外副本 → SYNC_DRIFT
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sync_packages.ps1 -Check
```

- 事实源：`skills/ai-omni-brain-sre/references/knowledge-base/`；清单：`packages/manifest.tsv`（TAB 三列）；摘要：`packages/SYNC.md`（时间 / 引擎 / 条目数 / SHA256）。清单来源前缀：相对路径走知识库，`templates/` 与 `scripts/` 走仓库根同名目录（记忆模板与包内校验脚本不进知识分片索引）。
- 改知识顺序：改总库分片 → 登记 `manifest.tsv` 与 `SOURCES.md` → 重跑同步 → `--check` 零漂移 → 重建 `index/`。
- 安装器 `install.sh` / `install.ps1` 末尾自动触发同步并建好 `~/.ai-omni-brain/memory/projects/`；`selftest_qa.sh` 内含「注入漂移 → 检出 → 重跑同步自愈」夹具。
- 包内 `references/` 与 `memory/` 禁手改；包内 `SKILL.md` / `SOURCES.md` 是专用入口，不参与同步；`scripts/` 下 `check_memory.sh` 与 `pm_query.sh` 由清单同步，其余包自有脚本不参与。

## 五、编号与铁律接线

- 全局新增（累计）：**IRON-35 设计基线唯一** / **R28 视觉回归阈值**、**IRON-36 项目记忆禁锢** / **R29 记忆加载预算**；已写入 `IRON-CARD.md`、`knowledge-convergence.md`（含矩阵 4 行）、主 `SKILL.md` §12、`INDEX.md`、`ROUTER.md`、双语 README/INSTALL、宣传文档与 `SOURCES.md`。
- 包内专用编号：产品 `PM-01…12` / `UI-01…12`，测试 `QA-01…18` / `UT-01…12`；均显式引用全局 IRON 与 R，不另立铁律体系。
- 冲突优先级：总库铁律 > 角色排他职责 > 包内专用编号 > 总库规则。
- 校验器接线：`B9-MEMORY` 双引擎分支检查两包域镜像、协议与脚本齐全，并对已初始化的运行态记忆只读核对五类文件与 Seq 三处一致。

## 六之二、项目记忆：禁锢模型、防上下文溢出（本轮核心）

用户口径：**必须维护一套针对项目的记忆来禁锢模型**——模型每次改东西要同步记忆，下次直接快速查找加载记忆，防止上下文溢出；**测试与产品都需要单独处理**。

| 层 | 落地 |
| :--- | :--- |
| 协议 | `common/project-memory.md`（六段结构、十项预算、封闭 6 域、分域镜像表） |
| 运行态 | `~/.ai-omni-brain/memory/projects/<hash8>/`：`PROJECT_MEMORY.md` / `CHANGELOG.md` / `INDEX.tsv` / `META.tsv` / `domains/*.md` |
| 四步闭环 | 追加 CHANGELOG 六字段 → 追加域片锚点 → 重建 INDEX → 更新 META（Seq 复用 `SYNC_BUS.Seq`）；缺一 `MEMORY_DRIFT`，本轮写入作废 |
| 按需加载 | 新会话读入口 ≤ 8KB → `pm_query.sh` bigram 命中 ≤ 3 域片 → 只读 `路径:起行-止行`；总量 ≤ 24KB，禁整库/全项目源码注入 |
| 分域隔离 | 产品包 `core,product,ui-design`；测试包 `core,qa,ui-test`；`memory/DOMAINS.txt` 与 `memory/domains/` 集合一致，越界即 `DOMAIN_VIOLATION` |
| 双引擎 | `pm_sync.sh` / `pm_sync.ps1`（-Init/-Check/四步同步），生成的 `INDEX.tsv` 字节一致；`check_memory.sh` 做包域隔离与预算 |
| 夹具 | `scripts/selftest_memory.sh` 18 例（初始化、同步、查询命中、EMPTY、预算拦截、非法域、fact 空格、指纹漂移、Seq 篡改、体积、缺文件、两包域隔离、越界域、UTF-8 输出） |

与 `cross-agent-memory.md` 的分工：那份管**流程态**（Seq / 锁 / 会话交接），本套管**知识态**（项目是什么、改过什么、下次读哪几行）；Seq 复用 IRON-24 唯一序号源，不立第二套。

## 六、验收清单

1. 总库 69 分片全部在 `INDEX.md` 有直达行，`index/` 已重建，`kb_query.sh` 命中新分片返回 `路径:起行-止行`。
2. 两份包 `references/` 与 `memory/` 与总库逐字节一致，`--check` 报 `SYNC_OK（52 条，无漂移）`。
3. 产品包 PRD 校验器 8/8；测试包 QA 报告与 UI 基线校验器 13/13；项目记忆夹具 18/18；主库六套夹具全通过。
4. `IRON-CARD.md` < 10KB、`INDEX.md` < 8KB、入口 < 32KB、每分片 < 8KB。
5. 全仓编码扫描零问题；双语 README 结构等价且 `rev` 相等；双引擎 `B9-MEMORY` 均 PASS。
