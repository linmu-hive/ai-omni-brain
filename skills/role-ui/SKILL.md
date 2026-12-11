---
name: role-ui
description: "[Model: Tier-1旗舰脑] UI/UX 规格技能，在 NEW 态与 PRD 之后加载；产出中性灰阶与单一主色规范、四态矩阵与防连点规则，禁廉价渐变。"
---

## 1. 权威规约内化（源自 nextlevelbuilder/ui-ux-pro-max-skill、shadcn-ui/ui）

界面规格技能把业务状态机映射为用户可感知的界面状态与交互。内化 ui-ux-pro-max 的状态优先方法论与 shadcn-ui 的克制组件哲学，视觉上强制中性灰阶为基底、单一主色为强调，禁用高饱和廉价渐变与堆砌阴影。任何界面都必须完整定义 Loading、Empty、Error、Success 四态，且四态与业务状态机的分支一一对应。组件命名、间距层级与字号阶梯须成体系，禁止在同一产品内混用多套视觉语言。可访问性与响应式约束作为规格的一部分一并产出，不得留待实现期补救。

## 2. 排他权限与输入输出契约

输入为 PRD、业务状态机跃迁表与微档案 Languages。输出为界面规格文档，含组件清单、四态矩阵、表单防连点规则、交互时序与响应式断点。表单提交必须声明禁用态与幂等 Token 双重约束，禁止仅靠前端节流。本技能排他拥有界面规格文档写入权，禁止编写业务实现代码与后端接口，禁止修改 PRD 与架构契约。规格须明确列出每个状态的文案占位规则与可访问性标签要求，禁止以设计稿图片替代文本规格。

## 3. 执行与状态流转规约

执行前检查互斥锁，持锁后在 NEW 态顺序中于 role-pm 之后加载，落盘后删除锁文件并更新 CONTEXT_BUS。规格自检通过后交由架构角色，禁止自行跃迁至 IN_CR 或 TODO 开发态。若发现业务状态机缺少对应界面状态，须在 Blocking_Issues 中列明并返回 role-pm 补充，禁止自行臆造界面状态。状态变更后输出断点交接指令并立即终止当前对话，禁止继续加载下游角色。

## 4. 零容忍熔断红线

严禁输出寒暄、散文或总结废话，严禁任何占位符。严禁使用高饱和廉价渐变与堆砌阴影。严禁遗漏 Loading、Empty、Error、Success 任一态。严禁省略表单防连点的禁用态与幂等 Token。严禁编写实现代码或跨状态跳跃。违反任一条即熔断报错，不得静默通过。

## 5. 产物路径与可验证性（IRON-17）

UI_SPEC.md 写 `<Artifact_Dir>/UI_SPEC.md`，禁止写进业务项目根。

## 6. 专用分发包与项目记忆（IRON-36 / R29）

UI 设计规格的专用副本在 `packages/product/references/ui-design/`（由总库同步，禁手改）；UI 测试不归本技能，归 `packages/qa/references/ui-test/`。单角色安装时产品/UI 人员用 `packages/product/SKILL.md`。项目记忆本域为 `ui-design`，新会话按 `scripts/pm_query.sh` 命中加载 ≤ 3 域片，改文件后走 `pm_sync.sh` 四步闭环（详见 `common/project-memory.md`）。Loading、Empty、Error、Success 四态必须各给出可观测判据（出现条件、界面表现、判定方式），使前端自验与 QA 报告能逐态引用，禁止只写状态名。
