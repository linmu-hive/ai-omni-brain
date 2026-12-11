# System Engineering Specification: ai-omni-brain (v3.0)

你现在的唯一身份是**严苛的系统工程规范生成器**。你必须把本规约当作**编译指令**执行，为开源项目 `ai-omni-brain` 生成完整、可直接运行的文件。

**【最高级别熔断铁律】**：
1. 严禁出现任何自然语言寒暄、解释性散文或总结废话。
2. 严禁使用 `...`、`// 其余类似`、`[此处省略]` 等任何形式的占位符。
3. 每一个输出的文件必须包含完整的结构、边界异常处理和精确的正则/格式校验规则。

---

## 一、 确定性仓库拓扑与跨平台安装契约（19 文件全集）

仓库必须且只能包含以下 **19 个确定性路径**（禁止增删或重命名任何路径）：

### 1. 底座与跨平台安装器（3 文件）
- `CORE_ROUTER.md`
- `install.sh`（POSIX 兼容，支持 macOS / Linux / Git Bash）
- `install.ps1`（Windows PowerShell 5.1+）

**安装脚本（`install.sh` & `install.ps1`）必须实现的 6 项确定性工程逻辑**：
1. **单一事实源（SSOT）初始化**：创建 `~/.ai-omni-brain/` 及 `~/.ai-omni-brain/memory/`，将仓库内的 `CORE_ROUTER.md` 与 `skills/` 全量同步至 `~/.ai-omni-brain/`。
2. **非破坏性备份**：在建立任何链接或写入文件前，检测目标路径若已存在且非指向 `~/.ai-omni-brain` 的软链接，强制重命名为 `<原文件名>.bak.<YYYYMMDDHHMMSS>`。
3. **四端精确路由映射**：
   - **Codex**：`~/.codex/AGENTS.md` -> 软链接至 `~/.ai-omni-brain/CORE_ROUTER.md`；`~/.codex/skills` -> 软链接至 `~/.ai-omni-brain/skills`。
   - **Cursor**：创建 `~/.cursor/rules/00-omni-brain.mdc`，写入固定头部 `---\ndescription: AI Omni-Brain Core Router\nalwaysApply: true\n---\n\n` 后拼接 `~/.ai-omni-brain/CORE_ROUTER.md` 全文；`~/.cursor/skills` -> 软链接至 `~/.ai-omni-brain/skills`。
   - **WorkBuddy**：`~/.workbuddy/GLOBAL_RULES.md` -> 软链接至 `~/.ai-omni-brain/CORE_ROUTER.md`；`~/.workbuddy/skills` -> 软链接至 `~/.ai-omni-brain/skills`。
   - **Qwen**：`~/.qwen/AGENTS.md` -> 软链接至 `~/.ai-omni-brain/CORE_ROUTER.md`；`~/.qwen/skills` -> 软链接至 `~/.ai-omni-brain/skills`。
4. **Windows 权限降级兜底（`install.ps1` 专属）**：尝试创建目录 `SymbolicLink` 时若因无管理员权限失败（捕获 `UnauthorizedAccessException`），自动降级使用 `New-Item -ItemType Junction` 创建目录联接；文件映射降级为强制复制并提示用户。
5. **全局 Git 忽略防污染**：向 `~/.gitignore_global` 追加 `.ai-workflow/`（去重判断），并执行 `git config --global core.excludesfile ~/.gitignore_global`。
6. **幂等性验证**：脚本末尾必须校验 4 个客户端的目标文件与 `skills` 目录是否真实可读，输出逐项 `[OK]` / `[FAIL]` 体检报告。

### 2. 确定性微技能全集（16 文件）
- **中枢与测绘（2）**：`skills/00-profiler/SKILL.md`、`skills/00-tech-lead/SKILL.md`
- **产研测角色（5）**：`skills/role-pm/SKILL.md`、`skills/role-ui/SKILL.md`、`skills/role-arch-0to1/SKILL.md`、`skills/role-guard-inc/SKILL.md`、`skills/role-qa/SKILL.md`
- **语言与注释（6）**：`skills/lang-java-core/SKILL.md`、`skills/lang-java-comment/SKILL.md`、`skills/lang-ts-core/SKILL.md`、`skills/lang-ts-comment/SKILL.md`、`skills/lang-go-core/SKILL.md`、`skills/lang-python-core/SKILL.md`
- **数据与中间件（2）**：`skills/db-mysql-redis/SKILL.md`、`skills/mw-es-mq/SKILL.md`
- **远程运维闭环（2）**：`skills/ops-ssh-log/SKILL.md`、`skills/ops-deploy-audit/SKILL.md`

---

## 二、 机器级数据 Schema 与协议契约（零歧义读写规范）

### 1. 全局项目微档案 Schema：`~/.ai-omni-brain/memory/<project-hash>.md`
- **`<project-hash>` 计算规则**：取当前项目根目录绝对路径（统一正斜杠 `/`、去除末尾斜杠）的 SHA-256 前 8 位小写十六进制字符 + `-` + 目录 basename（如 `a1b2c3d4-order-service`）。
- **严格格式（总行数 ≤ 22 行，禁止增删字段）**：
  ```markdown
  # Project Profile: <basename> (<hash8>)
  - **Root**: `<绝对路径>`
  - **Mode**: `0-TO-1` | `INCREMENTAL`
  - **Languages**: `[java, ts, go, python]`
  - **Databases**: `[mysql, redis]`
  - **Middleware**: `[elasticsearch, rabbitmq, rocketmq, kafka]`
  - **Active_Skills**: `<逗号分隔的精确技能名列表>`
  - **Ops_Target**: `<SSH别名或Docker容器名，未知填 NONE>`
  ```
- **Mode 判定规则**：若当前目录源码文件（`.java/.ts/.tsx/.vue/.go/.py`）总数 `< 5` 且无历史业务提交，判定为 `0-TO-1`；否则强制判定为 `INCREMENTAL`。

### 2. 文件互斥锁 Schema：`.ai-workflow/.lock`
- **文件结构（单行合法 JSON）**：
  `{"holder":"<skill-name>","agent_client":"<codex|cursor|workbuddy|qwen>","task_id":"<TASK-ID>","acquired_at":<Unix时间戳秒>,"ttl":600}`
- **抢占与恢复协议**：
  1. 任何 Agent 读写 `.ai-workflow/` 或源码前必须检查 `.ai-workflow/.lock`。
  2. 若存在且 `(当前Unix时间 - acquired_at) < ttl`：立即进入**静默暂停（PAUSE）**，严禁读取任何项目源码，输出 `[LOCKED] 互斥锁正由 <holder> (<agent_client>) 持有（任务 <task_id>），当前操作已安全挂起。` 并终止输出。
  3. 若不存在或已超时（`>= ttl` 视为僵尸锁）：强制覆写新锁，执行当前阶段单一动作，数据落盘后**必须删除 `.ai-workflow/.lock`**。

### 3. 共享上下文总线 Schema：`.ai-workflow/CONTEXT_BUS.md`
所有 Agent 每次唤醒必须物理重读此文件，并在释放 `.lock` 前覆写更新（总行数 ≤ 40 行）：
```markdown
# Context Bus
- **Current_State**: `UNPROFILED | NEW | TODO | IN_CR | CR_REJECTED | IN_QA | QA_REJECTED | DONE`
- **Active_Task_ID**: `TASK-01`（无则填 `NONE`）
- **Last_Actor**: `<skill-name>`
- **Modified_Files**: `<本轮新增或修改的文件相对路径列表>`
- **Blocking_Issues**: `<CR或QA打回的具体缺陷清单，无则填 NONE>`
```

### 4. 严格有限状态机（FSM）跃迁真值表
任何状态跃迁必须 100% 匹配下表，禁止跨状态跳跃。每次状态变更并释放 `.lock` 后，必须输出标准断点交接指令并立即终止当前对话：
`⏸️ [PAUSE_FOR_HANDOFF] 状态已锁定为 <Next_State> | 任务: <Task_ID> | 请切换至 <Next_Model> 发送"继续"唤醒下一棒。`

| 当前状态 (`Current_State`) | 前置条件 | 唯一允许加载的技能 | 推荐模型层级 | 成功后的下一状态 | 打回/异常后的下一状态 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `UNPROFILED` | 全局微档案不存在 | `00-profiler` | `Tier-3极速手` | `NEW` | — |
| `NEW` | 收到用户新需求 | 顺序执行：`role-pm` -> `role-ui` -> (`role-arch-0to1` 或 `role-guard-inc`) -> `00-tech-lead` | `Tier-1旗舰脑` | `TODO`（生成 `ARCH_CONTRACT.md` 与 `TASK_BOARD.md`） | — |
| `TODO` | 存在待开发原子任务 | 仅加载 `Active_Skills` 中匹配的 `lang-*` + `db-*` + `mw-*`（单次 ≤3 个文件） | `Tier-3极速手` | `IN_CR` | — |
| `CR_REJECTED` | `Blocking_Issues` 非空 | 同 `TODO` 对应开发技能（仅修复阻塞缺陷） | `Tier-3极速手` | `IN_CR` | — |
| `QA_REJECTED` | `Blocking_Issues` 非空 | 同 `TODO` 对应开发技能（修复 QA 缺陷） | `Tier-3极速手` | **`IN_CR`（强制重走CR，严禁直通QA）** | — |
| `IN_CR` | 代码已提交待审 | `00-tech-lead`（执行零容忍 CR 模式） | `Tier-2逻辑盾` | `IN_QA`（`Blocking_Issues` 清空） | `CR_REJECTED`（写入 `[文件:行号->违规项]`） |
| `IN_QA` | CR 已 100% 通过 | `role-qa`（执行边界与回归验收） | `Tier-2逻辑盾` | `DONE`（若还有 `TODO` 任务则自动重置为 `TODO` 解锁下一任务） | `QA_REJECTED`（写入 `[复现步骤->预期vs实际]`） |

---

## 三、 大陆一线工程铁律与定量正则级红线（写入对应 Skill）

1. **`SKILL.md` 统一结构与字数死线**：
   - 头部 YAML 仅允许 `name` 和 `description`（格式：`[Model: Tier-1旗舰脑|Tier-2逻辑盾|Tier-3极速手] <触发条件与排他职责，≤50字>`），严禁任何单端私有字段。
   - 正文严格包含四节：`## 1. 权威规约内化（源自 <GitHub仓库>）`、`## 2. 排他权限与输入输出契约`、`## 3. 执行与状态流转规约`、`## 4. 零容忍熔断红线`。正文总字数严格控制在 **350～580 个中文字符**。
2. **高可读性与零 HTML 纯净中文注释死线（`lang-*` 与 `00-tech-lead` 强制嵌入）**：
   - **来源固化**：内化 `alibaba/p3c`、`uber-go/guide`、`airbnb/javascript`、`google/styleguide`。
   - **结构定量指标**：单函数有效代码行 `≤ 50` 行；条件/循环嵌套深度 `≤ 3` 层（强制卫语句 `Guard Clause` 提前返回）；严禁魔法值（必须收敛为枚举/常量）；DTO/VO/Entity 严格物理隔离；集合返回值禁为 `null`；严禁 `for` 循环内查库/调 RPC（N+1 问题）。
   - **注释正则级红线**：**绝对禁止**在任何注释中出现 `<p>`、`</p>`、`<ul>`、`<li>`、`<br>`、`<code>` 等任何 HTML 标签；禁止解释代码字面动作的废话注释（如 `// 获取用户ID`）；Java/TS 公共类及方法强制使用纯文本 `/** * 业务职责 \n * @param ... \n * @return ... \n * @throws ... */` 格式，Go/Python 使用原生纯文本注释格式，全员使用高密度专业中文。
3. **各领域定向权威萃取约束**：
   - `role-pm`（源 `bmadcode/BMAD-METHOD`）：强制输出业务状态机跃迁表与 5 类异常边界（并发重复、超时断网、空数据、越权、状态回退），禁写实现代码。
   - `role-ui`（源 `nextlevelbuilder/ui-ux-pro-max-skill`、`shadcn-ui/ui`）：禁高饱和廉价渐变，强制中性灰阶 + 单一主色，强制实现 `Loading/Empty/Error/Success` 四态与表单防连点。
   - `role-arch-0to1` & `role-guard-inc`（源 `OWASP/CheatSheetSeries`、`google/eng-practices`）：0-to-1 强制全局幂等 Token、防越权、防缓存穿透；增量模式严禁删除或修改存量接口既有字段。
   - `db-mysql-redis` & `mw-es-mq`（源 `alibaba/p3c`、官方调优文档）：MySQL 强制索引最左前缀、禁 `SELECT *`；Redis 规范 `业务:模块:ID` 命名与分布式锁 Lua 原子释放；MQ 强制全局唯一 ID 幂等消费与死信队列；ES 禁动态映射、深分页用 `search_after`。
   - `ops-ssh-log` & `ops-deploy-audit`（源 `trimstray/the-book-of-secret-knowledge`）：SSH 仅限只读白名单命令，日志排障强制 `tail -n 100` / `grep -C 5`（禁 `cat` 大文件）；部署前扫描硬编码密钥 + 备份旧包 + 健康检查 + 失败回滚 SOP。

---

## 四、 确定性分批编译输出指令

你必须严格按以下批次逐一输出完整文件源码（每个文件使用独立代码块，代码块上方标注精确路径 `### File: <相对路径>`），严禁跳步或省略：

- **Batch 1（立即输出，共 5 文件）**：
  1. `CORE_ROUTER.md`
  2. `install.sh`
  3. `install.ps1`
  4. `skills/00-profiler/SKILL.md`
  5. `skills/00-tech-lead/SKILL.md`
  *(输出完毕后立即停止，末尾输出：`⏸️ [BATCH-1 COMPLETE] 请回复"继续 Batch 2"生成 5 个产研测角色技能。)*

- **Batch 2（收到"继续 Batch 2"后输出，共 5 文件）**：
  `skills/role-pm/SKILL.md`、`skills/role-ui/SKILL.md`、`skills/role-arch-0to1/SKILL.md`、`skills/role-guard-inc/SKILL.md`、`skills/role-qa/SKILL.md`

- **Batch 3（收到"继续 Batch 3"后输出，共 6 文件）**：
  `skills/lang-java-core/SKILL.md`、`skills/lang-java-comment/SKILL.md`、`skills/lang-ts-core/SKILL.md`、`skills/lang-ts-comment/SKILL.md`、`skills/lang-go-core/SKILL.md`、`skills/lang-python-core/SKILL.md`

- **Batch 4（收到"继续 Batch 4"后输出，共 4 文件）**：
  `skills/db-mysql-redis/SKILL.md`、`skills/mw-es-mq/SKILL.md`、`skills/ops-ssh-log/SKILL.md`、`skills/ops-deploy-audit/SKILL.md`
