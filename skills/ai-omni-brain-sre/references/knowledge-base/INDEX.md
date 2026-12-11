# 知识库极速索引 INDEX（唯一入口，常驻可读 < 8KB）

> 命中即**只读该行所指分片**，禁批量加载、禁读总纲全文、禁遍历目录。未命中 → `scripts/kb_query.sh`，仍无才登记 `Blocking_Issues`，禁凭记忆作答。

## 一、意图 → 分片直达（69 分片 + 2 总纲入口，只读命中行的一个文件）

| 命中词 | 唯一只读文件 |
| :--- | :--- |
| 触发条件/领域边界/闲聊要不要走流程 | `../trigger-scope.md` |
| 项目类型/微档案/Mode/测绘 | `roles/00-profiler.md` |
| 接手陌生项目/存量测绘/避坑 | `roles/role-recon.md` |
| 快速摸清仓库/模块图/入口清单 | `common/project-recon.md` |
| 代码坑/技术债/该不该顺手修 | `common/pitfall-and-debt.md` |
| 改这里影响谁/兼容/灰度/回滚 | `common/impact-analysis.md` |
| 改前锁定行为/特征测试/基线 | `common/regression-anchor.md` |
| 写需求/PRD/验收标准/AC-ID | `roles/role-pm.md` |
| UI/UX/配色/四态/防连点 | `roles/role-ui.md` |
| 设计页面/线框/密度/先画后写/许愿式 | `common/ui-spec-first.md` |
| 从零架构/选型/接口契约/数据表 | `roles/role-arch-0to1.md` |
| 扩展功能/改存量/兼容/性能/复用 | `roles/role-guard-inc.md` |
| 拆任务/TASK-N/CR/架构预验收 | `roles/00-tech-lead.md` |
| 查bug/根因/复现/业务分析 | `roles/role-debug.md` |
| 线上故障/SEV/止损/首报/升级 | `common/incident-triage.md` |
| 取证/日志/指标/trace/抓现场 | `common/evidence-collection.md` |
| 假设验证/二分/差异对照/伪根因 | `common/root-cause-methods.md` |
| 5xx/超时/慢查询/缓存/OOM/重试风暴 | `common/incident-playbooks.md` |
| 复盘/时间线/Action Item/MTTR | `common/postmortem.md` |
| 写README/仓库门面/About/Topics | `roles/role-github-showcase.md` |
| README排版/徽章/目录树 | `common/github-showcase.md` |
| 写发布帖/推广文案/去AI腔 | `roles/role-github-growth.md` |
| Reddit/HN/V2EX/禁词/CTA/图位 | `common/growth-posting.md` |
| 中英双语/双文件/同步锚/翻译边界 | `common/bilingual-docs.md` |
| 写测试用例/覆盖率/用例设计 | `testing/test-cases.md` |
| 测试流程/验收/打回/QA_REPORT | `roles/role-qa.md` |
| 写文档/画逻辑图/mermaid | `common/doc-architecture.md` |
| 写注释/Javadoc/文件头/why | `common/comment-architecture.md` |
| MCP/工具接入/权限/凭据/退役 | `common/mcp-governance.md` |
| 跨智能体/记忆同步/Seq/shard | `common/cross-agent-memory.md` |
| 产物放哪/SQL迁移/POINTER | `common/artifacts-location.md` |
| 写完自验/前后端验证/ARCH_ACCEPT | `common/self-verify-and-accept.md` |
| 性能预算/p95/LCP/压测/达标证据 | `common/performance-budget.md` |
| 与产品冲突/缺陷分类/REFEREE | `common/test-trust-and-referee.md` |
| 写Java/阿里规约 | `stacks/java-alibaba-p3c.md` |
| 写接口/URL/错误码/异常响应/幂等 | `stacks/api-contract-http.md` |
| Java分层/DTO/枚举/逻辑删除 | `stacks/java-backend-layering.md` |
| 脱敏/数据安全/越权/审计/导出 | `common/data-security-masking.md` |
| 后台管理/权限/菜单/登录/RBAC | `roles/role-admin-system-0to1.md` |
| 多租户SaaS/隔离/套餐/跨租户越权 | `roles/role-admin-multi-tenant.md` |
| 检索知识库/索引/B+Tree/快速定位 | `common/kb-index.md` |
| 写Go | `stacks/go-uber.md` |
| 写Python | `stacks/python-google.md` |
| 写前端/React/Vue/Next/TS | `stacks/web-by-framework.md` |
| 前端Result消费/组件拆分/token/XSS | `common/frontend-contract.md` |
| 数据库/MySQL/Redis/索引/缓存 | `stacks/db-mysql-redis.md` |
| MQ/Kafka/ES/搜索 | `stacks/mw-es-mq.md` |
| 运维/SSH/日志/部署/回滚 | `stacks/ops-safety.md` |
| git/合并/冲突/提交/分支 | `common/git-workflow.md` |
| 加工具/装依赖/引入库 | `common/tooling-policy.md` |
| 乱码/编码/BOM/换行/末尾换行 | `common/encoding-hygiene.md` |
| 铁律全文/查某条IRON或R | `../knowledge-convergence.md` |
| 写技能/SKILL表达/蒸馏保鲜 | `common/skill-authoring.md` |
| 许愿六问/追问话术/范围收敛/P0≤5 | `product/discovery-wish.md` |
| PRD九节/跃迁表五列/边界模板 | `product/prd-spec.md` |
| AC断言改造/出票/版本递增 | `product/acceptance-ac.md` |
| 后台域模型/权限三问/字典配置/审批 | `product/domain-admin.md` |
| 页面任务清单/拆分判据/交棒 | `product/handoff-pages.md` |
| 视觉token/灰阶6档/字号5档/断点 | `product/ui-visual-system.md` |
| 四态文案/防连点/表单/a11y七项 | `product/ui-states-a11y.md` |
| ASCII线框/密度上限/存量逆向六步 | `product/ui-reverse-wireframe.md` |
| Figma帧命名/版本三件套/导出/token映射 | `product/figma-design-handoff.md` |
| 质量门禁/三层/五维100%/报告七节 | `testing/qa-quality-gate.md` |
| 缺陷四分类/二次复跑/三方裁决 | `testing/qa-defect-referee.md` |
| 接口8状态码/幂等并发/多租户8格 | `testing/test-api-data.md` |
| 十一项预算证据/安全矩阵8类 | `testing/test-perf-security.md` |
| **UI测试** Figma基线/版本锁/凭据/降级 | `testing/uitest-figma-baseline.md` |
| **UI测试** 视觉阈值/遮罩/截图规格 | `testing/uitest-visual-regression.md` |
| **UI测试** 维度矩阵/a11y/跨浏览器/报告 | `testing/uitest-acceptance-matrix.md` |
| 需求→用例→结果追踪/六统计数字/孤儿 AC/QA-14~18 | `testing/qa-requirement-trace.md` |
| 项目记忆/防上下文溢出/改东西同步记忆/分域加载/IRON-36 | `common/project-memory.md` |

## 二、铁律与规则

36 铁律（IRON-1~36）、29 规则（R1~R29）速记见 `../IRON-CARD.md`；全文与违反后果见 `../knowledge-convergence.md`（非常驻）。冲突优先级：铁律 > 角色排他职责 > 规则；同层以更具体分片为准。查不到 → `Blocking_Issues`，禁臆造。

## 三、检索协议

1. 不确定命中哪片：`sh scripts/kb_query.sh "关键词"`，取 `路径:起行-止行` 后只读该区间。
2. 读本页命中一行，只读该行指向的唯一文件，不批量。
3. 需某条铁律精确定义才跳总纲，禁预先整篇加载。
4. 索引报 `EMPTY` 换关键词重查，仍无才登记 `Blocking_Issues`，禁遍历目录。

## 四、规模与同步

69 分片（`roles/` 13、`stacks/` 9、`testing/` 9、`common/` 29、`product/` 9），单片 < 8KB。索引在 `index/`（`lexicon.tsv` 叶层、`pager.tsv` 页目录、`blocks.tsv` 块表），由 `scripts/kb_index_build.sh` 生成，增删分片后必须重建；来源与复审见 `SOURCES.md`。

总库是唯一事实源且全量保留；`packages/product/`（产品/UI）与 `packages/qa/`（测试，含 `references/ui-test/` UI 测试专章）由 `scripts/sync_packages.sh` 按 `packages/manifest.tsv` 同步生成，副本禁手改，摘要见 `packages/SYNC.md`。
