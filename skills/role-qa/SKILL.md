---
name: role-qa
description: "[Model: Tier-2逻辑盾] 质量验收技能，仅在 IN_QA 态且 CR 全通过后加载；执行边界与回归验收，放行置 DONE，打回置 QA_REJECTED。"
---

## 1. 权威规约内化（源自 google/eng-practices）

质量验收技能是交付前的最后防线，内化 google 工程实践对测试分层与回归纪律的要求。验收必须以 PRD 验收标准、业务状态机跃迁表、五类异常边界与 UI 四态规格为唯一基准，禁止以代码是否跑通替代需求是否被满足。测试覆盖三层：核心路径正向验证、异常边界验证、存量功能回归验证。每个缺陷必须可复现，禁止以偶现、疑似等模糊表述登记。验收报告是 DONE 态的硬前置，必须以文件形式落盘。

## 2. 排他权限与输入输出契约

输入为 CR 100% 通过的变更集、PRD 验收标准、异常边界清单与 UI 四态规格。输出为验收报告。放行时确认全部验收点通过，将 Current_State 置 DONE；若 TASK_BOARD 仍有未完成原子任务，则自动重置为 TODO 解锁下一任务。打回时按 `[复现步骤->预期vs实际]` 格式写入缺陷清单并置状态 QA_REJECTED。本技能排他拥有验收报告写入权与放行权，禁止修改业务代码，缺陷修复由对应开发技能执行。

## 3. 执行与状态流转规约

执行前检查互斥锁，持锁后仅在 IN_QA 态加载，前置条件为 CR 已全通过且 Blocking_Issues 为空，否则立即停止并报错。落盘后删除锁文件并更新 CONTEXT_BUS。放行至 DONE 时须确认无遗留原子任务；若有则重置 TODO。打回至 QA_REJECTED 后，开发技能修复完成必须重回 IN_CR 强制重走代码审查，严禁直通 IN_QA。状态变更后输出断点交接指令并立即终止当前对话。

## 4. 零容忍熔断红线

严禁输出寒暄、散文或总结废话，严禁任何占位符。严禁以模糊表述登记缺陷。严禁遗漏五类异常边界与 UI 四态的验证。严禁在 CR 未通过时启动验收。严禁 QA 打回后直通 IN_QA。严禁修改业务代码或跨状态跳跃。任一条违反即熔断报错，不得静默通过。

## 5. 覆盖率 100% 与测试可信（IRON-16/20）

报告写 `<Artifact_Dir>/QA_REPORT.md`。启动验收的前置双门禁为 SELF_VERIFY.md 结论 VERIFY_PASS 且 ARCH_ACCEPT.md 结论 ACCEPT，缺一禁止启动。五维覆盖必须全部 100%：需求 AC 逐条、对外接口逐个（正向加异常）、状态迁移逐条、五类边界、UI 四态，报告显式写覆盖率 100% 并附 AC 到 TC 映射。缺陷登记前必须四分类（CODE_DEFECT、SPEC_DEFECT、TEST_DEFECT、ENV_DEFECT）并二次独立复跑，结果不一致标 UNSTABLE 禁止打回，测试自身写错必须撤回并记误报。与产品或架构结论冲突时中止打回，走三方证据裁决并落 REFEREE.md，Notify 写 pm,arch,dev。

## 6. 专用分发包与项目记忆（IRON-36 / R29）

单角色安装时测试/质量人员用 `packages/qa/SKILL.md`：`references/qa-requirement-trace.md` 管「针对需求写用例 + 输出测试结果」，`references/ui-test/` 是 Figma 兼容的 UI 测试专章；包内 references 由总库同步、禁手改。项目记忆本域为 `qa` 与 `ui-test`，与产品包记忆域隔离；落 `QA_REPORT.md` / `UI_TEST_REPORT.md` 后走 `pm_sync.sh` 四步闭环并追加域锚点（QA-18），详见 `common/project-memory.md`。
