# 角色知识来源登记与保鲜（SOURCES）

> 作用：每个角色/主题分片"从哪来、什么时候复审、谁负责"。新增或修改分片必须同步本表；未登记的分片视为**无来源臆造**，CR 直接打回（见 `common/skill-authoring.md` 第八节）。

## 一、登记表

| 分片 | 主题 | 蒸馏来源（主） | 依据版本 | 最近复审 | 下次复审 | 保管 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `roles/role-pm.md` | 需求与 PRD | BMAD-METHOD PRD 模板 + 国内后台需求实践 | v4 方法论 | 2026-12-11 | 2027-03-11 | role-pm |
| `roles/role-ui.md` | UI/UX | ui-ux-pro-max-skill、shadcn/ui | 2026-11 快照 | 2026-12-11 | 2027-03-11 | role-ui |
| `roles/role-arch-0to1.md` | 从零架构 | 阿里技术手册 + Spring 生态 + OWASP | 嵩山版 | 2026-12-11 | 2027-03-11 | role-arch-0to1 |
| `roles/role-admin-system-0to1.md` | 通用后台骨架 | 国内 RBAC 后台实践（RuoYi 类结构） | 2026 版 | 2026-12-11 | 2027-03-11 | role-arch-0to1 |
| `roles/role-admin-multi-tenant.md` | 多租户 SaaS | SaaS 多租户架构实践 + OWASP ASVS 访问控制 | ASVS 4.0.3 | 2026-12-11 | 2027-03-11 | role-arch-0to1 |
| `roles/role-guard-inc.md` | 增量守护 | 存量改造实践 + 本体系事故复盘 | 内部 | 2026-12-11 | 2027-03-11 | role-guard-inc |
| `roles/role-recon.md` | 存量测绘 | 遗留系统认知方法论 | 内部 | 2026-12-11 | 2027-03-11 | role-recon |
| `roles/role-debug.md` | 排障与分析 | SRE 排障方法 + 本体系事故复盘 | 内部 | 2026-12-11 | 2027-03-11 | role-debug |
| `roles/role-qa.md` | 测试验收 | 测试分层与用例设计实践 | 内部 | 2026-12-11 | 2027-03-11 | role-qa |
| `roles/00-tech-lead.md` | 拆分与 CR | WBS + 代码评审实践 | 内部 | 2026-12-11 | 2027-03-11 | 00-tech-lead |
| `stacks/java-alibaba-p3c.md` | Java 规约 | 阿里巴巴 Java 开发手册 | 嵩山版 | 2026-12-11 | 2027-03-11 | lang-java-core |
| `stacks/java-backend-layering.md` | Java 分层 | Spring Boot/MyBatis-Plus 主流分层 | 2026 版 | 2026-12-11 | 2027-03-11 | lang-java-core |
| `stacks/api-contract-http.md` | 接口契约 | OWASP REST CheatSheet + 国内统一 Result 实践 | 2026 版 | 2026-12-11 | 2027-03-11 | lang-java-core |
| `stacks/web-by-framework.md` | Web 前端 | airbnb / antfu / 阿里 F2E 规约 | 2025 版 | 2026-12-11 | 2027-03-11 | lang-ts-core |
| `stacks/go-uber.md` | Go | Uber Go Style Guide | 2025 版 | 2026-12-11 | 2027-03-11 | lang-go-core |
| `stacks/python-google.md` | Python | Google Python Style Guide | 2025 版 | 2026-12-11 | 2027-03-11 | lang-python-core |
| `stacks/db-mysql-redis.md` | 存储 | MySQL 官方手册 + Redis 实践 | 8.0 / 7.x | 2026-12-11 | 2027-03-11 | db-mysql-redis |
| `stacks/mw-es-mq.md` | 中间件 | Kafka/ES 官方实践 | 3.x / 8.x | 2026-12-11 | 2027-03-11 | mw-es-mq |
| `common/ui-spec-first.md` | 页面规格先行 | Ant Design Pro / Arco Pro 页面约定 + 单一职责 | 2026 版 | 2026-12-11 | 2027-03-11 | role-ui |
| `common/frontend-contract.md` | 前端契约 | Vue/React 工程实践 + OWASP 前端安全 | 2026 版 | 2026-12-11 | 2027-03-11 | lang-ts-core |
| `common/performance-budget.md` | 性能预算 | Google Web Vitals + 国内中后台基线 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| `common/data-security-masking.md` | 数据安全 | OWASP + 个人信息保护合规实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-arch-0to1 |
| `common/encoding-hygiene.md` | 编码卫生 | 跨平台终端实践 + 本体系事故 | 内部 | 2026-12-11 | 2027-03-11 | 00-tech-lead |
| `common/kb-index.md` | 检索索引 | InnoDB B+Tree + Lucene 倒排 | 内部 | 2026-12-11 | 2027-03-11 | 00-tech-lead |
| `common/skill-authoring.md` | 技能表达 | Agent Skills 渐进披露 + 技术写作 | 2026 版 | 2026-12-11 | 2027-03-11 | 00-tech-lead |
| `product/discovery-wish.md` | 需求发现 | BMAD 需求发现 + 中后台交付实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `product/prd-spec.md` | PRD 与状态机 | BMAD PRD 模板 + 状态机建模实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `product/acceptance-ac.md` | AC 与出票 | BMAD 可判定断言 + IRON-16/20 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `product/domain-admin.md` | 后台域模型 | RBAC 标准模型 + 国内中后台实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `product/handoff-pages.md` | 页面任务清单 | IRON-32 + 中后台页面拆分 | 2026 版 | 2026-12-11 | 2027-03-11 | role-pm |
| `product/ui-visual-system.md` | 视觉 token | shadcn/ui + 中后台设计系统 token 分层 | 2026 版 | 2026-12-11 | 2027-03-11 | role-ui |
| `product/ui-states-a11y.md` | 四态与可访问性 | UX 指南 + WCAG 2.1 AA | 2.1 AA | 2026-12-11 | 2027-03-11 | role-ui |
| `product/ui-reverse-wireframe.md` | 线框与逆向 | Ant Design Pro / Arco Pro 页面约定 + IRON-32 | 2026 版 | 2026-12-11 | 2027-03-11 | role-ui |
| `product/figma-design-handoff.md` | Figma 设计交付 | Figma Variables / Dev Mode / REST 概念 | 2026 版 | 2026-12-11 | 2027-03-11 | role-ui |
| `testing/qa-quality-gate.md` | 质量门禁 | google/eng-practices + IRON-16/18/19/20 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| `testing/qa-defect-referee.md` | 缺陷与裁决 | IRON-20 + 缺陷管理实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| `testing/test-api-data.md` | 接口与多租户测试 | api-contract-http + ASVS 4.0.3 访问控制 | ASVS 4.0.3 | 2026-12-11 | 2027-03-11 | role-qa |
| `testing/test-perf-security.md` | 性能与安全测试 | Web Vitals + OWASP 测试指南 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| `testing/uitest-figma-baseline.md` | UI 测试 Figma 基线 | Figma REST/Variables/Dev Mode MCP + 视觉回归实践 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| `testing/uitest-visual-regression.md` | 视觉回归阈值 | 像素回归实践 + Web Vitals | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| `testing/uitest-acceptance-matrix.md` | UI 验收矩阵 | WCAG 2.1 AA + 中后台视觉走查清单 | 2.1 AA | 2026-12-11 | 2027-03-11 | role-qa |
| `testing/qa-requirement-trace.md` | 需求→用例→结果追踪 | 需求追踪矩阵实践 + QA-02/R10 + IRON-36 | 2026 版 | 2026-12-11 | 2027-03-11 | role-qa |
| `common/project-memory.md` | 项目记忆协议 | IRON-24/R17 跨端记忆 + R24 两级索引 + 上下文窗口约束 | 2026 版 | 2026-12-11 | 2027-03-11 | 00-tech-lead |

未列出的分片（排障族 5 片、存量族 4 片、开源族 3 片、通用工程族）以本体系内部复盘为主要来源，复审周期同为 90 天，登记随下次改动补齐。

## 二、保鲜规则
1. **周期**：默认 90 天；上游大版本发布、线上事故复盘、用户明确要求 → 立即复审。
2. **差异更新**：保留稳定条款，只改失效项；分片顶部记 `rev`，禁整篇重写（会丢历史锚点与索引键）。
3. **失效判定**：上游规范变更，或同一误用出现 ≥ 2 次 → 该条改写或标 `(弃用)`。
4. **索引联动**：任何分片增删改后必须跑 `scripts/kb_index_build.sh`，否则检索返回旧行区间。
5. **登记强制**：新增分片未在本表登记 → CR 打回；`SOURCES.md` 不进检索索引（导航文件，同 `INDEX.md`）。
6. **同步联动**：分片增删改后必须跑 `scripts/sync_packages.sh`，再 `--check` 确认两份专用包零漂移；未同步即交付包按 `SYNC_DRIFT` 打回（见 `packages/manifest.tsv`）。

## 三、复审输出（每次复审留三行）
- 复审日期 + 复审人。
- 变更条目编号 + 一句话原因。
- 未变更但已过期风险的条目（下轮重点）。
