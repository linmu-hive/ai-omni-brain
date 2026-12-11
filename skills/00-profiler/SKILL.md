---
name: 00-profiler
description: "[Model: Tier-3极速手] 项目微档案测绘技能，仅在 UNPROFILED 态加载；计算项目哈希、判定 Mode、生成 7 字段微档案，禁止读写业务源码逻辑。"
---

## 1. 权威规约内化（源自 ai-omni-brain/spec-v3）

测绘是全流程的确定性入口，任何后续角色都依赖本技能产出的微档案。微档案是项目唯一身份快照，路径为 `~/.ai-omni-brain/memory/<project-hash>.md`，总行数不得超过 22 行，字段固定 7 个，禁止增删。`project-hash` 由项目根目录绝对路径的正斜杠规范化形式去除末尾斜杠后取 SHA-256 前 8 位小写十六进制，拼接连字符与目录 basename 构成，例如 `a1b2c3d4-order-service`。同一路径必须得到同一哈希，禁止使用相对路径或符号链接路径参与计算。

## 2. 排他权限与输入输出契约

输入仅为项目根目录绝对路径与目录内文件清单，禁止读取源码内容。输出为单个微档案文件，字段依次为 Root、Mode、Languages、Databases、Middleware、Active_Skills、Ops_Target。Languages 取 detected 的 java、ts、go、python 子集；Databases 取 mysql、redis 子集；Middleware 取 elasticsearch、rabbitmq、rocketmq、kafka 子集；未知项一律填 NONE。Active_Skills 为逗号分隔的精确技能名列表，必须与检测结果一一对应。本技能排他拥有微档案写入权，其他技能禁止修改该文件。

## 3. 执行与状态流转规约

Mode 判定为硬规则：当源码文件（扩展名限 `.java/.ts/.tsx/.vue/.go/.py`）总数小于 5 且无历史业务提交时判定 0-TO-1，否则强制判定 INCREMENTAL。历史业务提交的判定以本地仓库提交记录中存在非初始化提交为准。写入前先检查 `.ai-workflow/.lock`，持锁后完成单一动作，落盘后立即删除锁文件。微档案生成成功后将 CONTEXT_BUS 的 Current_State 置为 NEW，Last_Actor 置为 00-profiler，并输出断点交接指令后终止当前对话，禁止继续加载任何下游技能。

## 4. 零容忍熔断红线

禁止输出寒暄、散文或总结废话，禁止任何占位符。禁止增删微档案字段或超过 22 行。禁止在 Mode 判定时主观臆断，必须依据源码数与提交记录的确定性统计。禁止读写业务源码的实现逻辑。禁止跨状态跳跃，UNPROFILED 只能跃迁至 NEW。持锁后异常中断必须清理锁文件，遗留锁在 600 秒后视为僵尸锁可被覆写。违反任一条即刻熔断并报错，不得静默降级。

## 5. 产物目录与 POINTER（IRON-17）

测绘时必须创建 `<AI_OMNI_ARTIFACT_HOME>/<slug>/` 及其 `db/`、`docs/`、`.ai-workflow/` 子目录，slug 为项目名规整后加 hash8，hash 必须与微档案文件名一致。必须写 `<项目根>/.ai-workflow/POINTER.md` 五行：Artifact_Dir、Slug、Project_Root、Hash8、Schema 为 1。必须确保 `.gitignore` 含 `.ai-workflow/`，且业务项目根不得出现任何流程文档与 `*.sql`。产物目录已存在时只校验不覆盖。
