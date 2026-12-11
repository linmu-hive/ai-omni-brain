# 产品套件来源登记与保鲜（role-pm）

> 作用：本套件每个分片「从哪来、依据什么版本、何时复审、谁负责」。未登记的分片视为无来源臆造，CR 直接打回。默认复审周期 90 天。

## 一、登记表

| 分片 | 主题 | 蒸馏来源（主） | 依据版本 | 最近复审 | 下次复审 | 保管 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `SKILL.md` | 套件入口 | BMAD-METHOD 需求侧 + 本体系 FSM | 2026-11 快照 | 2026-12-11 | 2027-03-11 | role-pm |
| `references/discovery-wish.md` | 需求发现与六问 | BMAD-METHOD 需求发现 + 中后台交付实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `references/prd-spec.md` | PRD 与状态机 | BMAD PRD 模板 + 状态机建模实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `references/acceptance-ac.md` | 验收与出票 | BMAD 可判定断言 + 本体系 IRON-16/20 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `references/domain-admin.md` | 后台域模型 | RBAC 标准模型 + 国内中后台实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `references/handoff-pages.md` | 页面任务清单 | 本体系 IRON-32 + 中后台页面拆分 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |

## 二、更新规则

1. **差异更新**：只改受影响的条款，保留条款编号与锚点；禁整篇重写导致下游引用断链。
2. **改片必登记**：修改任一分片后同一提交内更新本表「最近复审」，并顺延「下次复审」90 天。
3. **超期处置**：超过「下次复审」未复审的分片，在 CR 中按「无依据」打回，禁止继续引用。
4. **来源可核**：新增条款必须能指到来源名称或用户原话；指不出即删。
5. **版本对齐**：方法论升级（如 BMAD 主版本变更）只同步受影响的问法与模板，不引入其代理编排体系。

## 三、与主库的关系

总库 `skills/ai-omni-brain-sre/references/knowledge-base/` 是**唯一事实源**且全量保留；总库登记表为 `knowledge-base/SOURCES.md`。本包是总库的**同步分发副本**，给产品/UI 人员使用：

- 本包 `references/` 共 17 片，逐字节来自总库 `product/`（9 片，其中 UI 设计规格 5 片置于 `references/ui-design/`）、`roles/`（2 片）、`common/`（6 片，含 `project-memory.md`），清单见 `packages/manifest.tsv`，摘要见 `packages/SYNC.md`。
- **禁手改副本**；改知识一律改总库分片 → 登记 manifest → `sh scripts/sync_packages.sh` → `--check` 零漂移。
- 本包自有条款编号 `PM-01…PM-12` 与 `UI-01…UI-12`，不复用主库 `R3` 编号但显式引用。
- 冲突时以主库铁律（IRON）优先，其次本包铁律，最后主库规则。
- 每次同步会在 `SYNC.md` 写入 52 条（两包合计）的 SHA256；超期未复审的分片在 CR 中按「无依据」打回。
- **项目记忆单独处理**：本包 `memory/DOMAINS.txt` = `core,product,ui-design`，运行态由 `scripts/pm_sync.sh` 走四步闭环（IRON-36 / R29），`scripts/check_memory.sh` 做域隔离；读 `references/project-memory.md`。
