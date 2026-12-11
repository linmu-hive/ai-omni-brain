# 开源仓库门面：结构、README 与 About（IRON-28/29 · R21）

## 1. 判定：门面不合格的六个信号
1. 首屏 5 秒看不出「这是什么、解决谁的什么问题、怎么跑起来」。
2. README 无目录，超过 200 行仍靠滚动。
3. 无一张架构图，全靠文字描述分层。
4. 徽章是装饰（一堆 build/coverage 却都失效），或一个都没有。
5. About 一句话写成营销口号，Topics 少于 8 个或含自造词。
6. 文档与实际文件不符（写了不存在的目录/命令）。

## 2. 仓库结构（对外可读的最小集）
```
repo/
├── README.md            英文主文件（智能体与海外用户第一入口）
├── README.zh-CN.md      中文版（人读，结构必须与英文等价）
├── LICENSE
├── CHANGELOG.md         每版一行，按 SemVer 分节
├── CONTRIBUTING.md      怎么提 PR、代码风格、禁区
├── docs/                长文档（图、设计、FAQ）
├── examples/            可直接复制运行的样例
├── .github/
│   ├── ISSUE_TEMPLATE/{bug_report,feature_request}.md
│   └── workflows/ci.yml
└── src|skills/          实现本体
```
原则：**顶层不超过 10 个条目**；实现细节下沉到子目录；根目录只放"任何人都会点开"的文件。

## 3. README 十一节骨架（顺序固定）
| 节 | 内容 | 硬约束 |
| :--- | :--- | :--- |
| 标题 + 一句话 | 是什么 + 给谁 + 省什么 | ≤ 25 词，禁形容词堆砌 |
| 徽章行 | license / version / platform / PRs welcome | 只留**真实有效**的 4~6 枚 |
| 一句话价值 | 量化收益（"18 技能 / 27 铁律 / 0 依赖"） | 数字必须可从仓库核出 |
| 解决什么 | 痛点 → 本仓库做法的两列对照表 | 3~6 行，禁空话 |
| 架构图 | Mermaid 或 ASCII，一张讲清分层与数据流 | 必须有（IRON-22） |
| 快速开始 | 复制即用的 3 行命令 | 命令必须真跑通 |
| 目录结构 | 树形，带一行注释 | 与真实文件一致 |
| 核心机制 | 3~4 条 bullet，讲设计取舍 | 不贴长代码 |
| 用法示例 | 真实输入 → 真实输出 | 可复现 |
| 边界与不支持 | 明确不做什么 | 防误解，提升信任 |
| 许可与致谢 | LICENSE + 引用方式 | — |

## 4. 徽章（shields.io 静态优先）
- 格式：`![name](https://img.shields.io/badge/<label>-<message>-<color>)`，label/message 里空格写 `_`，`-` 写 `--`。
- 颜色语义：信息蓝 `informational`、通过绿 `brightgreen`、许可 `blue`、警告 `orange`，禁随机配色。
- 动态徽章（CI/覆盖率）必须有真实 workflow，否则一律用静态徽章——失效徽章比没有徽章更伤信任。

## 5. Mermaid 三条可用铁律
1. 节点文字含 `()` `[]` `:` `/` 一律用双引号包裹：`A["role-pm (PRD)"]`。
2. 一张图 ≤ 15 个节点，超过就拆成两张（总览 + 细节）。
3. 不用 `style`/`classDef` 上色（GitHub 深色模式下对比度不可控），靠形状与分组表达层级。

## 6. About 与 Topics
**About（<160 字符，一句到底）**
公式：`<类别名词> that <做什么> for <谁>, with <最强的一个机制>.`
反例：「革命性的 AI 开发框架，赋能每位开发者」。正例：「Role-based SDLC skills for AI coding agents: 8-state FSM, 27 iron rules, zero runtime deps.」

**Topics（8~12 个，全小写短横线，禁自造词）** 四层漏斗：
1. 生态大词：`ai-agents`、`developer-tools`、`codex`、`cursor`
2. 功能长尾：`code-review`、`prompt-engineering`、`agent-skills`
3. 架构痛点：`multi-agent`、`workflow-automation`、`sdlc`
4. 技术栈：`markdown`、`shell`、`powershell`（按仓库真实模块增减，无则删）
校验：每个标签都能在 GitHub Topics 页搜到 ≥10 个仓库，否则视为冷门，替换。

## 7. 常见失效模式
- 首屏放 logo 与愿景，不放安装命令 → 转化率低。
- 中英双文件不同步 → 读者按英文操作失败（IRON-28 强制配对）。
- 目录树手写后未更新 → 指向已删文件，直接失去可信度。
- 用 GIF 代替文字说明 → 无图环境下不可读，GIF 只能是补充。

## 8. 检查清单（8 项，全过才可提交）
□ 一句话说清是什么 □ 徽章真实有效 □ 有架构图 □ 命令可跑通 □ 目录树与真实结构一致 □ About <160 字符 □ Topics 8~12 且非自造 □ 中英双文件结构等价
