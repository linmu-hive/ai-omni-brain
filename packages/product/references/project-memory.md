# 项目记忆协议（IRON-36 / R29）

解决：模型每次接手项目都重读全库与全项目源码 → 上下文溢出；改 A 忘 B；用旧事实覆盖新事实。本协议把项目事实沉淀为**可分域快速查找**的记忆，用同步闭环禁锢模型：改东西必同步记忆，新会话按需加载，不整库注入。

## 一、来源与边界

| 项 | 内容 |
| :--- | :--- |
| 依据 | IRON-24 / R17（跨智能体记忆同步）、R24（两级索引）、IRON-10（可追溯）、IRON-17（产物不进项目根）、IRON-34（可执行表达） |
| 与 `cross-agent-memory.md` 的分工 | 那份管**流程态**（谁在写、Seq、锁、会话交接）；本片管**知识态**（项目是什么、改过什么、下次读哪几行） |
| 序号源 | **复用 `SYNC_BUS.Seq`，不立第二序号源**；CHANGELOG 的 `seq` 取自总线，禁止本地另起计数 |
| 运行态落盘 | `~/.ai-omni-brain/memory/projects/<hash8>/`，不进业务项目根（IRON-17） |
| 协议与脚本落盘 | 随技能分发；两份专用包各自带 `memory/` 域镜像与 `scripts/check_memory.sh` |

## 二、五类文件（固定名，缺一即 `MEMORY_DRIFT`）

```
~/.ai-omni-brain/memory/projects/<hash8>/
├── PROJECT_MEMORY.md        入口索引：7 字段档案 + 域目录 + 最近 5 条变更 + 加载预算
├── CHANGELOG.md             追加式变更流，一行一事实，禁改历史行
├── INDEX.tsv                bigram 键表：key<TAB>domain<TAB>path:起行-止行<TAB>seq
├── META.tsv                 Seq / Updated_At / Fingerprint / Domain_Count 四行
└── domains/<域>.md          分域记忆，单片 ≤ 8KB，锚点只增不改
```

域名**封闭枚举 6 个**：`core`（架构/技术选型/全局约定）、`product`（需求/AC/页面清单）、`qa`（用例/结果/缺陷）、`ui-design`（页面规格/视觉 token）、`ui-test`（Figma 基线/视觉回归）、`ops`（部署/环境/配额）。新增域须改本片并同步两份包的 `DOMAINS.txt`，禁临时造域。

**分域镜像（测试与产品单独处理）**：

| 包 | 允许域（写入 `memory/DOMAINS.txt`） | 禁止 |
| :--- | :--- | :--- |
| `packages/product/` | `core,product,ui-design` | 读或写 `qa` / `ui-test` / `ops` |
| `packages/qa/` | `core,qa,ui-test` | 读或写 `product` / `ui-design` / `ops` |
| 总库 `ai-omni-brain-sre` | 全部 6 域 | 无 |

## 三、决策表（改前先判）

| 情形 | 判定 | 动作 |
| :--- | :--- | :--- |
| 新会话/新任务接手项目 | 必须加载 | 读 `PROJECT_MEMORY.md`（≤ 8KB）→ `pm_query.sh` 命中 ≤ 3 域片 → 只读命中行区间 |
| 写了任何受管文件 | 必须同步 | 走第四节四步闭环，缺一步本轮写入作废 |
| 只提问不改文件 | `READ_ONLY` | 可跳过 CHANGELOG 追加，仍须读入口与命中片 |
| 命中 ≥ 4 域片 | 预算超限 | 收窄关键词重查，仍超限写 `Blocking_Issues`，禁整库注入 |
| `pm_sync.sh --check` 报漂移 | `MEMORY_DRIFT` | 先补同步再继续，禁带漂移改文件 |
| 事实被推翻 | `SUPERSEDE` | 追加一行 `supersedes=<旧 seq>`，禁删旧行（IRON-10） |
| 域名不在 6 个枚举内 | 非法域 | 停止并登记 `Blocking_Issues` |

## 四、条款（IRON-36 / R29）

**IRON-36 项目记忆禁锢**：模型每次改东西必须同步记忆。四步闭环，缺一即 `MEMORY_DRIFT`、本轮写入作废并回滚：

1. 追加 `CHANGELOG.md` 一行，六字段固定：`seq=<n> domain=<域> file=<相对路径> fact=<结论> evidence=<锚点> supersedes=<seq|NONE>`。
2. 更新对应 `domains/<域>.md`（追加锚点条目，禁改历史行），锚点写在 `## 变更锚点` 下且与 `evidence` 同名。
3. 重建 `INDEX.tsv`（从 6 个域片提取中文 bigram + 英文词，物理有序，同一键对同一域片只计最高 seq）。
4. 更新 `META.tsv`：`Seq` 取 `SYNC_BUS.Seq` 新值、`Updated_At` 取当前秒、`Fingerprint` 取受管文件 SHA256 汇总前 16 位、`Domain_Count` 取实际域片数。

同时：新会话**禁**把 `knowledge-base/` 全量或项目全量源码塞进上下文；跨会话**禁**凭记忆写事实，必须 `pm_query.sh` 命中后引用 `路径:起行-止行`；运行态记忆**禁**写入业务项目根（IRON-17）。

**R29 记忆加载预算（逐条可机检）**：

| 编号 | 项 | 阈值 |
| :--- | :--- | :--- |
| R29-1 | `PROJECT_MEMORY.md` 入口 | ≤ 8KB |
| R29-2 | 单次加载域片数 | ≤ 3 |
| R29-3 | 单个域片 | ≤ 8KB |
| R29-4 | 单次注入总量 | ≤ 24KB |
| R29-5 | `pm_query.sh` 输出 | 必含 `路径:起行-止行`，禁返回全文 |
| R29-6 | Seq 一致性 | `CHANGELOG` 末行 = `INDEX` 最大 seq = `META.Seq` |
| R29-7 | 域片锚点 | 只增不改，`#<锚点>` 唯一 |
| R29-8 | CHANGELOG | 追加式，行数单调不减，禁删改历史行 |
| R29-9 | 凭据 | 禁写令牌/密钥/隐私正文，只写结论与证据路径（IRON-25 / R17-5） |
| R29-10 | 包域隔离 | 包 `memory/DOMAINS.txt` 与 `memory/domains/` 实际文件集合必须一致 |

## 五、模板

`PROJECT_MEMORY.md`（≤ 12 行有效内容）：

```markdown
# Project Memory <hash8>
- **Project**: <名称> | **Mode**: <0-TO-1|INCREMENTAL> | **Stack**: <封闭枚举值>
- **Hash8**: `a1b2c3d4` | **Seq**: `42` | **Updated_At**: `1765500000`
- **Domains**: `core,product,ui-design,qa,ui-test,ops`
- **Entry**: <入口文件相对路径> | **Contract**: <契约文件相对路径>
- **Conventions**: 枚举/ DTO / GET+POST / 逻辑删除（逐条可判定，禁「尽量」）
- **Recent**: seq=42 domain=qa fact=用例矩阵补齐；seq=41 domain=core fact=选 MySQL8
- **Load_Budget**: 入口 8KB / 域片 3 × 8KB / 总量 24KB
```

`domains/<域>.md` 结构固定三段：`## 事实`（键值对，每条带 `#<锚点>`）、`## 决策`（编号 + 依据 + 结论）、`## 变更锚点`（追加式，与 CHANGELOG 的 `evidence` 同名）。

`CHANGELOG.md` 一行示例：

```text
seq=43 domain=product file=src/order/service.ts fact=订单查询改走主键索引 evidence=ANCH-0043 supersedes=NONE
```

## 六、验收（B9-MEMORY）

| 检查 | 通过条件 |
| :--- | :--- |
| 五类文件齐全 | 缺任一判 `MEMORY_DRIFT` |
| 四步闭环 | `sh scripts/pm_sync.sh --check <MEM_DIR>` 返回 `MEMORY_OK` |
| 指纹比对 | 受管文件 SHA256 汇总前 16 位 = `META.Fingerprint` |
| 预算 | R29-1~4 全部达标，超限判 `MEMORY_BUDGET_FAIL` |
| 域隔离 | `sh packages/<pkg>/scripts/check_memory.sh <MEM_DIR>` 返回 `DOMAIN_OK` |
| 查询 | `sh scripts/pm_query.sh <MEM_DIR> "关键词" -n 3` 返回 ≤ 3 条行区间 |
| 包同步 | `sh scripts/sync_packages.sh --check` 返回 `SYNC_OK` |

校验器横切 `B9-MEMORY`：存在 `META.tsv` 却无 `CHANGELOG.md`、或 `Seq` 不一致、或包内出现禁止域文件，均判 FAIL。

## 七、铁律引用

IRON-10（可追溯）、IRON-13（提交授权）、IRON-17（产物落盘）、IRON-24（唯一序号源）、IRON-25（凭据零落库）、IRON-31（跨系统输出零乱码）、IRON-34（可执行表达）、IRON-36（本片主条款）；R17（shard 六字段）、R24（两级索引）、R29（本片预算）、R28（视觉基线）。总纲全文见 `../knowledge-convergence.md`。
