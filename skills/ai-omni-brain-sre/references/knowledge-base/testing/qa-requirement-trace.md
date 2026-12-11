# 需求 → 用例 → 测试结果追踪专章（QA-14~QA-18）

解决：测试用例凭经验罗列、与需求 `AC-NN` 脱节，报告只写「已测试」而无逐条结果。本片规定测试包的**专用闭环**：只从需求取断言、按断言编用例、按用例出结果，三者逐行可追溯。

## 一、来源与边界

| 项 | 内容 |
| :--- | :--- |
| 依据 | QA-02（五维 100%）、QA-03（R10 七列）、QA-05（放行结论）、IRON-10（可追溯）、IRON-22（图一致）、IRON-36（记忆同步） |
| 输入（四项缺一停） | `PRD.md` 的 `AC-NN`、状态机跃迁表与五类异常边界、`ARCH_CONTRACT.md` 接口清单、`UI_SPEC.md` 四态文案 |
| 输出 | `TRACE.md`（追踪矩阵）、`QA_REPORT.md`（七节 + 图）、`缺陷清单`、`UI_TEST_REPORT.md`（走 `ui-test/` 专章） |
| 排他 | 测试包禁改 PRD、禁改接口契约、禁改 Figma；需求缺项出票给产品包，不自行补写 AC |
| 落盘 | `<Artifact_Dir>/`，禁写业务项目根（IRON-17） |

## 二、决策表（先判再写）

| 情形 | 判定 | 动作 |
| :--- | :--- | :--- |
| 四项输入齐 | `TRACE_READY` | 进第三节四步链 |
| 缺 `AC-NN` 或缺接口清单 | `BLOCKED_NO_SPEC` | 停，写 `Blocking_Issues`，禁凭经验编用例 |
| 发现 `AC-NN` 无对应 `TC-` | `ORPHAN_AC` | 禁出报告，补用例后再跑 |
| 发现 `TC-` 无对应 `AC-NN` | `ORPHAN_TC` | 判定为无效用例，删除或补需求出处 |
| 某 AC 判定为 `未执行` | `COVERAGE_HOLE` | 禁写 `覆盖率: 100%` |
| 结果与追踪矩阵不一致 | `TRACE_MISMATCH` | 报告作废，重跑对应用例 |
| 设计/需求结论冲突 | 裁决 | `REFEREE.md` 五节 + `Notify: pm,arch,dev`（QA-08） |

## 三、四步链（逐步留痕）

1. **取断言**：从 `PRD.md` 抄录全部 `AC-NN`，逐条改写成「给定…当…则…可观测结果」；状态机每一跃迁 ≥ 1 条，五类异常边界每类 ≥ 1 条。禁改写需求原意，禁新增无出处断言。
2. **编用例**：按 `test-cases.md` 七方法选模板，编号 `TC-<模块>-<序号>`，R10 七列齐全，P0/P1/P2 分级。一个 `AC-NN` 至少 1 条 `TC-`，一个 `TC-` 至少挂 1 个 `AC-NN`；`AC-NN` 来自需求，`TC-` 来自测试，两侧编号禁互串。
3. **建矩阵**：`TRACE.md` 三列 `AC-NN | TC- | 判定`，行数 = AC 数 + 关联行；矩阵里禁出现 `等等`/`其余类似`/`TODO:`。
4. **出结果**：`QA_REPORT.md` 七节逐节写实测值，判定只允许 `PASS` / `FAIL` / `UNSTABLE` / `未执行`；结论 `DONE` 或 `QA_REJECTED` 并附报告路径与命中证据。图（Mermaid）的节点数须与矩阵行数一致（IRON-22）。

## 四、追踪矩阵模板

```text
# TRACE <模块> rev<N>
| AC-ID | TC-ID | 判定 |
| :--- | :--- | :--- |
| AC-01 | TC-USER-01 | PASS |
| AC-02 | TC-USER-03 | PASS |
| AC-03 | TC-USER-02 | FAIL |
AC 总数 3；关联用例 3；孤儿 AC 0；孤儿 TC 0；已执行 3；未执行 0。
```

`QA_REPORT.md` 第二节必须复述这 6 个数字，与 `TRACE.md` 逐项相等，否则 `TRACE_MISMATCH`。

## 五、条款（QA-14~QA-18，违反即熔断）

- **QA-14 需求唯一出处**：每条用例必须挂 `AC-NN` 或接口清单条目；无出处的用例禁进矩阵。
- **QA-15 无孤儿**：`孤儿 AC = 0` 且 `孤儿 TC = 0`；`TRACE.md` 与 `QA_REPORT.md` 的 6 个统计数字逐项相等。
- **QA-16 结果逐条可观测**：七节写实测值（实际结果、响应码、行数、耗时），禁「通过/正常/已验证」类无值结论；`未执行` 必须写明原因与补跑时间。
- **QA-17 报告与图一致**：Mermaid/ASCII 图节点数与矩阵行数、五维分子分母一致；图与正文数字不等即 FAIL。
- **QA-18 记忆同步**：报告落盘后按 `common/project-memory.md` 四步闭环，追加 `domain=qa` 的 CHANGELOG 一行并把 6 个统计数字写入 `domains/qa.md`；未同步判 `MEMORY_DRIFT`，报告结论暂不放行（IRON-36）。

## 六、验收

| 检查 | 通过条件 | 校验器 |
| :--- | :--- | :--- |
| 输入四项 | 报告首节列出 `PRD/AC`、跃迁表、接口清单、`UI_SPEC.md` | `check_qa_report.sh` |
| AC→TC 映射 | ≥ 3 行且无 `ORPHAN` 字样 | `check_qa_report.sh` |
| 六数字 | `AC 总数 / 关联用例 / 孤儿 AC / 孤儿 TC / 已执行 / 未执行` 齐全且与矩阵相等 | `check_qa_report.sh` |
| 判定封闭 | 只允许 PASS/FAIL/UNSTABLE/未执行 | `check_qa_report.sh` |
| 图一致 | 含 Mermaid 且与正文数字一致 | `check_qa_report.sh` |
| 结论 | `DONE` 或 `QA_REJECTED` + 路径 + 证据 | `check_qa_report.sh` |
| 域同步 | `domain=qa` 的 CHANGELOG 行存在 | `scripts/pm_sync.sh --check` |

PowerShell 等价：`check_qa_report.ps1`。夹具：`packages/qa/scripts/selftest_qa.sh`、`scripts/selftest_memory.sh`。

## 七、铁律引用

IRON-10、IRON-17、IRON-22、IRON-25、IRON-36；R10、R29；QA-02/03/05/08、UT-01。分片索引见 `knowledge-base/INDEX.md`，协议全文见 `../knowledge-convergence.md`。
