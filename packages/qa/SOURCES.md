# 测试包来源登记与保鲜（qa suite）

> 作用：本包每个同步分片「从哪来、依据什么版本、何时复审、谁负责」；总库登记表为 `skills/ai-omni-brain-sre/references/knowledge-base/SOURCES.md`。未登记的分片视为无依据臆造，CR 直接打回。

## 一、蒸馏来源

| 领域 | 蒸馏来源（主） | 依据版本 | 最近复审 | 下次复审 | 保管 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 用例设计 | ISTQB 测试设计技术 + google/eng-practices | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| 质量门禁 | 本体系 IRON-16/18/19/20 + R10/R14 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| 缺陷与裁决 | 本体系 IRON-20 + 缺陷管理实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| 接口与多租户 | api-contract-http + ASVS 4.0.3 访问控制 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| 性能与安全 | Google Web Vitals + OWASP 测试指南 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| **UI 测试（Figma）** | Figma REST/Variables/Dev Mode MCP 概念 + 视觉回归实践 + WCAG 2.1 AA | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |

## 二、同步分片清单（19 片，均来自总库）

`references/`：`test-cases.md`、`qa-quality-gate.md`、`qa-defect-referee.md`、`test-api-data.md`、`test-perf-security.md`、`role-qa.md`、`role-ui.md`、`test-trust-and-referee.md`、`self-verify-and-accept.md`、`performance-budget.md`、`ui-spec-first.md`、`data-security-masking.md`、`api-contract-http.md`。

`references/ui-test/`（UI 测试专章 6 片）：`uitest-figma-baseline.md`、`uitest-visual-regression.md`、`uitest-acceptance-matrix.md`、`ui-states-a11y.md`、`ui-visual-system.md`、`figma-design-handoff.md`。

逐片来源路径与 SHA256 见 `packages/SYNC.md`；映射规则见 `packages/manifest.tsv`。

## 三、更新规则

1. **只改总库**：本包 `references/` 为逐字节副本，禁手改；改知识一律改总库分片 → 登记 manifest → `sh scripts/sync_packages.sh` → `--check` 零漂移。
2. **差异更新**：总库改片只改受影响条款，保留编号与锚点，禁整篇重写导致下游引用断链。
3. **改片必登记**：同一提交内更新总库 `SOURCES.md` 的「最近复审」并顺延 90 天。
4. **超期处置**：超过「下次复审」未复审的分片在 CR 中按「无依据」打回。
5. **Figma 版本**：Figma API 或 Dev Mode 行为变化时，复审 `uitest-figma-baseline.md` 的接入路径与端点，并同步设计侧 `figma-design-handoff.md`。

## 四、与主库的关系

总库全量保留并继续同步，本包是「给测试人员用」的第二份产物；产品/UI 人员用 `packages/product/`。冲突优先级：主库铁律（IRON）> 角色排他职责 > 本包 QA/UT 铁律 > 主库规则（R）。UI 测试结论不替代 `QA_REPORT.md` 的五维覆盖结论。

**项目记忆单独处理**：本包 `memory/DOMAINS.txt` = `core,qa,ui-test`，与产品包记忆域不互相读写；运行态由 `scripts/pm_sync.sh` 走四步闭环（IRON-36 / R29），`scripts/check_memory.sh` 做域隔离与预算。落 `QA_REPORT.md` / `UI_TEST_REPORT.md` 后须追加 `domain=qa` 或 `domain=ui-test` 的锚点（`qa-requirement-trace.md` 的 QA-18），协议见 `references/project-memory.md`。
