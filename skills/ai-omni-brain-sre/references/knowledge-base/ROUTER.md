# 角色知识库路由表（智能体查询入口）

> **首选入口是 `INDEX.md`（< 8KB 极速索引）**：智能体任何查询先读 `INDEX.md`，命中后只读其指向的唯一分片；关键词模糊时跑 `scripts/kb_query.sh` 由索引定位行区间。本 ROUTER 作为「按角色精确定位」的备用表与协议说明，两者冲突时以 `INDEX.md` 的直达映射为准。禁止一次性加载多个分片或总纲全文，禁止凭记忆替代查询。

本目录按角色拆分独立知识库。智能体被加载为某角色时，**必须**先查定位到对应知识库文件，物理读取后才可执行。禁止跨角色套用他人规范，禁止凭记忆替代查询。

## 路由规则

| 角色 skill | 必查知识库文件 | 补充查询 |
| :--- | :--- | :--- |
| `00-profiler` | `roles/00-profiler.md` | `common/artifacts-location.md`（建产物目录与 POINTER）、`common/cross-agent-memory.md`（登记 shard 与 Seq） |
| `role-recon` | `roles/role-recon.md` | `common/project-recon.md`（五轮测绘）、`common/pitfall-and-debt.md`（坑登记）、`common/impact-analysis.md`（五层影响）、`common/regression-anchor.md`（基线三件套）、`common/doc-architecture.md`（图型）、`common/artifacts-location.md`（落盘） |
| `00-tech-lead` | `roles/00-tech-lead.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md`、`common/test-trust-and-referee.md`、`common/doc-architecture.md`（审文档图）、`common/comment-architecture.md`（审注释） |
| `role-pm` | `roles/role-pm.md` | `common/test-trust-and-referee.md`（冲突裁决）、`common/doc-architecture.md`（PRD 状态机图） |
| `role-ui` | `roles/role-ui.md` | `common/doc-architecture.md`（信息架构图） |
| `role-admin-multi-tenant` | `roles/role-admin-multi-tenant.md` | `roles/role-admin-system-0to1.md`（通用骨架）、`common/ui-spec-first.md`（先画后写）、`common/data-security-masking.md`（越权与脱敏）、`common/performance-budget.md`、`common/frontend-contract.md`、`stacks/api-contract-http.md` |
| `role-arch-0to1` | `roles/role-arch-0to1.md` | `roles/role-admin-system-0to1.md`（后台骨架）、`stacks/api-contract-http.md`（接口契约）、`common/data-security-masking.md`（安全基因）、`common/self-verify-and-accept.md`、`common/artifacts-location.md`、`common/doc-architecture.md`、`common/comment-architecture.md` |
| `role-guard-inc` | `roles/role-guard-inc.md` | `common/self-verify-and-accept.md`、`common/git-workflow.md`、`common/doc-architecture.md` |
| `role-debug` | `roles/role-debug.md` | 按阶段取：`common/incident-triage.md`（定级止损）、`common/evidence-collection.md`（取证）、`common/root-cause-methods.md`（定位）、`common/incident-playbooks.md`（剧本）、`common/postmortem.md`（复盘）；横切 `common/doc-architecture.md`（根因链图）、`common/test-trust-and-referee.md`（缺陷四分类）、`common/cross-agent-memory.md`（跨端取证）、`stacks/ops-safety.md`（日志/SSH 只读） |
| `role-qa` | `roles/role-qa.md` | `common/test-trust-and-referee.md`（冲突与覆盖）、`common/doc-architecture.md`（报告图） |
| `ops-mcp-governance` | `common/mcp-governance.md` | `common/tooling-policy.md`、`stacks/ops-safety.md`（密钥扫描）、`common/cross-agent-memory.md` |
| `ops-github-showcase` | `roles/role-github-showcase.md` | `common/github-showcase.md`（十一节骨架/徽章/About/Topics）、`common/bilingual-docs.md`（双语配对与同步锚）、`common/doc-architecture.md`（图型）、`common/artifacts-location.md`（落盘） |
| `ops-github-growth` | `roles/role-github-growth.md` | `common/growth-posting.md`（禁词/标题公式/四段漏斗/平台表）、`common/github-showcase.md`（About/Topics 四层漏斗）、`common/bilingual-docs.md`（双语）、`common/doc-architecture.md`（图位） |
| `lang-java-core` | `stacks/java-alibaba-p3c.md` | `stacks/java-backend-layering.md`（分层/DTO/枚举/逻辑删除）、`stacks/api-contract-http.md`（接口契约）、`common/data-security-masking.md`（脱敏）、`common/git-workflow.md`、`common/self-verify-and-accept.md`、`common/comment-architecture.md` |
| `lang-java-comment` | `stacks/java-alibaba-p3c.md` | `common/comment-architecture.md` |
| `lang-ts-core` | `stacks/web-by-framework.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md`、`common/comment-architecture.md` |
| `lang-ts-comment` | `stacks/web-by-framework.md` | `common/comment-architecture.md` |
| `lang-go-core` | `stacks/go-uber.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md`、`common/comment-architecture.md` |
| `lang-python-core` | `stacks/python-google.md` | `common/git-workflow.md`、`common/self-verify-and-accept.md`、`common/comment-architecture.md` |
| `db-mysql-redis` | `stacks/db-mysql-redis.md` | `common/artifacts-location.md`、`common/self-verify-and-accept.md`、`common/comment-architecture.md` |
| `mw-es-mq` | `stacks/mw-es-mq.md` | `common/self-verify-and-accept.md`、`common/comment-architecture.md` |
| `ops-ssh-log` | `stacks/ops-safety.md` | `common/cross-agent-memory.md`（取证交接） |
| `ops-deploy-audit` | `stacks/ops-safety.md` | `common/git-workflow.md`（发布前日志核查）、`common/mcp-governance.md`（工具链审计） |

## 通用知识库（所有涉及代码/版本操作的角色共享）

- `common/git-workflow.md` — Git 版本操作规范：**默认禁止提交代码（IRON-13）**、禁止逆向合并、冲突正常解决流程、查询 Git 日志。凡涉及分支合并、冲突处理、提交、回退、发布前核查的角色必查。
- `common/artifacts-location.md` — **产物外置（IRON-17）**：产物目录布局、slug 生成、`*.sql` 落 `db/`、项目根只留 `.ai-workflow/POINTER.md` 且 `.gitignore` 含 `.ai-workflow/`。任何写产物的角色必查。
- `common/self-verify-and-accept.md` — **自验（IRON-18）+ 架构预验收（IRON-19）**：`SELF_VERIFY.md` 六节与八门禁、`ARCH_ACCEPT.md` 五节与独立复跑。开发角色与架构角色必查。
- `common/test-trust-and-referee.md` — **测试可信与冲突裁决（IRON-16/20）**：缺陷四分类、二次独立复跑、三方证据裁决与 `REFEREE.md`、五维 100% 覆盖。role-qa / role-pm / 架构必查。
- `common/doc-architecture.md` — **文档逻辑图与架构说明（IRON-22/R15）**：图型选择表、架构六段骨架、各产物最小图要求、图文一致性检查。凡产出或评审 `.md` 的角色必查。
- `common/comment-architecture.md` — **注释四层架构意图（IRON-23/R16）**：文件头/类型/方法/分支四层、四语言模板、与契约对齐。凡写或审代码的角色必查。
- `common/mcp-governance.md` — **MCP 治理（IRON-25/R18）**：七列登记、五步接入、凭据零落库、审计与退役。接入或审计工具链必查。
- `common/cross-agent-memory.md` — **跨智能体与跨会话记忆同步（IRON-24/R17）**：`SYNC_BUS`、五步同步、部分同步、冲突 `supersedes`。任何跨端接手必查。
- `common/incident-triage.md` — **故障分诊与止损（IRON-26/R19）**：`SEV-1~4` 定级、首报五问、止损优先级、升级矩阵。任何线上故障首查。
- `common/evidence-collection.md` — **证据采集（IRON-26）**：五层证据矩阵、三支柱（指标/链路/日志）、封装五要素、抓现场六件套。
- `common/root-cause-methods.md` — **根因定位方法论**：假设矩阵与反证、六种定位手法、5Why 边界、伪根因对照表、三问验收。
- `common/incident-playbooks.md` — **八类高频故障剧本**：5xx/变慢/DB/缓存/MQ/运行时/分布式/发布，各含必查与误判点。
- `common/postmortem.md` — **复盘闭环（R19）**：时间线八段、`POSTMORTEM.md` 六节、Action Item 五要素、三层改进、MTTD/MTTR。
- `common/project-recon.md` — **存量项目测绘（IRON-27/R20）**：五轮扫描（骨架/入口/数据/契约/暗礁）、30 分钟速览、三张必画图、四问完成判据、只读边界。
- `common/pitfall-and-debt.md` — **暗礁与存量缺陷**：12 类坑与识别信号、七列登记、四策略（BLOCK/ISOLATE/DEFER/FIX_NOW）、禁在坑上盖楼。
- `common/impact-analysis.md` — **影响面推演**：五层反向依赖、七列影响矩阵、"会不会影响项目"三问、风险定级、可回滚设计。
- `common/regression-anchor.md` — **回归锚点与零缺陷**：基线三件套、特征测试、最小差异、零缺陷九条、与项目约定一致。
- `common/github-showcase.md` — **仓库门面（IRON-28/R21）**：仓库结构最小集、README 十一节骨架、徽章规范、About <160 字符、Topics 四层漏斗、六个失效信号。改 README / 仓库结构变更必查。
- `common/growth-posting.md` — **开源增长与发帖（IRON-29/R22）**：禁词表、标题三公式、四段漏斗、五平台差异、图位、五条红线、发布后闭环。写任何对外文案必查。
- `common/encoding-hygiene.md` — **编码卫生（IRON-30/R23）**：七类乱码成因（首位字节截断、次位写入自动转 CRLF）、读写五原则、五项可执行校验、BOM 与换行边界。写任何文本文件前后必查。
- `common/bilingual-docs.md` — **双语文档（IRON-28/R21）**：中文对 Codex 可用的三类损失、`X.md`+`X.zh-CN.md` 配对、`SYNC` 同步锚、结构等价五项判定、不译清单、触达即补。任何对外文档双向必查。
- `common/data-security-masking.md` — **数据安全与脱敏**：四级分类、脱敏矩阵（手机/证件/银行卡/邮箱/姓名/地址/车牌）、双列加密与指纹索引、日志脱敏、导出二次授权、三类越权、审计六要素。凡写 `RespDTO`、日志、导出、缓存必查。
- `common/kb-index.md` — **知识库检索索引（R24）**：两级有序键（叶层 `lexicon.tsv` + 页目录 `pager.tsv`）、章节块表、二元组分词、权重与 IDF、近邻提示、演进选型。查询知识库前必查。
- `common/ui-spec-first.md` — **页面规格先行（IRON-32/R25）**：两条路径（0-1 正向 / 存量逆向）、页面清单与 `PAGE-ID`、一页一职与密度上限、七要素契约、ASCII 线框、页面→接口→任务追溯、反模式。写任何页面前必查。
- `common/frontend-contract.md` — **前端工程契约**：Result 唯一解包口径、请求层唯一出口、状态边界、组件拆分阈值、样式 token、XSS 与令牌、前后端同源四条。写前端代码前必查。
- `common/performance-budget.md` — **性能预算（R26）**：十一项预算基线、达标证据三选一、分段定位、超标处置、容量压测。架构阶段定预算，自验阶段交证据。
- `common/skill-authoring.md` — **技能表达规范（IRON-34/R27）**：双读者模型、六段结构模板、体积预算、可机检措辞、反模式、蒸馏与保鲜、自检十条。写或改技能前必查。
- `stacks/api-contract-http.md` — **API 契约与对外异常响应**：禁路由参数、GET/POST 取舍、统一响应体、错误码枚举、异常到 HTTP 状态映射、参数收口 DTO、幂等、审计头。写任何对外接口必查。
- `stacks/java-backend-layering.md` — **Java 分层与数据边界**：五层职责、DTO 五件套、枚举强制、逻辑删除与唯一索引陷阱、禁硬编码、校验注解化、事务边界、防 N+1。Java 编码必查。
- `product/discovery-wish.md` — 许愿式六问、追问话术、P0 ≤ 5 范围收敛、干系人与反模式（PM-01）。
- `product/prd-spec.md` — PRD 九节、跃迁表五列与守卫互斥、五类边界模板、非功能四类数字、图文一致（PM-02/03/04）。
- `product/acceptance-ac.md` — AC 编号、五种可判定断言、禁用词改造、冲突出票与版本递增（PM-05/10）。
- `product/domain-admin.md` — 后台七类业务对象、权限三问、字典配置、审批六要素、导入导出（需求侧）。
- `product/handoff-pages.md` — 页面任务清单七列、拆分判据、动作到页面、交棒 UI/架构/任务板（PM-08）。
- `product/ui-visual-system.md` — 视觉体系：灰阶 6 档 + 单主色 + 字号 5 档 + 间距 6 档、token 命名、四断点（UI-01~04）。
- `product/ui-states-a11y.md` — 四态矩阵、防连点双约束、表单校验、a11y 七项（UI-05~08）。
- `product/ui-reverse-wireframe.md` — ASCII 线框、密度上限、存量逆向六步、三向追溯、八类反模式（UI-09~12）。
- `product/figma-design-handoff.md` — Figma 帧命名、版本三件套、导出规格、token 映射、设计交付八条自检。
- `testing/qa-quality-gate.md` — 双门禁、三层、五维 100%、R10 七列、QA_REPORT 七节、放行打回（QA-01~05）。
- `testing/qa-defect-referee.md` — 缺陷四分类、二次独立复跑、REFEREE 五节、Notify 同步（QA-06~08）。
- `testing/test-api-data.md` — 接口契约核查、8 类状态码、幂等并发、逻辑删除、多租户越权 8 格（QA-09~11）。
- `testing/test-perf-security.md` — 十一项预算证据、分段定位、安全矩阵 8 类（QA-12~14）。
- `testing/uitest-figma-baseline.md` — **UI 测试**：Figma 基线三件套、三种验收模式、接入与降级、版本锁与变更单（UT-01~04 / IRON-35）。
- `testing/uitest-visual-regression.md` — **UI 测试**：十项阈值、截图规格、动态区遮罩、基线更新与复测（UT-05~08 / R28）。
- `testing/uitest-acceptance-matrix.md` — **UI 测试**：14 项维度矩阵、a11y 七项、跨浏览器、UI_TEST_REPORT 六节（UT-09~12）。
- `testing/qa-requirement-trace.md` — **需求→用例→结果追踪专章**：四项输入、AC→TC 矩阵、六统计数字、孤儿判定、QA-14~18 与记忆锚点（QA-18 / IRON-36）。测试包针对需求写用例、输出测试结果必查。
- `common/project-memory.md` — **项目记忆协议（IRON-36/R29）**：五类文件、封闭 6 域、四步同步闭环、十项加载预算、分域镜像表、B9-MEMORY 验收。改任何文件前必查。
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
  - **IRON-21 领域触发域**：非领域任务不加载、不建目录、不引用规则（`../trigger-scope.md`）。
  - **IRON-22 文档必含逻辑图**：交付 md 必有可渲染图且图文一致。
  - **IRON-23 注释含架构意图**：四层注释，只翻译代码字面动作判违规。
  - **IRON-24 跨端记忆同步**：先同步后用，落后禁写。
  - **IRON-25 MCP 治理**：四要素确认、凭据零落库、最小权限、可退役。
  - **IRON-26 故障先止损后根因**：SEV-1/2 先恢复再定位，禁毁现场（`common/incident-triage.md`）。
  - **IRON-27 存量先测绘**：INCREMENTAL 首次接手/跨模块必须先出 `PROJECT_MAP`+`PITFALL_REGISTER`+`IMPACT_MATRIX`，未出禁改源码（`roles/role-recon.md`）。
  - **IRON-28 双语文档同步**：对外文档 `X.md`（英文权威）+`X.zh-CN.md`（中文镜像）成对，`rev` 相等、标题层级数相等、代码块逐字相同，冲突以英文为准（`common/bilingual-docs.md`）。
  - **IRON-29 宣传真实性与禁发布**：卖点必须指到文件路径、禁词出现即重写、绝对禁止 `git push`/`gh release`/发帖 API（`common/growth-posting.md`）。
- **IRON-30 编码零乱码**：UTF-8 无 BOM + LF + 末尾换行（`.ps1` 例外：必带 BOM，换行 LF/CRLF 均可但不混用）、禁字节截断中文、写后五项校验（`common/encoding-hygiene.md`）。
- **IRON-31 跨系统输出零乱码**：脚本输出编码必须显式声明、重定向写文本必须无 BOM 的 UTF-8、禁二进制混流、管道两端一致、对外展示统一 UTF-8（`common/encoding-hygiene.md`）。
- **IRON-32 页面规格先行**：无 `UI_SPEC.md`（页面清单+七要素+线框）禁写前端；一页一职，主区块 ≤ 3、主列表/主表单 ≤ 1、主操作 ≤ 5；存量必走 UI 逆向并附证据（`common/ui-spec-first.md`）。
- **IRON-33 租户隔离**：租户上下文只取令牌/服务端代管凭据；查询必带 `tenant_id` 且统一注入；跨租户零容忍；异步链路显式传上下文（`roles/role-admin-multi-tenant.md`）。
- **IRON-34 技能可执行表达**：条款带数字或封闭枚举，禁不可判定副词；结构固定；入口 < 32KB、INDEX < 8KB、CARD < 10KB、单片 < 8KB；锚点只增不改，改片必重建索引（`common/skill-authoring.md`）。
- **IRON-35 设计基线唯一**：UI 测试必须有版本化 Figma 基线（file key + version + node-id + 导出 PNG + token 表），缺一 `BLOCKED_NO_BASELINE`；禁以现状为新基线（`testing/uitest-figma-baseline.md`）。
- **R28 视觉回归阈值**：全页像素差 ≤0.10%、单区块 ≤0.30%、偏移 ≤1px、ΔE2000 ≤2.0、字体四值精确匹配、遮罩 <20%，每项附实测值（`testing/uitest-visual-regression.md`）。
- **IRON-36 项目记忆禁锢**：改文件必走四步闭环（CHANGELOG/域片锚点/INDEX/META），缺一 `MEMORY_DRIFT` 本轮作废；新会话按索引加载 ≤3 域片、≤24KB，禁整库注入；测试与产品各自单独处理（`common/project-memory.md`）。
- **R29 记忆加载预算**：入口 ≤8KB、单次 ≤3 域片、单片 ≤8KB、总量 ≤24KB、Seq 三处一致、查询返回行区间、包域隔离；`pm_sync.sh --check` 与 `check_memory.sh` 双检（`common/project-memory.md`）。

> 每个专属库均含「铁律（零容忍）」+「规则（逐条达标）」两层，缺层即视为知识库不合格。

## 专用分发包路由（由总库同步，IRON-35/R28/36/R29 已入总纲）

总库全量保留；以下两份包由 `scripts/sync_packages.sh`（或 `.ps1`）按 `packages/manifest.tsv`（52 条）逐字节同步生成，`packages/SYNC.md` 记录 SHA256。**一整套流程装总库，单角色装对应专用包**。

| 包 | 给谁 | 必读入口 | 专用知识 |
| :--- | :--- | :--- | :--- |
| `packages/product/` | 产品 / UI 人员 | `packages/product/SKILL.md` | `product/` 9 片（**UI 设计规格 5 片置于 `references/ui-design/`**）+ `common/` 6 片（含 `project-memory.md`）+ 2 角色片，共 17 片 |
| `packages/qa/` | 测试 / 质量人员 | `packages/qa/SKILL.md` | `testing/` 9 片（**UI 测试专章 3 片置于 `references/ui-test/`**）+ 9 片总库补充（含需求追踪与项目记忆），共 21 片；`qa-requirement-trace.md` 管「针对需求写用例 + 输出测试结果」 |

- 包内 `references/` 与 `memory/` **禁手改**；改知识一律改总库分片 → 登记 manifest → 重跑同步 → `--check` 零漂移 → 重建 `index/`。
- 产品包的 UI 设计规格与测试包的 UI 测试专章是**上下游**：设计侧出 `figma-design-handoff.md` 基线，测试侧按 `uitest-*-*.md` 判定，禁互相改写。
- **项目记忆各自单独处理**：产品包 `memory/DOMAINS.txt` = `core,product,ui-design`，测试包 = `core,qa,ui-test`；各带 `scripts/check_memory.sh` 与 `pm_query.sh`，运行态记忆在 `~/.ai-omni-brain/memory/projects/<hash8>/`，由 `scripts/pm_sync.sh/.ps1` 走四步闭环（IRON-36 / R29），禁跨域读写、禁整库注入。
- 漂移（缺失/不一致/清单外副本）即 `SYNC_DRIFT`，禁止交付该包。

## 查询协议

1. 角色被加载 → 读本表确定知识库路径。
2. 路径不确定或只知关键词时，先跑 `sh scripts/kb_query.sh "关键词"`，用返回的 `路径:起行-止行` 直接读该区间（R24）；索引报 `EMPTY` 再退回本表。
3. 物理读取对应 `.md` 全文，不可只读标题；命中区间可只读该段，但结论必须基于该段完整内容。
4. 若知识库内标注「补充查询」，一并读取补充文件。
5. 执行时以知识库中的铁律与规则为准；与角色 SKILL.md 冲突时，按 `../knowledge-convergence.md` 的优先级（铁律 > 排他职责 > 规则）消解。
6. 查询不到对应条目时，禁止臆造规范，须在 `Blocking_Issues` 登记「知识库缺失：<路径>」。

## 目录结构

```
knowledge-base/
├── INDEX.md                     ★ 极速索引：唯一入口（< 8KB），意图→分片直达
├── ROUTER.md                    本文件：按角色精确定位备用表 + 查询协议
├── index/                       检索索引（叶层+页目录+块表，kb_index_build.sh 生成）
├── common/                      通用规范
│   ├── git-workflow.md          Git：默认禁提交/禁逆向合并/冲突解决/查日志
│   ├── tooling-policy.md        加工具先问开发者（扩展功能）
│   ├── artifacts-location.md    产物外置目录 + SQL 落 db/ + POINTER 协议
│   ├── self-verify-and-accept.md 自验六节八门禁 + 架构预验收五节
│   ├── test-trust-and-referee.md 缺陷四分类 + 二次复跑 + 冲突裁决 + 100% 覆盖
│   ├── doc-architecture.md       文档逻辑图 + 架构六段骨架 + 图文一致性
│   ├── comment-architecture.md   注释四层架构意图 + 四语言模板
│   ├── mcp-governance.md         MCP 七列登记 + 五步接入 + 凭据零落库
│   ├── cross-agent-memory.md     SYNC_BUS + 五步同步 + 部分同步 + 冲突
│   ├── incident-triage.md        故障定级 SEV1-4 + 首报五问 + 止损优先级 + 升级
│   ├── evidence-collection.md    五层证据矩阵 + 三支柱 + 封装五要素 + 抓现场
│   ├── root-cause-methods.md     假设矩阵 + 六法定位 + 伪根因 + 三问验收
│   ├── incident-playbooks.md     八类高频故障剧本 + 必查三项 + 误判点
│   ├── postmortem.md             时间线八段 + 复盘六节 + Action Item 五要素
│   ├── project-recon.md          五轮测绘 + 30 分钟速览 + 三张必画图 + 只读边界
│   ├── pitfall-and-debt.md       12 类坑 + 七列登记 + 四策略处置
│   ├── impact-analysis.md        五层反向依赖 + 影响矩阵 + 风险定级 + 可回滚
│   ├── regression-anchor.md      基线三件套 + 特征测试 + 零缺陷九条
│   ├── github-showcase.md        仓库结构 + README 十一节 + 徽章 + About/Topics
│   ├── growth-posting.md         禁词表 + 标题公式 + 四段漏斗 + 平台差异 + 红线
│   ├── bilingual-docs.md         中英配对 + SYNC 锚 + 结构等价 + 不译清单
│   ├── data-security-masking.md  四级分类 + 脱敏矩阵 + 双列加密 + 三类越权 + 审计
│   ├── ui-spec-first.md          页面清单 + 七要素 + 线框 + 一页一职 + 两条路径
│   ├── frontend-contract.md      Result 解包 + 请求层 + 组件阈值 + token + 安全
│   ├── performance-budget.md     十一项预算 + 证据 + 分段定位 + 处置
│   ├── skill-authoring.md        双读者 + 结构模板 + 体积 + 蒸馏保鲜
│   ├── kb-index.md               两级有序键 + 页目录 + 块表 + 二元组分词 + 演进选型
│   ├── encoding-hygiene.md       七类乱码成因 + 读写五原则 + 五项校验 + 跨系统输出
│   └── project-memory.md         项目记忆协议（IRON-36/R29）+ 分域镜像 + 四步闭环
├── roles/                       产品·UI·架构·排障·门面·增长·测试角色知识库
│   ├── 00-profiler.md           测绘（产品前置）
│   ├── role-recon.md            存量认知（五轮测绘/坑登记/影响面/基线）
│   ├── role-pm.md               产品工程师（PRD/边界/验收）
│   ├── role-ui.md               UI/UX（配色/四态/交互）
│   ├── role-arch-0to1.md        架构师·从零（架构设计+数据表设计）
│   ├── role-admin-system-0to1.md 后台系统·从零（RBAC/会话/模块/动态路由）
│   ├── role-admin-multi-tenant.md 多租户 SaaS（隔离模型/上下文/配额/越权矩阵）
│   ├── role-guard-inc.md        架构师·增量（复用/兼容/性能）
│   ├── 00-tech-lead.md          架构师·任务分配（TASK-N/CR 审查）
│   ├── role-debug.md            排障与业务分析（根因/影响面/报告）
│   ├── role-github-showcase.md  仓库门面（README 双语/About/Topics/目录树）
│   ├── role-github-growth.md    开源增长（四段漏斗/三标题/红线）
│   └── role-qa.md               测试流程（验收/报告/打回）
├── product/                     产品与 UI 设计规格（9 片）
│   ├── discovery-wish.md        许愿六问 + 范围收敛
│   ├── prd-spec.md              PRD 九节 + 跃迁表 + 边界模板
│   ├── acceptance-ac.md         AC 断言 + 出票 + 版本
│   ├── domain-admin.md          后台域模型（需求侧）
│   ├── handoff-pages.md         页面任务清单 + 交棒
│   ├── ui-visual-system.md      视觉 token 与断点
│   ├── ui-states-a11y.md        四态 + 防连点 + a11y
│   ├── ui-reverse-wireframe.md  线框 + 密度 + 逆向六步
│   └── figma-design-handoff.md  Figma 帧命名 + 版本三件套 + 交付
├── stacks/                      后端·前端语言规范（按语言/框架拆分）
│   ├── java-alibaba-p3c.md      Java 资深后端（阿里嵩山版）
│   ├── java-backend-layering.md Java 分层/DTO/枚举/逻辑删除/禁硬编码
│   ├── api-contract-http.md     接口契约/错误码/异常响应/禁路由参数/幂等
│   ├── go-uber.md               Go 后端（uber-go）
│   ├── python-google.md         Python 后端（google）
│   ├── db-mysql-redis.md        数据存储（MySQL/Redis）
│   ├── mw-es-mq.md              中间件（MQ/ES）
│   ├── web-by-framework.md      前端工程师（React/Vue/Next/Nuxt/Svelte/TS）
│   └── ops-safety.md            运维安全
└── testing/                     测试工程师（9 片，UI 测试专章 3 片）
    ├── test-cases.md            ★ 高效测试用例库（七方法+九场景模板+P0/P1/P2）
    ├── qa-requirement-trace.md  ★ 需求→用例→结果追踪（QA-14~18 / 六统计数字 / 孤儿判定）
    ├── qa-quality-gate.md       双门禁 + 五维 100% + 报告七节
    ├── qa-defect-referee.md     四分类 + 二次复跑 + 三方裁决
    ├── test-api-data.md         接口/幂等/数据/多租户 8 格
    ├── test-perf-security.md    十一项预算证据 + 安全矩阵
    ├── uitest-figma-baseline.md        ★ UI 测试：Figma 基线三件套 + 版本锁
    ├── uitest-visual-regression.md     ★ UI 测试：十项阈值 + 遮罩 + 截图规格
    └── uitest-acceptance-matrix.md     ★ UI 测试：维度矩阵 + a11y + 报告六节
```
