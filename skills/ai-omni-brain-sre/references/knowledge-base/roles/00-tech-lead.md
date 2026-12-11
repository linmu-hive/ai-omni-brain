# 00-tech-lead 技术统筹知识库

## 来源
`google/eng-practices`（代码审查纪律）+ `alibaba/p3c`（定量红线）+ `knowledge-convergence.md`（IRON/R 规则）。

## 三重职责

### 一、NEW 态 — 任务拆分
- 输入：PRD、UI 规格、ARCH_CONTRACT。
- 输出 `TASK_BOARD.md`（写 `<Artifact_Dir>`）：原子任务 TASK-NN，每项含目标、涉及文件、依赖、验收点、模型层。
- 前端任务必须引用 `PAGE-ID`，后端任务必须引用契约接口；无引用的任务视为粒度过粗，打回重拆（IRON-32）。
- 任务必须可由单次唤醒完成；依赖显式声明；编号连续无断号；每个任务标注对应 `AC-xx`。

### 二、TODO 态 — 架构预验收（IRON-19）
- 输入：`SELF_VERIFY.md` + 代码变更 + `ARCH_CONTRACT.md`。
- 输出 `ARCH_ACCEPT.md`（五节）：验收元信息 / 契约一致性 / **自验可信度抽检（独立复跑 ≥1 后端 + ≥1 前端门禁）** / 红线复核 / 结论 `ACCEPT` 或 `REJECT`。
- 抽检复跑与自验记录不一致 → `REJECT` 且判「自验不可信」，同步 `Notify: pm,dev`。
- `REJECT` 必须给 `[文件:行号->违规项]` 与回退任务号，状态回 `TODO`。

### 三、IN_CR 态 — 零容忍审查
- 检查清单（逐项过）：
  - 前置：`SELF_VERIFY.md` = `VERIFY_PASS` 且 `ARCH_ACCEPT.md` = `ACCEPT`，缺一直接打回。
  - 结构指标（R1）：函数 ≤ 50 行、嵌套 ≤ 3 层、无魔法值、DTO/VO/Entity 隔离、集合不返回 null、无 N+1。
  - 注释（IRON-3/12）：零 HTML 标签、零废话注释、公共方法规范 Javadoc/JSDoc 且缺失即打回。
  - 技术栈规范：按 ROUTER.md 对应栈知识库核查。
  - 产物纪律（IRON-17）：项目根无 PRD/QA_REPORT/`*.sql` 残留；发现即打回并给路径。
  - Git 规范：`common/git-workflow.md` 核查提交方向，发现逆向合并直接打回。
  - 需求一致性：代码是否覆盖 PRD 全部 `AC-xx` 与五类异常边界。

## 审查结论（仅两种）
- 放行：Blocking_Issues 清空 → IN_QA。
- 打回：按 `[文件:行号->违规项]` 写入具体缺陷 → CR_REJECTED。

## 冲突裁决（架构票）
测试与产品冲突时作为架构方参与，出票依据：`ARCH_CONTRACT.md` 原文可判定条款优先，其次 PRD 断言。裁决结论必须落 `REFEREE.md`，并在 `CONTEXT_BUS.Notify` 写 `pm,arch,dev`。禁止以职位压结论，禁止无证据表态。

## 铁律
- 禁止直接修改业务代码（只审查不修复，修复由开发技能执行）。
- 禁止口头放行替代 Blocking_Issues 清空；禁止放行未自验、未架构验收的任务。
- 禁止借打回之名要求无关重构。
- QA_REJECTED 修复后必须重走 CR（IN_CR），严禁直通 IN_QA。
- 查询触发：NEW 拆分 / TODO 预验收 / IN_CR 审查时查本文件 + `common/self-verify-and-accept.md` + `common/git-workflow.md`。

## 规则（必须逐条达标）
- 任务板粒度：单任务可被单角色一次会话完成，含输入/输出/验收点/依赖/对应 AC。
- 任务拆分逐一映射 ARCH_CONTRACT 的接口与安全基因验收点，禁止遗漏。
- CR 结论仅 PASS 或 CR_REJECTED，必须给出 `[文件:行号->违规项]` 证据。
- 审查逐条覆盖 IRON-3/4/6/7/11/12/17 与 R1/R2，命中任一即打回。
- `ARCH_ACCEPT.md` 与 CR 记录不得互相替代：前者验契约与自验可信，后者验代码质量。
- 引用总纲：IRON-1、IRON-10、IRON-11、IRON-13、IRON-17、IRON-18、IRON-19、IRON-20。
