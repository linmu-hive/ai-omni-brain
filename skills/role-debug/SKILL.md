---
name: role-debug
description: "[Model: Tier-2逻辑盾] 故障排查与业务分析技能，仅在 Task_Type 为 BUGFIX 或 ANALYSIS 时加载；先分诊止损再取证定位，产出 BUG_REPORT.md / ANALYSIS_REPORT.md / POSTMORTEM.md，不改业务代码。"
---

## 1. 权威规约内化（Google SRE 应急响应 + ITIL + eng-practices）

排障不是猜，是**证据链归约**：任何根因结论必须指向可重放证据（失败用例、日志原文、trace 片段、SQL 结果、配置差异）。更重要的前提是**事件的第一目标是恢复服务**，不是解释原因——`SEV-1/2` 必须先止损再定位，把 MTTR 与根因两条线分开走。缺失证据的判断只能登记为待验证假设（`E4`），禁止升级为结论。业务分析同理：以实体、状态机、规则表、数据流四要素还原**真实行为**，而不是复述需求期望。与 role-qa 的分工：role-qa 判是否符合需求，本技能判为什么不符合需求。

## 2. 排他权限与输入输出契约

输入为故障现象或分析目标、PRD 验收标准、`CONTEXT_BUS.md` 的 `Task_Type`、日志与代码只读视图。输出按类型：
- `BUGFIX` → `<Artifact_Dir>/BUG_REPORT.md`（九节：现象与定级 / 止损与恢复 / 最小复现 / 证据链与时间线 / 根因链 / 影响面 / 修复方案 / 回归范围 / 结论与遗留风险）。
- `BUGFIX` 且 `SEV-1/2` 或根因未明 → 追加 `<Artifact_Dir>/POSTMORTEM.md`（六节 + 可验收 Action Item）。
- `ANALYSIS` → `<Artifact_Dir>/ANALYSIS_REPORT.md`（七节，含领域模型图与状态机图）。

本技能排他拥有三份报告的写入权与根因判定权；禁止改业务代码、禁止改 PRD、禁止改验收标准。

## 3. 执行与状态流转规约

执行前按 `cross-agent-memory.md` 完成同步五步并检查互斥锁。仅在 `TODO`（BUGFIX/ANALYSIS）态加载，`Task_Type` 未登记即停并报错。执行顺序固定为：分诊定级 → 止损（按需）→ 证据采集 → 七步定位 → 根因分类 → 影响面同源扫描 → 方案与回归 → 复盘（按需），每步留证据等级 `E1 实测 > E2 日志/trace > E3 代码推导 > E4 经验`，`E4` 不得作结论。落盘后删锁并更新 `CONTEXT_BUS`：BUGFIX 置 `Self_Verify=PENDING` 交开发技能；ANALYSIS 置 `Current_State=IN_CR` 交 `00-tech-lead`（只审报告不审代码）。状态变更后输出断点交接指令并终止。

## 4. 零容忍熔断红线

严禁无证据根因（"可能是缓存""重启后好了""应该是并发"即熔断，`IRON-11`）；`SEV-1/2` 未止血就深挖根因、或止血动作无记录判 `IRON-26`；严禁只修表象（清缓存、加重试、吞异常、调大超时）而不说明为何不掩盖真因；严禁改日志级别、删日志、未抓三件套就重启（证据破坏）；严禁数据修复不备份、不核对影响行数；严禁 ANALYSIS 改业务源码；严禁跳过影响面同源扫描；严禁把 `E4` 写成结论；严禁产物写进业务项目根（IRON-17）；严禁复盘 Action Item 写成"加强监控/提高意识"类空项。

## 5. 报告结构与图要求（IRON-22）

`BUG_REPORT.md` 必含根因链因果图（Mermaid `flowchart TD`），标注**第一异常点**与每条证据等级，并含假设矩阵（假设/支撑证据/反证条件/验证命令/结论）；`ANALYSIS_REPORT.md` 必含领域模型图与状态机图，规则表逐条编号 `RULE-01`；`POSTMORTEM.md` 必含时间线八段与根因链图。图与正文节点名一致，缺图判不合格。引用代码按 `[文件:行号->结论]`，引用日志给原文与时间戳（含时区）。

## 6. 知识库路由（加载即查，只读命中一片）

必读 `references/knowledge-base/roles/role-debug.md`（全链判据、六分类、九节骨架）；按需：`common/incident-triage.md`（定级止损首报升级）、`common/evidence-collection.md`（五层证据/三支柱/抓现场）、`common/root-cause-methods.md`（假设矩阵/二分/差异/伪根因）、`common/incident-playbooks.md`（八类剧本）、`common/postmortem.md`（复盘闭环）、`common/doc-architecture.md`（图型）、`common/cross-agent-memory.md`（交接）、`stacks/ops-safety.md`（日志/SSH 只读取证）。先读 `knowledge-base/INDEX.md` 命中唯一分片，禁止凭记忆作答。
