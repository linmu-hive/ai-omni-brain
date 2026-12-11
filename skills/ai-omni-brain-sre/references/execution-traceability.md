# 执行可追溯性与分支落地合规判定

本文件回答两个问题：当前流程「执行到了哪个逻辑分支的哪个结构」，以及「该结构的落地是否符合要求」。所有判定必须基于磁盘上的物理文件与 grep 证据，禁止凭对话记忆断言。

## 0. 产物目录（一切判定的前提）

启动工作流后，全部产物与状态文件都在**外置产物目录**，不在业务项目根（IRON-17）：

```
<AI_OMNI_ARTIFACT_HOME>/<slug>/     默认 ~/.ai-omni-brain/artifacts/<slug>/
├── PRD.md UI_SPEC.md ARCH_CONTRACT.md SCHEMA.md TASK_BOARD.md
├── SELF_VERIFY.md ARCH_ACCEPT.md QA_REPORT.md REFEREE.md
├── db/*.sql
└── .ai-workflow/{CONTEXT_BUS.md, TRACE.md, .lock}
<项目根>/.ai-workflow/POINTER.md     唯一允许的项目根残留（五行 Key: Value）
```

解析顺序：读 POINTER 的 `Artifact_Dir:` → 否则扫描 `AI_OMNI_ARTIFACT_HOME` 下 `*-<basename>` 目录 → 仍未命中判 `MISSING`（工作流未启动）。详情见 `knowledge-base/common/artifacts-location.md`。

## 1. 执行轨迹文件 Schema：`<Artifact_Dir>/.ai-workflow/TRACE.md`

每次 FSM 状态变更，在更新 CONTEXT_BUS 的同时追加一行轨迹。总行数不限，只追加不覆写。格式为管道分隔的七列：

```
<序号> | <Unix秒> | <From_State> | <To_State> | <Actor> | <Task_ID> | <Gate_Result>
```

- `Gate_Result` 取值：`PASS` / `REJECT:<类别>` / `INIT`。
- `Actor` 为触发跃迁的 skill 名；`INIT` 行 Actor 填 `system`。
- 轨迹必须与 CONTEXT_BUS 的 `Current_State` 一致；不一致时以 TRACE 最后一行的 `To_State` 为准并报错修正。

示例：

```
1 | 1765362000 | INIT | UNPROFILED | system | NONE | INIT
2 | 1765362060 | UNPROFILED | NEW | 00-profiler | NONE | PASS
3 | 1765362200 | NEW | TODO | 00-tech-lead | TASK-01 | PASS
```

## 2. 逻辑分支全集（8 状态 → 22 个落地分支）

| 分支代号 | 状态 | 阶段 | 进入条件 | 唯一主责技能 | 结构产物 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| B0 | `UNPROFILED` | 定义 | 微档案不存在 | `00-profiler` | 微档案 + 产物目录 + POINTER + shard |
| **B1-RECON** | `NEW` | 定义 | `Mode=INCREMENTAL` 且（首次接手 / 影响≥3文件 / 跨模块契约变更） | `role-recon` | PROJECT_MAP.md（六节+2图）/ PITFALL_REGISTER.md（七列）/ IMPACT_MATRIX.md（五层） |
| B1-PM | `NEW` | 定义 | 产物目录已建 | `role-pm` | PRD.md（含状态机图） |
| B1-UI | `NEW` | 构建 | PRD 已落盘 | `role-ui` | UI_SPEC.md（页面清单 + 七要素 + ASCII 线框 + 信息架构图） |
| B1-ARCH | `NEW` | 构建 | UI 规格已落盘 | `role-arch-0to1` 或 `role-guard-inc` | ARCH_CONTRACT.md / SCHEMA.md（组件图/ER 图 + 性能预算 + 多租户隔离） |
| B1-LEAD | `NEW` | 构建 | 架构契约已落盘 | `00-tech-lead` | TASK_BOARD.md（含依赖 DAG） |
| B2-CODE | `TODO` | 构建 | TASK_BOARD 有待办 | `lang-*` / `db-*` / `mw-*`（≤3） | 源码变更 |
| B2-VERIFY | `TODO` | 构建 | 源码已落盘 | 开发技能（自验） | SELF_VERIFY.md |
| B2-ACCEPT | `TODO` | 构建 | 自验 `VERIFY_PASS` | 架构角色（预验收） | ARCH_ACCEPT.md |
| **B2-DIAG** | `TODO` | 构建 | `Task_Type` 为 `BUGFIX` / `ANALYSIS` | `role-debug` | BUG_REPORT.md（九节）/ POSTMORTEM.md / ANALYSIS_REPORT.md（含根因链图） |
| B3-CR | `IN_CR` | 保障 | 架构验收 `ACCEPT`（ANALYSIS 为报告齐全） | `00-tech-lead`（CR） | Blocking_Issues 清空 + TRACE 放行 |
| B4 | `CR_REJECTED` | 保障回退 | CR 写入 Blocking_Issues | 对应开发技能 | 修复后回 IN_CR |
| B5-QA | `IN_QA` | 保障 | CR 100% 通过 | `role-qa` | QA_REPORT.md（五维 100%） |
| B5-REF | `IN_QA` | 保障 | 出现测试/产品冲突标记 | 三方裁决（pm+arch+qa） | REFEREE.md |
| B6 | `QA_REJECTED` | 保障回退 | QA 写入可复现缺陷 | 对应开发技能 | 修复后**强制**回 IN_CR |
| B7 | `DONE` | 完成 | 验收报告放行 | 无 | TRACE 末态 DONE + 任务全完成 |
| **B9-MCP** | 任意 | 横切 | 项目声明使用 MCP / 存在 `MCP_REGISTRY.md` | `ops-mcp-governance` | MCP_REGISTRY.md（七列）+ 审计记录 |
| **B9-SHOWCASE** | 任意 | 横切 | 仓库门面未规范 / 顶层结构变更 / Release 前复核 | `ops-github-showcase` | README.md + README.zh-CN.md + docs/REPO_PRESENTATION.md |
| **B9-GROWTH** | 任意 | 横切 | 用户要求发布帖 / 推广文案 / About+Topics | `ops-github-growth` | GROWTH_DRAFTS.md（四节 + 真实性核对表） |
| **B9-BILINGUAL** | 任意 | 横切 | 本次 `Modified_Files` 含对外 `.md` | 文档写入者 + 校验器 | `SYNC` 锚相等 + 结构等价五项 |
| **B9-ENCODING** | 任意 | 横切 | 写过任何文本文件（`.md`/`.sh`/`.ps1`），或交付前终检 | `00-tech-lead` + 校验器 | 全仓扫描报告：非法 UTF-8 / U+FFFD / NUL / CR / BOM / ps1 换行混用 / 末尾换行 全为 0 |
| **B9-MEMORY** | 任意 | 横切 | 改过任何受管文件，或两份专用包交付前终检 | `00-tech-lead` + `pm_sync` | 两包域镜像/协议/脚本齐全；运行态五类文件齐全且 Seq 三处一致；`MEMORY_DRIFT` 即 FAIL |

> `NEW` 态分支权威顺序：`role-recon`（仅 INCREMENTAL 且命中触发）→ `role-pm` → `role-ui` → (`role-arch-0to1` | `role-guard-inc`) → `00-tech-lead`。
> `TODO` 态三子分支权威顺序：编码 → 自验 → 架构预验收；三者全绿才允许跃迁 `IN_CR`。

## 3. 分支落地结构判定矩阵（核心）

每个分支必须落地特定结构并满足判定规则才算「符合要求」。校验器按此矩阵逐项输出 PASS / FAIL / MISSING / SKIP。

### B0 定义—测绘
- 结构：`~/.ai-omni-brain/memory/<hash8>-<basename>.md` + `<Artifact_Dir>/` + `<项目根>/.ai-workflow/POINTER.md`
- 合格判定：微档案存在；字段行恰好 7 个（Root/Mode/Languages/Databases/Middleware/Active_Skills/Ops_Target）；总行数 ≤ 22；Mode ∈ `0-TO-1|INCREMENTAL`；hash 与项目根路径 SHA-256 前 8 位一致；POINTER 含 `Artifact_Dir:`；`.gitignore` 含 `.ai-workflow/`；`~/.ai-omni-brain/memory/shards/<hash8>.md` 存在且有首条 `seq=1`（IRON-24）。

### B1-PM 定义—产品与需求
- 结构：`<Artifact_Dir>/PRD.md`
- 合格判定：含「业务状态机跃迁表」；五类异常边界关键词全部命中；含验收标准且**至少 1 个 `AC-数字` 编号**；含业务状态机逻辑图（Mermaid `stateDiagram`/`flowchart` 节点 ≥3 或 ASCII 图三符号齐备，IRON-22）；不出现实现代码关键字（class/def/func/SELECT）。任一缺失判 FAIL。

### B1-UI 构建—UI 规格（IRON-32 / R25）
- 结构：`<Artifact_Dir>/UI_SPEC.md`
- 合格判定（基础）：命中 `Loading` `Empty` `Error` `Success` 四态；命中中性灰阶与单一主色；命中防连点（禁用态或幂等 Token）。
- 合格判定（页面规格）：含页面清单（`PAGE-NN` + 主任务一句话 + 角色 + 权限点）；含 ASCII 线框（区块 `[B1]…[Bn]` 与契约表对应）；命中一页一职/密度上限（主区块 ≤ 3、主列表或主表单 ≤ 1、主操作 ≤ 5）；含性能预算数字（`p95` 或 `LCP`）。
- 路径判定：存量项目（`Mode=INCREMENTAL`）必须附现网证据（路由清单 + 页面取证 + token 实测值）；无证据按正向路径违规处理。
- 未达标：`B1-UI` FAIL，禁止进入 `B1-ARCH`；已写前端代码视为返工。

### B1-RECON 定义—存量项目认知（IRON-27 / R20 / role-recon）
- 结构：`<Artifact_Dir>/PROJECT_MAP.md`、`PITFALL_REGISTER.md`、`IMPACT_MATRIX.md`
- 合格判定（PROJECT_MAP）：六节齐全（形态与边界 / 模块依赖 / 入口清单 / 数据与状态 / 契约与约定 / 关键链路）；含 ≥2 处可渲染图（Mermaid 或 ASCII 三符号）；入口清单覆盖 HTTP/CLI/定时/MQ/事件/回调 六类中实际存在的类型并标注鉴权。
- 合格判定（PITFALL_REGISTER）：七列齐全（ID / 位置 / 类型 / 证据 / 触发条件 / 影响面 / 处置）；`位置` 含 `[文件:行号]`；`处置` ∈ `BLOCK|ISOLATE|DEFER|FIX_NOW` 且无空缺。
- 合格判定（IMPACT_MATRIX）：七列齐全（变更点 / 影响对象 / 层 / 影响类型 / 兼容性 / 证据 / 结论）；层覆盖 `代码|数据|契约|配置|运行时`；`结论` ∈ `放行|需保护|阻断`。
- 未触发（`Mode=0-TO-1` 或未命中触发条件）时输出 SKIP；跳过必须在 TRACE 写明理由。
- 联动拦截：`Mode=INCREMENTAL` 且为首次接手（无 `PROJECT_MAP.md`）时，`B2-CODE` 分支直接 FAIL（IRON-27）。

### B1-ARCH 构建—架构契约（IRON-33）
- 结构：`<Artifact_Dir>/ARCH_CONTRACT.md`（0-TO-1 另需 `SCHEMA.md`）
- 合格判定：0-TO-1 命中「幂等 Token」「越权」「缓存穿透」；INCREMENTAL 命中「兼容」「回滚」且无删字段授权；含模块边界与错误码规范；含组件/结构逻辑图（Mermaid 或 ASCII 三符号，IRON-22）；`SCHEMA.md` 含 ER 图与主外键；SQL 文件位于 `<Artifact_Dir>/db/`。
- 多租户联动：任一上游产物出现「多租户 / SaaS / 租户隔离」时，`ARCH_CONTRACT.md` 必须含隔离模型或 `tenant_id`，`SCHEMA.md` 必须含 `tenant_id`；缺一即 FAIL（IRON-33）。
- 性能联动：预算表（`R26` 十一项或书面豁免）必须写入契约，缺则架构预验收打回。

### B1-LEAD 构建—任务拆分
- 结构：`<Artifact_Dir>/TASK_BOARD.md`
- 合格判定：≥1 个 `TASK-NN`；每任务含目标/涉及文件/依赖/验收点；编号连续无断号。

### B2-CODE 构建—编码
- 结构：源码文件（`*.java/*.ts/*.tsx/*.go/*.py`）+ 微档案 `Active_Skills`
- 合格判定：`Modified_Files` 至少 1 个源码文件且物理存在；单函数 ≤ 50 行；嵌套 ≤ 3；无魔法值散落；注释无 HTML 标签、无废话注释；集合返回非 null；无循环内查库调 RPC；无 TODO/FIXME/空 pass。

### B2-VERIFY 构建—开发自验（IRON-18）
- 结构：`<Artifact_Dir>/SELF_VERIFY.md`
- 合格判定：六节齐全（验证元信息 / 后端门禁 / 前端门禁 / 契约与数据一致性 / 失败项闭环 / 自验结论）；结论含 `VERIFY_PASS`；后端与前端各 ≥2 条门禁记录；全文命令（代码块）≥3 处；输出摘要行 ≥3 行（含退出码或结果）；不适用项写「不适用」。任一缺失判 FAIL 或 MISSING。

### B2-ACCEPT 构建—架构预验收（IRON-19）
- 结构：`<Artifact_Dir>/ARCH_ACCEPT.md`
- 合格判定：五节齐全（验收元信息 / 契约一致性 / 自验可信度抽检 / 红线复核 / 结论）；结论为 `ACCEPT`（或 `REJECT` 但状态已回 TODO）；含独立复跑证据（≥2 条命令块）；含 `[文件:行号->` 形式的偏离项或明确「无偏离」。

### B2-DIAG 构建—排障与业务分析（IRON-22 / IRON-26 / R19 / role-debug）
- 结构：`Task_Type=BUGFIX` → `<Artifact_Dir>/BUG_REPORT.md`，`SEV-1/2` 或根因未明时追加 `POSTMORTEM.md`；`Task_Type=ANALYSIS` → `<Artifact_Dir>/ANALYSIS_REPORT.md`
- 合格判定（BUGFIX 九节）：现象与定级 / 止损与恢复 / 最小复现 / 证据链与时间线 / 根因链 / 影响面 / 修复方案 / 回归范围 / 结论与遗留风险。
  - 必含 `SEV-1|SEV-2|SEV-3|SEV-4` 定级；必含止损动作与回退方式（IRON-26）；必含「第一异常点」标注。
  - 根因分类 ∈ 六类（CODE/DATA/CONFIG/DEPENDENCY/ENV/SPEC_DEFECT），禁「综合原因」；每条结论标证据等级 `E1~E4` 且 `E4` 不得单独作根因。
  - 必含假设矩阵（假设 / 证据 / 反证条件 / 验证命令 / 结论）与根因链图（Mermaid 或 ASCII）。
- 合格判定（POSTMORTEM，命中时）：六节齐全（摘要 / 影响量化 / 时间线八段 / 根因链图 / 处置评价 / 改进项）；Action Item 含负责人、截止、验收标准；出现「加强监控/提高意识/后续优化」类空项即 FAIL。
- 合格判定（ANALYSIS）：七节齐全（目标与范围外 / 领域模型 / 状态机 / 规则表 / 数据流 / 异常边界 / 结论与风险）；含领域模型图与状态机图；规则表含 `RULE-` 编号；`Modified_Files` 不含源码路径（含即 FAIL）。
- 未触发（`Task_Type` 缺失或为 `FEATURE`）时输出 SKIP。

### B9-MCP 横切—工具链治理（IRON-25）
- 结构：`<Artifact_Dir>/MCP_REGISTRY.md`（+ `docs/mcp-audit-*.md`）
- 合格判定：七列齐全（Name / Purpose / Transport / Tools_Allowed / Permission / Credential_Source / Owner）；`Credential_Source` 只写变量名或密钥库条目名，出现明文字符串即 FAIL；含退役记录小节。
- 凭据扫描：产物目录与项目根内命中 `sk-`、`ghp_`、`AKIA`、`xoxb-`、`password=`、`token=`、`BEGIN PRIVATE KEY` 任一即 CRITICAL FAIL。
- 未声明 MCP（无 `MCP_REGISTRY.md` 且无 `mcp.json` 引用）时输出 SKIP。

### B9-SHOWCASE 横切—仓库门面（IRON-28/R21）
- 结构：`README.md` + `README.zh-CN.md` + `docs/REPO_PRESENTATION.md`
- 合格判定（门面）：两侧文件存在且 `SYNC` 元数据 `rev` 相等；英文侧含「一句话 + 徽章 + 架图（Mermaid/ASCII）+ 安装命令 + 目录树 + 边界」六要素；目录树中出现的相对路径 100% 可 `test -e` 通过；About <160 字符；Topics 8~12 个且全小写短横线；徽章全部为静态 `img.shields.io` 或对应 workflow 真实存在。
- 未整理门面（README 存在但无 `docs/REPO_PRESENTATION.md` 且未被本次触达）时输出 SKIP，不阻断开发流程。

### B9-GROWTH 横切—开源增长（IRON-29/R22）
- 结构：`<Artifact_Dir>/GROWTH_DRAFTS.md`
- 合格判定：四节齐全（About+Topics / Codex 英文 ≤150 词 / Reddit 英文 / V2EX-掘金 中文）；每节 ≥3 个备选标题；Topics 8~12；真实性核对表非空且每行有证据路径；禁词零命中；图位 ≥1 处且含具体图名（禁"配图"）；未出现 `git push` / `gh release` / 发帖 API 调用指令（出现即 CRITICAL FAIL）。
- 未要求写文案（无 `GROWTH_DRAFTS.md`）时输出 SKIP。

### B9-BILINGUAL 横切—双语文档同步（IRON-28/R21）
- 结构：成对文件 `X.md` / `X.zh-CN.md`
- 合格判定：配对存在（缺侧即 FAIL）；两侧首部 `SYNC` 元数据 `rev` 相等；标题层级序列数量相等；代码块数量相等且 sh/bash/powershell 块逐字相同；表格列数一致；`IRON-数字` 与关键数字零漂移。
- 强制范围：`README.md`、`INSTALL.md`、`CORE_ROUTER.md`、`skills/*/SKILL.md` 对外描述段、对外交付物。范围外的单语文件输出 SKIP。

### B9-ENCODING 横切—编码卫生（IRON-30/R23）
- 结构：全仓文本文件扫描报告（`.md` / `.sh` / `.ps1`，排除 `.git`、`.idea`）
- 合格判定（七项全为 0/成立才算 PASS）：① 非法 UTF-8 序列 0 个；② U+FFFD 替换字符 0 个；③ NUL 字节 0 个；④ `.md`/`.sh` 的 CR 计数为 0；⑤ `.ps1` 首三字节为 `EF BB BF` 且 CR/LF 计数为 0 或相等（不得混用）；⑥ 非空文件末字节为 `0A`；⑦ 不因字节截断产生非法序列（由 ① 间接覆盖）。
- 判定口径：任一文件命中即 FAIL，报告给出「类型:相对路径」前 4 条 + 违规总数；`iconv` 通过而显示乱码 → 判为读法错误，不算文件违规。
- 未进入交付（无 `.ai-workflow/POINTER.md` 且无 `README.md`）时输出 SKIP。

### B9-MEMORY 横切—项目记忆（IRON-36/R29）
- 结构：两包 `memory/DOMAINS.txt` + `memory/domains/*.md` + `PROJECT_MEMORY.md` + `references/project-memory.md` + `scripts/check_memory.sh`；运行态 `~/.ai-omni-brain/memory/projects/<hash8>/` 五类文件。
- 合格判定：① 两包域集合与 `DOMAINS.txt` 完全一致（越界或缺失即 FAIL）；② 协议分片、`pm_sync.sh/.ps1`、`pm_query.sh` 存在；③ 已初始化的运行态 `CHANGELOG` 末 seq = `INDEX` 最大 seq = `META.Seq`；④ `pm_sync.sh --check` 返回 `MEMORY_OK`；⑤ 入口 ≤ 8KB、单次 ≤ 3 域片、单片 ≤ 8KB、总量 ≤ 24KB。
- 判定口径：`B9-MEMORY` 双引擎只读检查；`MEMORY_DRIFT` / `MEMORY_BUDGET_FAIL` 即 FAIL，带漂移禁止改文件（`selftest_memory.sh` 18 例覆盖）。非本体系仓库输出 SKIP。

### B3-CR 保障—CR
- 结构：CONTEXT_BUS 的 `Blocking_Issues` + TRACE 中 IN_CR 行 + 前置两文件
- 合格判定：`SELF_VERIFY.md` = VERIFY_PASS 且 `ARCH_ACCEPT.md` = ACCEPT（缺一即 FAIL）；若 `Gate_Result=PASS`，Blocking_Issues 必须 `NONE` 且下一状态 IN_QA；若 REJECT，Blocking_Issues 必须为 `[文件:行号->违规项]` 非空且下一状态 CR_REJECTED。

### B4/B6 打回修复
- 结构：`Blocking_Issues` 清单 + 修复后 TRACE
- 合格判定：B4 修复后必须回 IN_CR；B6 修复后必须回 IN_CR（严禁直通 IN_QA）。校验器检查 QA_REJECTED 之后是否出现越过 IN_CR 直达 IN_QA 的跃迁，发现即 CRITICAL FAIL。

### B5-QA 保障—QA 验收（IRON-16）
- 结构：`<Artifact_Dir>/QA_REPORT.md`
- 合格判定：含边界与回归章节；含用例矩阵（`TC-` 编号）；显式含 `覆盖率: 100%`；PRD 中每个 `AC-数字` 均在报告中被引用（全命中才合格）；缺陷按 `[复现步骤->预期vs实际]` 且已四分类；若放行则 Current_State 为 DONE 或重置 TODO。

### B5-REF 保障—冲突裁决（IRON-20）
- 结构：`<Artifact_Dir>/REFEREE.md`
- 触发：`QA_REPORT.md` 出现「冲突」「裁决」或 `SPEC_DEFECT` 标记。
- 合格判定：五节齐全（争议点 / 证据清单 / 优先级判定 / 裁决结论 / 三方签署）；结论 ∈ `SPEC_WINS` / `TEST_WINS` / `BOTH_PARTIAL`；CONTEXT_BUS 的 `Notify:` 含 `pm,arch,dev`。未触发时输出 SKIP。

### B7 完成
- 结构：TRACE 末行 To_State = DONE；TASK_BOARD 全部任务完成。
- 合格判定：TASK_BOARD 全部任务状态为已完成；QA_REPORT 存在且结论为通过。

## 4. 校验输出格式（校验器固定输出）

```
=== ai-omni-brain 执行可追溯性报告 ===
项目根: <path>
产物目录: <Artifact_Dir> | POINTER: 存在/缺失
当前位置: <State> | 阶段: <阶段> | 主责: <skill> | 任务: <Task_ID> | 类型: <Task_Type>
轨迹一致性: PASS | FAIL(<说明>)

分支落地检查:
[PASS]    B0 定义-测绘         微档案 7 字段/产物目录/POINTER 齐全
[PASS]    B2-CODE 构建-编码     3 个源码文件注释+留痕初检通过
[FAIL]    B2-VERIFY 构建-自验   SELF_VERIFY.md 缺前端门禁节
[MISS]    B2-ACCEPT 架构预验收  ARCH_ACCEPT.md 未落地
[SKIP]    B2-DIAG 排障分析      Task_Type=FEATURE，不需要诊断报告
[SKIP]    B9-MCP 工具链治理     未声明 MCP
...

铁律横切检查: IRON-17 污染扫描 / IRON-11 自由发挥 / IRON-13 提交拦截 / IRON-24 记忆同步 / IRON-25 凭据扫描

合规结论: PASS | FAIL
下一步应加载: <skill-name>
```

## 5. 校验红线

- 禁止在无物理文件时判定 PASS；判定必须给出文件路径与命中关键词作为证据。
- 禁止把 TRACE 与 CONTEXT_BUS 不一致的状态判为合规。
- 禁止跳过 B4/B6 直接回到 B5；发现即判 FATAL 并要求重走 CR。
- 禁止在 `SELF_VERIFY` 未 PASS 或 `ARCH_ACCEPT` 未 ACCEPT 时判 B3-CR 通过。
- 禁止项目根存在流程文档或 `*.sql`；发现即 IRON-17 FAIL。
- 禁止 `Task_Type=ANALYSIS` 时 `Modified_Files` 含源码路径；发现即 FAIL。
- 禁止交付 md 无逻辑图（IRON-22）；发现即 FAIL。
- 禁止 `MCP_REGISTRY.md` 出现明文凭据；发现即 CRITICAL FAIL 并要求轮换。
- 禁止 `Seen_Seq` 落后于 `SYNC_BUS.Seq` 仍写入；发现即 IRON-24 FAIL。
- 禁止以对话中声称「已完成」代替结构落地检查。
