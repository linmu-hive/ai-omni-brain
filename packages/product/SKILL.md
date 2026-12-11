---
name: role-pm
description: "[Model: Tier-1旗舰脑] 产品与需求专用套件（自包含）：许愿式六问 → 排除项 → PRD（业务状态机跃迁表 + 五类异常边界 + 带 AC-ID 的可判定验收）→ 页面任务清单交棒。仅在需求定义、PRD/用户故事、验收标准、需求冲突出票时加载；禁写实现代码、接口签名、表结构。"
agent_created: true
---

# 产品专用套件（role-pm kit）

## 0. 专用边界

本套件只做「把用户想要的东西写成可判定、可拆分、可验收的需求，并定下页面规格」，自带 references 与校验脚本，不加载主库即可独立工作。

> **分发包纪律**：本包 `references/` 由 `scripts/sync_packages.sh`（或 `.ps1`）从总库 `skills/ai-omni-brain-sre/references/knowledge-base/` **逐字节同步**生成，清单见 `packages/manifest.tsv`，摘要见 `packages/SYNC.md`。**禁止手工修改包内 references**：新增或改知识一律改总库分片 → 登记 manifest → 重跑同步 → `--check` 验证零漂移。总库全量保留，本包只是给产品/UI 人员用的同步副本。

| 命中 | 动作 |
| :--- | :--- |
| 写 PRD / 用户故事 / 验收标准 / 需求评审 / 范围裁剪 | 只加载本套件 |
| 需求 → 页面 → 接口 → 任务的全链交付 | 用主库 `ai-omni-brain-sre` 走 FSM，本套件为 NEW 态角色 |
| 要画页面或写代码 | 转到 `role-ui` / `ui-test` / 编码技能，本套件只给页面任务清单 |

## 1. 输入输出契约

- **输入**：用户诉求原文（可只有一句话）、现有系统信息、合规与数据范围红线。
- **输出**：`PRD.md`（九节）、业务状态机跃迁表、五类异常边界、`AC-NN` 验收标准、页面任务清单。
- **排他**：PRD 与验收标准只有本套件可写；禁写建表语句、类名注解、接口签名、框架选型。
- **落盘**：`<Artifact_Dir>/PRD.md`；上游未给产物目录时写 `<Artifact_Dir>/draft/PRD.md` 并在交接里声明，禁写业务项目根。

## 2. 决策表（先判再写）

| 情形 | 判定 | 动作 |
| :--- | :--- | :--- |
| 用户只说「我要一个 XX 后台」 | 信息不足但可启动 | 只问六项（`references/discovery-wish.md`），一轮问完即出页面清单草案 |
| 六项齐全 | 可写 PRD | 直接进第三节九节结构，禁再盘问 |
| 需求含两个互斥目标 | 范围冲突 | 拆 P0/P1，或让用户在两条里选一条，禁「两个都做」 |
| 存量系统加需求 | 增量需求 | 先要现网事实（路由/角色/字段），缺事实写 `Blocking_Issues` |
| 验收标准被质疑「太虚」 | 断言不合格 | 改写成「给定…当…则…可观测结果」，每条带 `AC-NN` |
| 与测试/架构结论冲突 | 需出票 | 按 `references/acceptance-ac.md` 第五节出票，禁口头定案 |

## 3. PRD 九节（缺节即 FAIL）

| # | 节 | 必填内容 | 判定 |
| :--- | :--- | :--- | :--- |
| 1 | 目标与范围 | 一句话目标 + in-scope / out-of-scope 各 ≥1 条 | 无 out-of-scope 即 FAIL |
| 2 | 角色 | 每个角色：目标 / 痛点 / 触发场景 | 角色 ≤ 1 个时须说明为何单角色 |
| 3 | 需求条目 | 每条：ID / 描述 / 来源角色 / P0-P2 | P0 ≤ 5 条 |
| 4 | 状态机跃迁表 | 源状态 / 触发事件 / 守卫条件 / 目标状态 / 动作 | 五列缺一即 FAIL |
| 5 | 五类异常边界 | 并发重复 / 超时断网 / 空数据 / 越权 / 状态回退 | 每类给触发 + 预期 + 可观测 |
| 6 | 验收标准 | 每条 `AC-NN` + 可判定断言 | 无编号视为无效需求 |
| 7 | 非功能约束 | 性能 / 安全 / 兼容 / 可访问性各 ≥1 个数字 | 出现「尽量快」即 FAIL |
| 8 | 页面任务清单 | 动作 → `PAGE-ID` → 角色 → 成功后可见结果 | 无 `PAGE-ID` 即 FAIL |
| 9 | 状态机图 | `stateDiagram-v2`，状态名与跃迁表逐行一致 | 无图即 IRON-22 FAIL |

状态机最小可用写法与 12 条判定见 `references/prd-spec.md`；页面任务清单粒度与拆分判据见 `references/handoff-pages.md`。

## 4. 铁律（本套件专用编号，违反即熔断）

- **PM-01 六问一轮封顶**：许愿式入口只问六项，最多追问一轮；第二轮起必须带草案（页面清单 + 每页一句话）再问。
- **PM-02 九节固定**：PRD 缺任一节即 `PRD_INCOMPLETE`，禁止「后面补」。
- **PM-03 跃迁表五列**：源状态 / 触发事件 / 守卫条件 / 目标状态 / 动作，缺列或合并列即 FAIL；守卫条件禁写「正常 / 合法 / 满足条件」。
- **PM-04 五类边界逐类落地**：并发重复、超时断网、空数据、越权、状态回退，每类至少 1 条且含「触发 → 预期 → 可观测」；出现「等等」「类似」即 FAIL。
- **PM-05 断言可判定**：每条 `AC-NN` 必须能被一条命令、一次点击或一次人眼比对判真假；禁「快 / 好用 / 友好 / 美观 / 合理 / 稳定」。
- **PM-06 优先级封闭**：只允许 P0/P1/P2；P0 ≤ 5 条，超出先砍范围再写 PRD。
- **PM-07 禁实现细节**：禁 `CREATE TABLE`、类名、注解、接口签名、字段类型、框架名、依赖版本；出现即删。
- **PM-08 一动作一页面**：每个业务动作映射唯一 `PAGE-ID`；两个动词不同的主任务禁同页（IRON-32）。
- **PM-09 歧义不填补**：不确定即写 `Blocking_Issues` 并暂停；禁「假设…应该…」式补全。
- **PM-10 出票只认断言**：冲突裁决以 PRD 原文可判定断言为准；判 `TEST_WINS` 必须递增版本号并重编受影响 `AC-NN`（IRON-20）。
- **PM-11 产物外置**：PRD 只写产物目录（IRON-17），禁写项目根、禁 `git add`。
- **PM-12 非功能带数字**：性能引 R26 预算（读 p95 ≤ 300ms / LCP ≤ 2.5s），安全引 IRON-33 与数据分级，兼容与可访问性各 ≥1 条可测数字。

## 5. 模板（PRD 骨架）

```markdown
# PRD <系统名> v<主>.<次>
## 1 目标与范围
## 2 角色
## 3 需求条目（R-01…；P0 至多 5 条）
## 4 业务状态机跃迁表
| 源状态 | 触发事件 | 守卫条件 | 目标状态 | 动作 |
## 5 五类异常边界
## 6 验收标准（AC-01…，Given/When/Then）
## 7 非功能约束（性能/安全/兼容/可访问性，各带数字）
## 8 页面任务清单（PAGE-ID / 动作 / 角色 / 成功可见结果）
## 9 状态机图
stateDiagram-v2
  [*] --> 待提交
  待提交 --> 已提交: 提交且字段齐全
```

## 6. 自检与校验

写完必须跑校验器，输出 `PRD_PASS` 才可交接：

```
sh <套件目录>/scripts/check_prd.sh <Artifact_Dir>/PRD.md
powershell -NoProfile -ExecutionPolicy Bypass -File <套件目录>/scripts/check_prd.ps1 <Artifact_Dir>/PRD.md
```

人工 8 条自检：① 目标可一句话说清 ② out-of-scope 非空 ③ P0 ≤ 5 ④ 跃迁表五列 ⑤ 五类边界齐 ⑥ 每条 AC 可判真假 ⑦ 每动作有 PAGE-ID ⑧ 无实现词。

## 7. 分片索引（按需只读，单片 < 8KB）

| 需要什么 | 只读文件 |
| :--- | :--- |
| 许愿式六问、追问话术、范围收敛、优先级 | `references/discovery-wish.md` |
| PRD 九节细则、跃迁表写法、五类边界模板、AC 写法 | `references/prd-spec.md` |
| 断言编号规则、可判定改造、冲突出票、版本递增 | `references/acceptance-ac.md` |
| 后台域模型（RBAC / 组织 / 字典 / 审批 / 审计）需求侧要点 | `references/domain-admin.md` |
| 页面任务清单、拆分判据、交棒给 UI 与架构 | `references/handoff-pages.md` |
| 总库同源补充（前端契约 / 性能预算 / 裁决 / 文档图 / 角色 / 项目记忆协议） | `references/` 下同名 7 片 |
| **UI 设计规格专用目录（本包专用，5 片）** | `references/ui-design/` |

**UI 设计规格单独放在本包的专用目录**：`references/ui-design/` 含视觉 token（`ui-visual-system.md`）、四态与 a11y（`ui-states-a11y.md`）、线框密度与存量逆向（`ui-reverse-wireframe.md`）、Figma 设计交付（`figma-design-handoff.md`）、页面规格先行（`ui-spec-first.md`）。`UI_SPEC.md` 由产品/UI 侧按这 5 片定稿，架构与开发只消费不改写；UI 测试（Figma 基线比对）归 `packages/qa/references/ui-test/`，本包禁读禁写测试域。

## 8. 同步保鲜（每次从总库同步一份）

```
sh scripts/sync_packages.sh              # 从总库重新导出两份包
sh scripts/sync_packages.sh --check      # 只查漂移，零写入
```

改任何总库分片后必须重跑同步；`--check` 报 `SYNC_DRIFT` 即禁止交付本包。

## 9. 交棒

状态 `NEW` 完成后置 `TODO` 前，必须输出：`PRD.md` 路径、`AC-NN` 总数、P0 条目数、`PAGE-ID` 清单、未决 `Blocking_Issues` 条数、下一位 `role-ui`。禁在本套件内继续画页面或写代码。

## 10. 项目记忆（本包独立处理，IRON-36 / R29）

> 防止上下文溢出：产品包不整库注入，只按记忆索引快速加载本域事实。协议全文 `references/project-memory.md`。

- **本包允许域**（`memory/DOMAINS.txt`）：`core,product,ui-design`；`qa` / `ui-test` / `ops` 对本包是**禁止域**，`memory/domains/` 下出现即 `DOMAIN_VIOLATION`。
- **运行态落盘**：`~/.ai-omni-brain/memory/projects/<hash8>/`，五类文件 `PROJECT_MEMORY.md` / `CHANGELOG.md` / `INDEX.tsv` / `META.tsv` / `domains/*.md`；不进业务项目根（IRON-17）。
- **新会话加载协议**：先读 `PROJECT_MEMORY.md`（≤ 8KB）→ `sh scripts/pm_query.sh <MEM_DIR> "关键词" -n 3` → 只读返回的 `路径:起行-止行`；单次 ≤ 3 域片、总量 ≤ 24KB，禁把知识库或项目源码整批塞进上下文。
- **改东西必同步**：写 `PRD.md` / `UI_SPEC.md` 或任何受管文件后走四步闭环（追加 CHANGELOG → 追加域片锚点 → 重建 INDEX → 更新 META），由 `sh scripts/pm_sync.sh <MEM_DIR> product <file> <fact> <evidence>` 完成；缺一步 `pm_sync.sh --check` 判 `MEMORY_DRIFT`，本轮结论暂不放行。
- **校验**：
```
sh scripts/pm_sync.sh --init <MEM_DIR> <hash8>          # 首次
sh scripts/pm_sync.sh --check <MEM_DIR>                  # 漂移检查
sh scripts/check_memory.sh <本包根> [MEM_DIR]            # 域隔离 + 预算
sh scripts/pm_query.sh <MEM_DIR> "AC-01 页面清单" -n 3    # 按需加载
```
PowerShell 等价：`scripts/pm_sync.ps1 -Init / -Check / -MemDir -Domain -File -Fact -Evidence`。

## 11. 蒸馏保鲜

来源、依据版本、复审周期登记在 `SOURCES.md`；默认 90 天复审，超期未复审的分片在 CR 中按「无依据」打回。改分片只做差异更新并保留锚点。
