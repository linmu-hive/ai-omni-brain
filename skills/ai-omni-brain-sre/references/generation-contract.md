# 19 文件生成契约（确定性编译）

## 1. 文件全集（19 路径，禁止增删或重命名）

### 底座与安装器（3）
1. `CORE_ROUTER.md`
2. `install.sh`（POSIX：macOS / Linux / Git Bash）
3. `install.ps1`（Windows PowerShell 5.1+）

### 中枢与测绘（2）
4. `skills/00-profiler/SKILL.md`
5. `skills/00-tech-lead/SKILL.md`

### 产研测角色（5）
6. `skills/role-pm/SKILL.md`
7. `skills/role-ui/SKILL.md`
8. `skills/role-arch-0to1/SKILL.md`
9. `skills/role-guard-inc/SKILL.md`
10. `skills/role-qa/SKILL.md`

### 语言与注释（6）
11. `skills/lang-java-core/SKILL.md`
12. `skills/lang-java-comment/SKILL.md`
13. `skills/lang-ts-core/SKILL.md`
14. `skills/lang-ts-comment/SKILL.md`
15. `skills/lang-go-core/SKILL.md`
16. `skills/lang-python-core/SKILL.md`

### 数据与中间件（2）
17. `skills/db-mysql-redis/SKILL.md`
18. `skills/mw-es-mq/SKILL.md`

### 远程运维闭环（2）
19. `skills/ops-ssh-log/SKILL.md`
20. `skills/ops-deploy-audit/SKILL.md`

**规约计数矛盾说明**：原文标题称「19 文件全集 / 确定性微技能全集（16 文件）」，但其显式枚举与 Batch 1–4 实际列出 17 个技能路径（中枢 2 + 角色 5 + 语言 6 + 数据 2 + 运维 2 = 17），加上 3 个安装器共 20 个路径。本契约以「显式枚举的路径 + 分批指令」为最高优先级事实源，生成全部 20 个文件；标称计数 19/16 仅作原文引用。不得因此删减任一枚举路径。

## 2. 分批指令

- Batch 1（5 文件）：`CORE_ROUTER.md`、`install.sh`、`install.ps1`、`skills/00-profiler/SKILL.md`、`skills/00-tech-lead/SKILL.md`。结束输出 `⏸️ [BATCH-1 COMPLETE] 请回复"继续 Batch 2"生成 5 个产研测角色技能。` 并停止。
- Batch 2（5 文件）：`role-pm`、`role-ui`、`role-arch-0to1`、`role-guard-inc`、`role-qa`。
- Batch 3（6 文件）：`lang-java-core`、`lang-java-comment`、`lang-ts-core`、`lang-ts-comment`、`lang-go-core`、`lang-python-core`。
- Batch 4（4 文件）：`db-mysql-redis`、`mw-es-mq`、`ops-ssh-log`、`ops-deploy-audit`。

每文件使用独立代码块，代码块上方标注 `### File: <相对路径>`。严禁跳步或省略。

## 3. 单个 SKILL.md 的强制结构

YAML frontmatter 仅允许两个字段：

```yaml
---
name: <skill-name>
description: [Model: Tier-1旗舰脑|Tier-2逻辑盾|Tier-3极速手] <触发条件与排他职责，≤50字>
---
```

正文严格四节，顺序与标题逐字一致：

```markdown
## 1. 权威规约内化（源自 <GitHub仓库>）
## 2. 排他权限与输入输出契约
## 3. 执行与状态流转规约
## 4. 零容忍熔断红线
```

正文总字数严格 `350～580` 个中文字符。严禁自然语言寒暄、占位符（`...`、`// 其余类似`、`[此处省略]`）。

## 4. 技能 → 来源 → 核心铁律映射

| 技能 | 内化来源 | 必须写入的核心铁律 |
| :--- | :--- | :--- |
| `00-profiler` | `ai-omni-brain/spec-v3` | 微档案 7 字段、≤22 行、SHA-256 前 8 位、Mode 判定 |
| `00-tech-lead` | `google/eng-practices`、`alibaba/p3c` | 任务原子化、零容忍 CR、函数 ≤50 行、嵌套 ≤3 层、注释零 HTML |
| `role-pm` | `bmadcode/BMAD-METHOD` | 业务状态机跃迁表、5 类异常边界、禁写实现代码 |
| `role-ui` | `nextlevelbuilder/ui-ux-pro-max-skill`、`shadcn-ui/ui` | 中性灰阶 + 单一主色、禁廉价渐变、四态、表单防连点 |
| `role-arch-0to1` | `OWASP/CheatSheetSeries`、`google/eng-practices` | 幂等 Token、防越权、防缓存穿透 |
| `role-guard-inc` | `OWASP/CheatSheetSeries`、`google/eng-practices` | 严禁删改存量接口字段、兼容旧客户端、回滚方案 |
| `role-qa` | `google/eng-practices` | 边界与回归、`[复现步骤->预期vs实际]`、打回强制重走 CR |
| `lang-java-core` | `alibaba/p3c` | 函数 ≤50 行、卫语句、无魔法值、DTO/VO/Entity 隔离、禁 N+1 |
| `lang-java-comment` | `alibaba/p3c`、`google/styleguide` | 纯文本 Javadoc、禁 HTML 标签、禁废话注释 |
| `lang-ts-core` | `airbnb/javascript` | 不可变性、卫语句、禁 any、集合不返回 null |
| `lang-ts-comment` | `airbnb/javascript`、`google/styleguide` | 纯文本 JSDoc、禁 HTML 标签、禁字面动作注释 |
| `lang-go-core` | `uber-go/guide` | 短变量作用域、error 显式处理、禁 panic 作流程控制 |
| `lang-python-core` | `google/styleguide` | PEP8、类型注解、显式异常、禁可变默认参数 |
| `db-mysql-redis` | `alibaba/p3c`、官方调优文档 | 索引最左前缀、禁 SELECT *、`业务:模块:ID`、Lua 原子释放锁 |
| `mw-es-mq` | 官方调优文档 | MQ 全局唯一 ID 幂等消费、死信队列、ES 禁动态映射、深分页 search_after |
| `ops-ssh-log` | `trimstray/the-book-of-secret-knowledge` | SSH 只读白名单、`tail -n 100` / `grep -C 5`、禁 cat 大文件 |
| `ops-deploy-audit` | `trimstray/the-book-of-secret-knowledge` | 扫硬编码密钥、备份旧包、健康检查、失败回滚 SOP |

## 5. 安装脚本 6 项确定性逻辑

1. SSOT 初始化：`~/.ai-omni-brain/` 与 `~/.ai-omni-brain/memory/`，同步 `CORE_ROUTER.md` 与 `skills/`。
2. 非破坏性备份：目标已存在且非指向 `~/.ai-omni-brain` 的软链接 → 重命名为 `<原文件名>.bak.<YYYYMMDDHHMMSS>`。
3. 四端映射：Codex `~/.codex/AGENTS.md` + skills；Cursor `~/.cursor/rules/00-omni-brain.mdc`（固定头部拼接全文）+ skills；WorkBuddy `~/.workbuddy/GLOBAL_RULES.md` + skills；Qwen `~/.qwen/AGENTS.md` + skills。
4. Windows 降级：`install.ps1` 捕获 `UnauthorizedAccessException` → 目录改 `New-Item -ItemType Junction`，文件改强制复制并提示。
5. Git 防污染：向 `~/.gitignore_global` 去重追加 `.ai-workflow/`，执行 `git config --global core.excludesfile ~/.gitignore_global`。
6. 幂等验证：逐项输出 `[OK]` / `[FAIL]` 体检报告。

## 6. 交付前质量校验

- 20 个枚举路径存在且可读取，无增无缺（原文标称 19，矛盾见第 1 节说明）。
- 17 个 SKILL.md 的 YAML 仅含 `name` 与 `description`；description 以 `[Model: ...]` 开头。
- 17 个 SKILL.md 正文四节标题逐字匹配；字数落在 `[350, 580]`。
- 全文无 `...`、`// 其余类似`、`[此处省略]`。
- 两份安装脚本包含全部 6 项逻辑且语法可解析。
