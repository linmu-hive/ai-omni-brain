# 安装与使用说明

本体系零第三方运行时依赖：技能与知识库全为 Markdown，安装器与校验器只用操作系统自带能力。

---

## 一、安装

### 方式 A：自动安装（推荐）

**Windows**（PowerShell 5.1+，系统自带）

```powershell
cd D:\ai-omni-brain
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

> 必须带 `-ExecutionPolicy Bypass`。Windows 默认执行策略禁止运行本地未签名脚本，加上该参数可临时绕过，不修改系统全局设置。

**macOS / Linux / Git Bash / WSL**

```bash
cd /path/to/ai-omni-brain
bash install.sh
```

**安装器执行内容**

1. 建立事实源目录 `~/.ai-omni-brain/`（`CORE_ROUTER.md` + `skills/` + `memory/`）
2. 把 18 个技能复制到 `~/.workbuddy/skills/`
3. 把 `CORE_ROUTER.md` 映射为四端入口：
   - WorkBuddy → `~/.workbuddy/GLOBAL_RULES.md`
   - Codex → `~/.codex/AGENTS.md` + `~/.codex/skills/`
   - Cursor → `~/.cursor/rules/00-omni-brain.mdc` + `~/.cursor/skills/`
   - Qwen → `~/.qwen/AGENTS.md` + `~/.qwen/skills/`
4. 向 `~/.gitignore_global` 追加 `.ai-workflow/` 并注册为全局忽略

安装器会先备份已存在的同名入口文件（带时间戳后缀），不会静默覆盖。

### 方式 B：手动安装

1. 把 `skills/` 下 18 个目录整体复制到 `~/.workbuddy/skills/`
2. 把 `CORE_ROUTER.md` 复制为各端入口：

| 端 | 入口文件 |
| :--- | :--- |
| WorkBuddy | `~/.workbuddy/GLOBAL_RULES.md` |
| Codex | `~/.codex/AGENTS.md` |
| Cursor | `~/.cursor/rules/00-omni-brain.mdc`（文件头加 `--- description: ... alwaysApply: true ---`） |
| Qwen | `~/.qwen/AGENTS.md` |

3. 建立 `~/.ai-omni-brain/`，放入 `CORE_ROUTER.md`，并把 `skills/` 复制一份进去作为事实源

### 方式 C：只在当前项目用，不装全局

不需要安装。把 `skills/` 留在项目内，直接按路径引用即可；校验器也可直接在原地运行。

---

## 二、验证安装

```powershell
# Windows
powershell -NoProfile -ExecutionPolicy Bypass -File ~/.workbuddy/skills/ai-omni-brain-sre/scripts/validate_pipeline.ps1 <任意项目路径>
```

```bash
# macOS / Linux
sh ~/.workbuddy/skills/ai-omni-brain-sre/scripts/validate_pipeline.sh <任意项目路径>
```

正常输出应包含六段：当前执行位置、分支结构落地判定（11 行）、铁律横切检查、当前分支结论、合规结论、下一步应加载。

判定值含义：

| 判定 | 含义 |
| :--- | :--- |
| `PASS` | 结构产物齐备且合规 |
| `FAIL` | 产物存在但不合规，必须修复 |
| `MISSING` | 本阶段应产出但缺失 |
| `SKIP` | 尚不适用（如未到 DONE） |

退出码：`0` 无 FAIL；`1` 存在不合规项，禁止跃迁；`2` 参数或路径错误。

---

## 三、日常使用

### 全流程

```
用 ai-omni-brain 推进「<你的需求描述>」
```

体系按 FSM 逐棒推进，每次状态变更输出断点交接：

```
⏸️ [PAUSE_FOR_HANDOFF]
Current_State: TODO → IN_CR
Last_Actor: lang-java-core
Next_Skill: 00-tech-lead
```

看到该标记即代表当前轮结束，回复「继续」才会进入下一棒。

### 单角色

```
/role-pm     需求与 PRD
/role-ui     UI/UX 规格
/role-qa     测试与验收
/00-profiler 项目微档案
```

### 知识查询

智能体内部会先读 `references/knowledge-base/INDEX.md` 定位，再只读命中的那一个分片。你不需要手动指定，直接问即可，例如：

```
Java 里集合该不该返回 null？
增量改造要怎么列影响面？
测试用例怎么覆盖并发幂等？
```

---

## 四、项目工作目录约定

首次进入某项目时，体系会在项目根创建 `.ai-workflow/`：

```
<项目根>/.ai-workflow/
├── .lock               互斥锁（存在即表示有角色在写）
├── CONTEXT_BUS.md      当前状态 / 任务 / 执行者 / 变更文件 / 阻塞项
├── TRACE.md            状态跃迁轨迹（只追加，七列）
├── artifacts/          结构产物
│   ├── PRD.md
│   ├── UI_SPEC.md
│   ├── ARCH_CONTRACT.md
│   ├── TASK_BOARD.md
│   └── QA_REPORT.md
└── PROFILE.md          项目微档案（实际存放于 ~/.ai-omni-brain/memory/）
```

`.ai-workflow/` 已加入全局 gitignore，不会污染业务仓库。

---

## 五、常见问题

**Q：写出来的 PRD、验收报告、建表 SQL 会跑到我的项目里吗？**
不会。产物默认外置到 `~/.ai-omni-brain/artifacts/<项目名>-<hash8>/`，SQL 进 `db/`。项目根只会生成一个 `.ai-workflow/POINTER.md` 指路文件（五行 Key: Value），安装器已把它写进 gitignore。可用环境变量 `AI_OMNI_ARTIFACT_HOME` 改到别的盘。

**Q：怎么确认流程真的按「自验 → 架构验收 → 测试」走了？**
跑校验器。它会逐条打印 14 个分支的判定，其中 `B2-VERIFY`（自验）、`B2-ACCEPT`（架构预验收）、`B5-QA`（覆盖率 100%）、`B5-REF`（冲突裁决）四项不过就退出码 1，禁止跃迁。

**Q：没装 Python 能用吗？**
能。本仓库不含任何 `.py` 文件。校验器为 PowerShell（Windows 自带）与 POSIX sh（macOS / Linux 自带）双原生实现。Python 仅作为「被支持的目标编码语言」出现在技术栈知识库中。

**Q：PowerShell 报「无法加载文件，未对文件进行数字签名」？**
命令前加 `-ExecutionPolicy Bypass`，这是 Windows 默认执行策略限制，不是脚本问题。

**Q：ps1 输出中文乱码？**
脚本已存为 UTF-8 with BOM。若仍乱码，检查终端的代码页：`chcp 65001`。

**Q：sh 版在 macOS 上报语法错误？**
sh 版为 POSIX 语法，不使用数组与 bash 4 特性，兼容 macOS 自带 bash 3.2 与 Linux dash。若仍有问题，用 `bash validate_pipeline.sh` 显式指定。

**Q：装完发现技能没生效？**
重启客户端。WorkBuddy / Codex / Cursor 均在启动时扫描技能目录。

**Q：想卸载？**
删除 `~/.ai-omni-brain/`、各端入口文件、以及 `~/.workbuddy/skills/` 下 18 个技能目录即可。项目内的 `.ai-workflow/` 可保留或删除，不影响其他项目。
