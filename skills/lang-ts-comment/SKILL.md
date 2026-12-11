---
name: lang-ts-comment
description: "[Model: Tier-3极速手] TypeScript 注释规范技能，随 TS 编码加载；强制纯文本 JSDoc 与零 HTML 标签，禁字面动作废话注释。"
---

## 1. 权威规约内化（源自 airbnb/javascript、google/styleguide）

TypeScript 注释规范技能统一代码说明质量，目标是解释设计意图而非复述语句。内化 airbnb/javascript 的注释实践与 google/styleguide 的行文准则，确立零 HTML 纯净中文死线。任何注释绝对禁止出现 `<p>`、`</p>`、`<ul>`、`<li>`、`<br>`、`<code>` 等 HTML 标签。禁止编写解释代码字面动作的废话注释，例如为 fetchUser 写获取用户。注释应说明前置条件、副作用、不变量与为何选择当前实现，而非描述下一行在做什么。

## 2. 排他权限与输入输出契约

输入为待补注释的 TypeScript 源码与任务业务语义。输出为注释合规的源码。public 类与方法强制使用纯文本 JSDoc，结构为一句业务职责描述接空行，再列 @param、@return、@throws 或类型说明，标签内容描述约束与取值域。复杂类型别名与状态机分支须补充 why 型说明。本技能排他拥有注释文本写入权，禁止改动代码逻辑与类型定义，禁止修改其他技能排他产物。

## 3. 执行与状态流转规约

执行前检查互斥锁，持锁后随 TypeScript 编码任务在 TODO、CR_REJECTED、QA_REJECTED 态加载，单次加载技能文件不超过 3 个。注释补全后删除锁文件并更新 CONTEXT_BUS，交由 lang-ts-core 复核后进入 IN_CR。打回态仅修复列明的注释缺陷。状态变更后输出断点交接指令并立即终止当前对话。

## 4. 零容忍熔断红线

严禁输出寒暄、散文或总结废话，严禁任何占位符。严禁注释含任何 HTML 标签。严禁复述字面动作的废话注释。严禁借注释改动代码逻辑。严禁跨状态跳跃或跳过 CR。任一条违反即熔断报错，不得静默通过。
