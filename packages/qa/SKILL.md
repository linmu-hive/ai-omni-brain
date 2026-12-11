---
name: qa-suite
description: "[Model: Tier-2逻辑盾] 测试专用分发包（由总库同步）：测试用例设计、五维 100% 覆盖、缺陷四分类与二次复跑、接口/数据/性能/安全测试，以及 UI 测试专章（Figma 基线、视觉回归阈值、a11y 与跨浏览器）。给测试人员使用；禁改业务代码、禁改总库分片。"
agent_created: true
---

# 测试专用包（qa suite，含 UI 测试专章）

## 0. 专用边界与同步纪律

- **用途**：给测试/质量人员用的独立分发包；含两部分：`references/` 常规测试知识、`references/ui-test/` **UI 测试专章（Figma 兼容）**。
- **事实源**：总库 `skills/ai-omni-brain-sre/references/knowledge-base/` 全量保留；本包 `references/` 由 `scripts/sync_packages.sh`（或 `.ps1`）从总库**逐字节同步**生成，清单 `packages/manifest.tsv`，摘要 `packages/SYNC.md`。
- **禁手改**：包内 references 禁手工修改；新增/改知识一律改总库分片 → 登记 manifest → 重跑同步 → `--check` 零漂移。
- **分工**：产品与 UI 规格在 `packages/product/`；本包只消费 `UI_SPEC.md` / `UI_TEST_BASELINE.md`，不改设计稿、不改前端代码、不改 PRD。

## 1. 输入输出契约

| 项 | 内容 |
| :--- | :--- |
| 输入 | `PRD.md`（AC）、`ARCH_CONTRACT.md`（接口清单）、`UI_SPEC.md`（四态/页面契约）、`SELF_VERIFY.md`、`ARCH_ACCEPT.md`、`UI_TEST_BASELINE.md` |
| 输出 | `QA_REPORT.md`、`UI_TEST_REPORT.md`、`REFEREE.md`（冲突时）、缺陷清单 |
| 落盘 | `<Artifact_Dir>/`，禁写业务项目根（IRON-17） |
| 排他 | 验收报告与放行权归本包；缺陷修复由开发技能执行 |

## 2. 决策表（先判再动）

| 情形 | 判定 | 动作 |
| :--- | :--- | :--- |
| `IN_QA` + CR 100% + 自验 VERIFY_PASS + 架构 ACCEPT | 可验收 | 三层测试 → `QA_REPORT.md` |
| 任一门禁缺 | 禁入 | 停止报错，回 `TODO`，禁预跑 |
| 有 Figma 基线三件套（file key/version/node-id + 导出图 + token 表） | `VISUAL_REGRESSION` | 走 UI 测试专章，可判 `UI_TEST_PASS` |
| 三件套不全 | `BLOCKED_NO_BASELINE` | 只记人工走查，禁判 PASS |
| 缺陷二次复跑不一致 | `UNSTABLE` | 定位波动源，禁打回 |
| 与产品/架构结论冲突 | 裁决 | 中止打回 → `REFEREE.md` 五节 → `Notify: pm,arch,dev` |
| `QA_REJECTED` 修复完成 | 强制回路 | 重回 `IN_CR` 重走 CR，禁直通 `IN_QA` |

## 3. 常规测试五步

1. **取基准**：PRD 的 `AC-xx`、`ARCH_CONTRACT.md` 接口清单、状态机跃迁表、`UI_SPEC.md` 四态文案。
2. **设用例**：按 `test-cases.md` 七方法选模板，写 `TC-<模块>-<序号>`，P0/P1/P2 分级，R10 七列矩阵。
3. **跑三层**：核心正向 → 五类边界 → 存量回归（增量必查性能与 N+1）。
4. **核五维**：AC / 接口 / 状态迁移 / 边界 / UI 四态，逐维给分子分母，报告写 `覆盖率: 100%`。
5. **出结论**：`QA_REPORT.md` 七节 + 图；放行 `DONE` 或打回 `QA_REJECTED`。

**针对需求写用例、按用例出结果**走 `references/qa-requirement-trace.md`（QA-14~QA-18）：四项输入缺一 `BLOCKED_NO_SPEC`，逐条建 `AC-NN → TC-` 追踪矩阵，`孤儿 AC = 0` 且 `孤儿 TC = 0`，报告第二节的 6 个统计数字与矩阵逐项相等，落盘后写 `domain=qa` 记忆锚点。

## 4. UI 测试专章（Figma 兼容，UT-01~UT-12）

> 分片在 `references/ui-test/`，与本包同批同步：**UI 测试 skill 与测试包放一起**，不另立第三套。

| 步骤 | 规则 | 分片 |
| :--- | :--- | :--- |
| 1 定基线 | file key + `version` + 每 `PAGE-ID` 的 `node-id`；导出 PNG；token 同名同值表；缺一 `BLOCKED_NO_BASELINE` | `ui-test/uitest-figma-baseline.md` |
| 2 锁版本 | 基线锁 version，设计变更须出变更单；**禁以现状截图为新基线** | 同上 |
| 3 比视觉 | 10 项阈值（全页像素 ≤0.10%、单区块 ≤0.30%、偏移 ≤1px、ΔE2000 ≤2.0、字体四值精确匹配…） | `ui-test/uitest-visual-regression.md` |
| 4 控环境 | PNG 无损、@1x/@2x 一致、关动画、固定字体/时区/数据、动态区遮罩 < 20% | 同上 |
| 5 走矩阵 | 每 `PAGE-ID` ≥10 项维度判定；a11y 七项；375/768/1440/1920 断点矩阵 | `ui-test/uitest-acceptance-matrix.md` |
| 6 出报告 | `UI_TEST_REPORT.md` 六节 + 图，结论五值：`UI_TEST_PASS` / `UI_TEST_FAIL` / `UI_TEST_PARTIAL` / `BLOCKED_NO_BASELINE` / `UNSTABLE` | 同上 |

凭据：Figma 令牌只允许环境变量或系统密钥库（IRON-25），报告/日志/配置禁出现 `figd_` / `Bearer ` 值；接入可走 REST、Dev Mode MCP，或设计侧离线导出 `figma-export/` + `manifest.csv`。

## 5. 铁律（本包专用编号，违反即熔断）

- **QA-01 双门禁**：`SELF_VERIFY=VERIFY_PASS` 且 `ARCH_ACCEPT=ACCEPT` 且 CR 100% 才启动。
- **QA-02 五维 100%**：AC / 接口 / 状态迁移 / 五类边界 / UI 四态，报告写 `覆盖率: 100%` 与分子分母。
- **QA-03 R10 七列**：用例矩阵七列齐全，判定只允许 PASS/FAIL/UNSTABLE/未执行。
- **QA-04 缺陷格式**：`[复现步骤->预期vs实际]`，禁「偶现/疑似/大概」。
- **QA-05 放行结论**：`DONE` 或 `QA_REJECTED`，附文件路径与命中证据（IRON-10）。
- **QA-06 四分类**：`CODE_DEFECT` / `SPEC_DEFECT` / `TEST_DEFECT` / `ENV_DEFECT` 未分类禁登记。
- **QA-07 二次复跑**：两次之间改变 ≥1 项条件，只跑一次的单作废；`UNSTABLE` 禁打回。
- **QA-08 冲突裁决**：落 `REFEREE.md` 五节 + 三方签署 + `Notify: pm,arch,dev`。
- **QA-09 幂等并发**：2/10/50 三档重复提交与超时重试必须有实测证据。
- **QA-10 数据六项**：逻辑删除、唯一索引、分页、脱敏、审计、导出逐项有结论。
- **QA-11 多租户 8 格**：跨租户越权矩阵逐格有结果，`tenant_id` 只取令牌（IRON-33）。
- **QA-12 性能证据**：十一项预算各附压测/监控/基准脚本三选一证据，禁「已优化」。
- **QA-13 安全矩阵**：注入/越权/认证/脱敏/凭据/前端/会话/审计 8 类逐类有结果，凭据扫描 0 命中。
- **UT-01 基线唯一**：无 Figma 版本化基线禁判视觉 PASS（IRON-35）；`UI_TEST_REPORT.md` 与 `QA_REPORT.md` 不互相替代。
- **UT-02 不动设计**：测试禁改 Figma、禁改业务代码、禁以现状为基线；引入视觉工具先问开发者。

## 6. 模板速查

```text
QA_REPORT.md 七节：用例矩阵 | 覆盖率统计 | 边界与回归 | UI 四态证据 | 规范与注释核查 | 缺陷与误报 | 放行结论
UI_TEST_REPORT.md 六节：模式与基线 | 验收维度矩阵 | 视觉回归实测 | a11y 与跨浏览器 | 缺陷清单 | 结论
REFEREE.md 五节：争议点 | 证据清单 | 优先级判定 | 裁决结论 | 三方签署
```

## 7. 自检与校验

```
sh packages/qa/scripts/check_qa_report.sh <QA_REPORT.md>
sh packages/qa/scripts/check_ui_baseline.sh <UI_TEST_BASELINE.md 或 UI_TEST_REPORT.md>
sh scripts/sync_packages.sh --check
sh scripts/pm_sync.sh --check <MEM_DIR>
sh packages/qa/scripts/check_memory.sh <本包根> <MEM_DIR>
```

PowerShell 等价：`check_qa_report.ps1` / `check_ui_baseline.ps1` / `sync_packages.ps1 -Check` / `pm_sync.ps1 -Check`。夹具：`sh packages/qa/scripts/selftest_qa.sh`、`sh scripts/selftest_memory.sh`。

## 8. 分片索引（只读命中片，单片 < 8KB）

| 需要什么 | 只读文件 |
| :--- | :--- |
| 用例七方法、九场景模板、P0/P1/P2 | `references/test-cases.md` |
| 双门禁、三层、五维、报告七节、放行打回 | `references/qa-quality-gate.md` |
| 四分类、二次复跑、三方裁决 | `references/qa-defect-referee.md` |
| 接口/幂等/数据/多租户 8 格越权 | `references/test-api-data.md` |
| 十一项性能预算与安全矩阵 | `references/test-perf-security.md` |
| **需求→用例→结果追踪专章**（QA-14~QA-18、六统计数字、孤儿判定） | `references/qa-requirement-trace.md` |
| **UI 测试专章（6 片，Figma 兼容，本包专用）** | `references/ui-test/`（基线 / 视觉回归 / 验收矩阵 / 四态判据 / 视觉 token / Figma 交付规格） |
| 项目记忆协议（IRON-36 / R29） | `references/project-memory.md` |
| 总库同源补充 | `references/` 下 `role-qa.md`、`role-ui.md`、`test-trust-and-referee.md`、`self-verify-and-accept.md`、`performance-budget.md`、`ui-spec-first.md`、`data-security-masking.md`、`api-contract-http.md` |

## 9. 项目记忆（本包独立处理，IRON-36 / R29）

> 防止上下文溢出：测试包不整库注入，只按记忆索引加载本域事实。协议全文 `references/project-memory.md`。

- **本包允许域**（`memory/DOMAINS.txt`）：`core,qa,ui-test`；`product` / `ui-design` / `ops` 对本包是**禁止域**，`memory/domains/` 下出现即 `DOMAIN_VIOLATION`。产品与测试**各自单独处理**，记忆不互相串。
- **运行态落盘**：`~/.ai-omni-brain/memory/projects/<hash8>/`，五类文件齐全；不进业务项目根（IRON-17）。
- **新会话加载协议**：先读 `PROJECT_MEMORY.md`（≤ 8KB）→ `sh scripts/pm_query.sh <MEM_DIR> "关键词" -n 3` → 只读 `路径:起行-止行`；单次 ≤ 3 域片、总量 ≤ 24KB。
- **改东西必同步**：落 `QA_REPORT.md` / `UI_TEST_REPORT.md` 后走四步闭环，写入 `domain=qa` 或 `domain=ui-test` 的锚点（QA-18）：
```
sh scripts/pm_sync.sh <MEM_DIR> qa QA_REPORT.md 六统计数字已入域 ANCH-<seq>
sh scripts/pm_sync.sh --check <MEM_DIR>
sh scripts/check_memory.sh <本包根> <MEM_DIR>
```
未同步判 `MEMORY_DRIFT`，报告结论暂不放行。PowerShell 等价：`scripts/pm_sync.ps1`。

## 10. 保鲜

来源、依据版本与 90 天复审周期见 `SOURCES.md` 与总库 `knowledge-base/SOURCES.md`；改片只做差异更新保留锚点，改完必重跑同步与 `--check`。
