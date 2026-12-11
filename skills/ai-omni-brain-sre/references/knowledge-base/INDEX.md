# 知识库极速索引 INDEX（唯一入口，常驻可读）

> 检索铁律：智能体只常驻本文件（< 5KB）。命中下表后**只读命中的那一个分片**，禁止一次加载多个分片、禁止加载总纲全文、禁止遍历目录。未命中 → 登记 `Blocking_Issues`「知识库无覆盖」并停，禁止凭记忆作答。本文件是唯一索引源，任何角色查询知识必须先读本页。

## 一、意图 → 分片直达表（只读命中的一行所指文件）

| 你要做的事（命中词） | 唯一只读文件 | 覆盖主题 |
| :--- | :--- | :--- |
| 判断项目类型/生成微档案/Mode/测绘/建产物目录 | `roles/00-profiler.md` | 7 字段微档案、hash、Mode 判定、POINTER |
| 写需求/PRD/用户故事/验收标准/异常边界/AC-ID | `roles/role-pm.md` | BMAD、状态机跃迁、5 类边界、AC 断言 |
| 做 UI/UX/配色/四态/交互/防连点/页面设计 | `roles/role-ui.md` | 中性灰阶+单主色、四态、可访问性 |
| 从零架构/技术选型/接口契约/数据表建模/分库分表 | `roles/role-arch-0to1.md` | 整套架构、全面数据表、三项安全基因 |
| 扩展功能/改存量/兼容/性能评估/复用现有 | `roles/role-guard-inc.md` | 优先复用、影响面矩阵、兼容、性能 |
| 拆任务/TASK-N/任务板/CR 审查/代码审查/架构预验收 | `roles/00-tech-lead.md` | WBS 拆分、零容忍 CR、ARCH_ACCEPT |
| 写测试用例/用例设计/覆盖率/回归/QA | `testing/test-cases.md` | 用例库、设计方法、覆盖率算法 |
| 测试流程/验收报告/打回/QA_REPORT/缺陷登记 | `roles/role-qa.md` | 测试三层、用例矩阵、打回规则 |
| 产物放哪/别写进项目/SQL 迁移文件/POINTER/目录规范 | `common/artifacts-location.md` | 外置目录、slug、SQL 外置、例外豁免 |
| 写完自验/前后端验证/编译构建单测/ARCH_ACCEPT | `common/self-verify-and-accept.md` | 六节自验、八门禁、五节预验收 |
| 测试与产品冲突/缺陷分类/复跑/覆盖率100%/REFEREE | `common/test-trust-and-referee.md` | 四分类、证据优先级、裁决三选一、五维覆盖 |
| 写 Java/后端 Java/阿里规约 | `stacks/java-alibaba-p3c.md` | 嵩山版手册、命名/集合/并发/SQL |
| 写 Go/Golang | `stacks/go-uber.md` | uber-go、错误处理、并发 |
| 写 Python | `stacks/python-google.md` | google style、异常、可变默认参数 |
| 写前端/Web/React/Vue/Next/Nuxt/Svelte/TS/JS | `stacks/web-by-framework.md` | 按框架规范、airbnb/antfu/阿里F2E |
| 数据库/MySQL/Redis/SQL/索引/缓存 | `stacks/db-mysql-redis.md` | 索引最左前缀、Redis 键名、Lua 锁 |
| 消息队列/MQ/Kafka/RabbitMQ/ES/搜索 | `stacks/mw-es-mq.md` | 幂等消费、死信、禁动态映射 |
| 运维/SSH/日志/排障/部署/发布/回滚 | `stacks/ops-safety.md` | 只读白名单、tail/grep、部署审计 |
| git/合并/冲突/提交/分支/回滚版本 | `common/git-workflow.md` | 禁逆向合并、冲突 7 步、默认禁提交 |
| 加工具/装依赖/引入库/装包/新工具 | `common/tooling-policy.md` | **先问开发者**；未授权禁引入 |
| 铁律全文/违反后果/边界细则/查某条 IRON/R | `../knowledge-convergence.md` | IRON-1~20 + R1~14 全文（非常驻） |

## 二、常驻速查：20 条铁律一句话

1 逐级跃迁、打回重走 CR｜2 读写前查锁｜3 注释禁 HTML/废话｜4 集合禁 null、禁循环查库｜5 增量禁改存量字段｜6 禁 SELECT *、锁用 Lua｜7 MQ 幂等+死信、ES 禁动态映射｜8 SSH 只读、禁带密钥发布｜9 UI 四态+防连点｜10 无物理文件禁判 PASS｜11 禁自由发挥｜12 注释必写｜13 默认禁提交｜14 0-1 必出架构+数据表｜15 扩展优先复用+兼容+性能｜16 五维覆盖 100%｜17 产物与 SQL 外置、项目根零污染｜18 写完必自验（前后端八门禁）｜19 架构预验收 ACCEPT 才进 CR｜20 测试四分类+二次复跑+冲突证据裁决。

冲突优先级：**铁律 > 角色排他职责 > 规则**；同层冲突以更具体分片为准。

## 三、检索协议（每次查询固定三步）

1. 读本页 → 命中第一张表的一行（可多行，但逐行读、不批量）。
2. 只读该行「唯一只读文件」全文；分片内含「铁律/规则」两层，按之执行。
3. 需要某条铁律精确定义时才跳 `../knowledge-convergence.md`，禁止预先整篇加载。

## 四、知识库规模（分片独立，单片均 < 6KB）

产品 1 / UI 1 / 架构 3 / 后端与前端 7 / 测试 1 / 通用 5 = 20 个分片 + 本索引 + 总纲。每个分片自包含，可单独替换升级，不影响其他。
