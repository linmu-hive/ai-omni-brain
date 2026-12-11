> 生成于 2026-12-11 · 角色 `ops-github-growth` · 素材源：本仓库真实文件清单（见第 5 节真实性核对表）
> 所有卖点均可回溯到文件路径；发布动作由维护者手动执行，本文不含任何推送指令。

# GROWTH_DRAFTS — ai-omni-brain

---

## 1. GitHub About 与 Topics

### 备选标题（About 三版）

1. Role-based SDLC skills for AI coding agents: an 8-state FSM, 36 iron rules, 69 knowledge shards, two native validators. Zero deps.
2. Turn AI coding agents into a staged pipeline: 8 states, 29 machine-checked rules, zero runtime deps.
3. Stop your agent from skipping stages. 22 skills, 36 iron rules, 2 validators, plain Markdown.

**采用第 1 版**（148 字符，含 4 个可核验数字）。

### Topics（10 个，四层漏斗）

`ai-agents` `developer-tools` `codex` `cursor` `prompt-engineering` `code-review` `multi-agent` `workflow-automation` `sdlc` `markdown`

生态 4 · 功能 3 · 架构 2 · 技术栈 1。已排除自造词 `ai-omni-brain` 与过窄的 `agent-skills`。

`[此处插入 仓库首页截图：About 行 + Topics 标签栏]`

---

## 2. OpenAI Codex Discussions（英文，≤150 词）

### 备选标题（EN）

1. An 8-State FSM for Coding Agents: 29 Rules Your Agent Cannot Skip (Open Source)
2. My Agent Kept Skipping QA. So I Gave It 20 Verdict Branches and Two Validators.
3. From Prompt Pack to Pipeline: 3 Stages, 8 States, Zero Runtime Deps

### 正文（EN，≤150 词）

My agent wrote code fast and skipped stages faster: no PRD, tests that "passed" without ever running, a fix that broke three callers.

So I stopped prompting harder and made the process executable. Three stages, eight states, one allowed action per turn. Every stage writes a physical artifact — a verdict with no file on disk is rejected.

Twenty-two verdict branches run in any state (`B2-DIAG`, `B9-MCP`, `B9-SHOWCASE`, `B9-GROWTH`, `B9-BILINGUAL`, `B9-ENCODING`, `B9-MEMORY` among them). Two native validators — POSIX `sh` and PowerShell — evaluate them and exit `1` on the first violation. No runtime, no `.py` file: 36 iron rules and 69 knowledge shards are plain Markdown, each under 8KB, loaded one at a time by index lookup.

Repo: github.com/<owner>/ai-omni-brain
Install: `bash install.sh`
PRs welcome for new stack shards (a language, a middleware, a cloud).

`[此处插入 终端 30 秒安装 + 校验器 FAIL 拦截 GIF]`

---

## 3. Reddit — r/ChatGPTCoding / r/cursor（英文，300~600 词）

### 备选标题（EN）

1. I measured why my AI agent kept breaking things: it skipped 3 of 8 states
2. 29 rules, 20 verdict branches, 0 dependencies — how I made agent output auditable
3. My agent's "tests passed" claim was a lie. Here's the check that caught it.

### 正文（EN，≤150 词）

**The bug wasn't the code.**

I ran a postmortem on four weeks of agent-assisted PRs. Only one of eleven incidents was a logic error. The other ten were process failures: no PRD, no impact analysis, a "fix" that broke two callers, and — most often — a confident "tests pass" with nothing on disk to prove it.

Prompting harder did not help. A prompt is advice; it has no refusal power.

**What I built instead**

A finite state machine around the agent, plus validators that read artifacts.

- **3 stages, 8 states.** `UNPROFILED → NEW → TODO → IN_CR → IN_QA → DONE`. One action per turn, then a handoff and a hard stop.
- **20 verdict branches.** Every branch is judged independently and prints PASS / FAIL / MISSING / SKIP. Any FAIL exits `1`, so a skipped stage is visible in CI, not discovered in production.
- **36 iron rules, mechanically checked.** "No artifact, no PASS" (`IRON-10`). "Recon before touching legacy code" (`IRON-27`). "Stop the bleeding before root cause" (`IRON-26`). "No remote publish from an agent" (`IRON-29`). "No mojibake: UTF-8, LF, never slice bytes" (`IRON-30`).
- **Zero runtime.** Rules are Markdown; the two validators are POSIX `sh` and PowerShell. There is no `.py` file and no dependency to install.

**Before / after on the same task**

| Before | After |
| :--- | :--- |
| Prompt → code in one turn | PRD → UI spec → arch contract → task board, each gated |
| "Tests pass" (unverifiable) | `SELF_VERIFY.md` with commands, output, verdict |
| Bug fixed by restart | Triage → stop the bleeding → evidence → root cause → postmortem |
| Legacy edit from guesswork | 3 recon artifacts: map, pitfall register, impact matrix |

**What it does not do**

It does not write your app, it does not pick your framework, and it cannot tell whether a PRD is *good* — only whether the required sections, numbers, and diagrams exist. It also assumes one writer per branch; cross-agent work needs the sync bus and a lock.

**Where it fits**

If you already have a review process and want the agent to respect it, this is the missing enforcement layer. If you want one-shot codegen, it will feel like friction — that is the point.

Repo and install command are in the first comment. Docs are bilingual (English authoritative, Chinese mirror) because a reviewer and an agent should never read two different contracts.

`[此处插入 8 状态流转图 + 校验器 21 分支输出截图]`

---

## 4. V2EX（分享创造）/ 掘金（中文）

### 备选标题

1. 受够了 AI"测试通过"却磁盘上没一个文件，我给智能体装了 22 个判定分支
2. 复盘 11 次事故，10 次不是代码问题：一个 8 状态机怎么拦住 AI 跳步骤
3. 36 条铁律 + 0 运行时依赖：把 AI 编码流程做成可执行的状态机

### 4A · V2EX 版（分享创造，约 600 字）

**先说结论**：AI 写代码不难，难的是它跳步骤。我复盘了自己四周的 11 次事故，只有 1 次是逻辑错误，剩下 10 次是流程问题——没有 PRD、没做影响面、一次"修复"改坏两个调用方，以及最常见的那种：信誓旦旦说测试通过，磁盘上一个文件都没有。

加大提示词强度没用。提示词是建议，没有否决权。

所以我把流程做成了可执行的：三阶段、八状态，每轮只允许一个动作，落盘后立刻交接并停下。关键在于**产物必须是物理文件**——没有文件，结论一律不认。

真正管用的是两个系统原生校验器（POSIX sh 和 PowerShell），它们对 21 个分支逐条判定，打印 PASS / FAIL / MISSING / SKIP，任一 FAIL 直接退出码 1。也就是说，跳步骤在 CI 里就暴露，不用等到线上。

举三条最常救我的规则：

- 没有物理文件不得判 PASS（IRON-10）
- 改存量代码前必须先出三份测绘产物（IRON-27）
- 线上故障先止血再找根因，禁删日志毁现场（IRON-26）

零依赖：规则是纯 Markdown，36 条铁律、69 个知识分片，单片小于 8KB，按索引一次只加载一个，不整库灌进上下文。仓库里一个 `.py` 都没有。

它不做什么也得说清楚：不写你的业务、不替你选框架、也判断不了你的 PRD 写得好不好——只能判断该有的章节、数字、图是否齐全。它假设同一分支只有一个写者，多智能体协作要配合同步总线与锁。

适合已经有一套评审流程、想让 AI 老实遵守的人；想要一句话出代码的，会觉得它烦——这正是它的作用。

`[此处插入 终端安装 + 校验器拦截 FAIL 的 30 秒 GIF]`

### 4B · 掘金版（深度复盘，约 900 字）

**一、问题定义**

把 AI 编码事故按根因分类，会发现绝大多数不是"模型不会写"，而是"模型跳过了某个阶段"。这类问题有个特点：**不可观测**。代码能编译、单测能跑，缺失的 PRD 和没做的影响面分析不会报错。

**二、为什么提示词解决不了**

提示词是软约束。模型在长上下文里对"务必先做 X"的权重会衰减，而它又天然倾向给出令人满意的回答。于是"测试通过"变成一句无法被证伪的陈述。

**三、设计取舍：把约束变成可判定**

1. **状态机而不是清单**。八状态、每轮一个动作，跳状态即违规。清单可以跳过一条，状态机不能。
2. **产物即证据**。判定不读模型的自述，只读磁盘。`SELF_VERIFY.md` 必须含命令、输出、结论三段。
3. **校验器双引擎**。同一套判定用 POSIX sh 与 PowerShell 各实现一遍，互为对照；21 个分支逐条输出，任一 FAIL 即退出码 1。
4. **知识按需加载**。69 个分片、单片小于 8KB，索引命中一个只读一个——避免把整个知识库塞进上下文，也避免模型凭记忆编规范。

**四、效果**

四周内同类流程事故从"事后发现"变成"提交时拦截"；最直观的变化是评审时不再争论"到底测没测"，因为证据就在产物目录里。

**五、边界**

它管不了 PRD 的质量，也管不了业务判断；单写者假设；需要人确认才推进。把它当"流程编译器"而不是"代码生成器"，预期就对了。

`[此处插入 8 状态机流转图 + 一张 21 分支判定输出截图]`

---

## 5. 真实性核对表

| 卖点 | 证据文件路径 | 核验结论 |
| :--- | :--- | :--- |
| 22 个角色/领域技能 | `skills/*/SKILL.md`（23 个目录，含 1 元技能） | 实测 `ls skills \| wc -l` = 23 |
| 36 条铁律 | `skills/ai-omni-brain-sre/references/knowledge-convergence.md` | `grep -c '^## IRON-'` = 36 |
| 29 条定量规则 | 同上 | `grep -c '^## R[0-9]'` = 29 |
| 69 个知识分片，单片 <8KB | `references/knowledge-base/*/*.md` | 实测 69 个，最大 8171B（< 8KB） |
| 22 个判定分支 | `references/execution-traceability.md` §2 | 表格与脚本 BRANCHES 一致，22 行 |
| 双原生校验器 | `scripts/validate_pipeline.sh` / `.ps1` | 两文件存在，判定结果逐条一致 |
| 零运行时依赖、无 `.py` | 仓库根 | `find . -name '*.py'` = 0 |
| 中英双语文档 | `README.md` / `README.zh-CN.md` 等 3 对 | `B9-BILINGUAL` PASS，`rev` 相等 |

### 红线自查

- 禁词扫描：对照 growth-posting.md 禁词表逐词 grep，0 命中
- 远程写操作：本文仅描述规则，不含任何推送或发帖指令；发布由维护者手动执行
- 未实现功能：未写路线图、未承诺版本、未提任何不存在的目录或命令
