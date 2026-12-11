# UI 测试 · Figma 基线（UT-01~UT-04，IRON-35）

## 来源与适用

来源：Figma REST API（files / images / variables）、Figma Dev Mode MCP、视觉回归工程实践 + 本体系 IRON-35。适用：测试包里 **UI 测试专章**的入口。核心主张：**没有锁定版本的 Figma 基线，禁止判「视觉通过」**。

## 一、基线三件套（缺一即 `BLOCKED_NO_BASELINE`）

| # | 物件 | 内容 | 判据 |
| :--- | :--- | :--- | :--- |
| 1 | 设计版本 | file key + `version`（或 branch key）+ 每个 `PAGE-ID` 的 `node-id` | 逐页可查，禁「最新稿」 |
| 2 | 导出图 | `<PAGE-ID>__<区块>__<状态>__<断点>__<scale>.png` | 覆盖必需页与四态 |
| 3 | token 表 | Figma Variable/Style ↔ 前端 CSS 变量，同名同值 | 逐行可核 |

基线清单文件：`UI_TEST_BASELINE.md`，落在 `<Artifact_Dir>/`（IRON-17）。

## 二、三种验收模式决策表（先判再测）

| 条件 | 模式 | 能给的结论 | 禁止 |
| :--- | :--- | :--- | :--- |
| 三件套齐 + 导出图 | `VISUAL_REGRESSION` | `UI_TEST_PASS` / `UI_TEST_FAIL` | 禁凭肉眼说「差不多」 |
| 三件套齐但无自动化截图 | `DOM_TOKEN_CHECK` | `UI_TEST_PARTIAL`（只核样式与结构） | 禁声称像素达标 |
| 三件套不全 | `MANUAL_WALKTHROUGH` | `BLOCKED_NO_BASELINE`，只列人工走查记录 | **禁判 PASS** |

模式必须写在报告首段；模式降级须写明缺哪一件、由谁补、何时补。

## 三、Figma 接入四条路径与降级

| 路径 | 用法 | 凭据 |
| :--- | :--- | :--- |
| REST `GET /v1/files/:key` | 取 `version`、`document` 节点树 | 环境变量 `FIGMA_TOKEN` |
| REST `GET /v1/images/:key` | `ids=<node-id>&format=png&scale=2` 导出 | 同上 |
| REST `GET /v1/files/:key/variables/local` | 取本地变量集合（需相应权限范围） | 同上 |
| Dev Mode MCP（Figma 桌面端本地服务） | `get_code` / `get_variable_defs` / `get_image` | 本地 `127.0.0.1` 服务，无需上传凭据 |

**降级**：无网络/无令牌时，由设计侧手工导出到 `figma-export/` 并附 `manifest.csv`（PAGE-ID / 帧名 / 断点 / 倍率 / version）。离线包与在线基线判定标准一致。

**凭据零落库（IRON-25）**：令牌只允许环境变量或系统密钥库；`UI_TEST_BASELINE.md`、报告、日志、配置、对话中禁出现 `figd_` / `X-Figma-Token` / `Bearer ` 值；只写变量名。

## 四、帧与页面映射

| PAGE-ID | 帧名 | node-id | 状态 | 断点 | 导出文件 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| PAGE-03 | `PAGE-03__list__empty__1440` | `12-345` | Empty | 1440 | `PAGE-03__list__empty__1440__1x.png` |

规则：每个 `PAGE-ID` 至少 1 行；四态各 1 行（复用组件态须注明）；帧名与 `UI_SPEC.md` 的 `PAGE-ID` 逐字一致；缺行即基线不完整。

## 五、版本与变更纪律（UT-02）

- 基线锁 `version`；设计改动须出「设计变更单」：旧 version、新 version、受影响 `PAGE-ID`、变更原因、变更人。
- 基线更新只在变更单存在时执行，且必须重新导出受影响页并重跑这些页的用例。
- **禁以现状截图为新基线**（「先让它过，以后再说」= 基线漂移，IRON-35 违规）。
- 变更单与本片基线清单同目录归档，禁口头同步。

## 六、反模式

| 反模式 | 判据 | 处置 |
| :--- | :--- | :--- |
| 最新稿基线 | 无 version 或写 "latest" | `BLOCKED_NO_BASELINE` |
| 整页一张大图 | 无 PAGE-ID/区块/状态拆分 | 退回设计交付规格 |
| 以现状为基线 | 基线图来自被测页面而非 Figma | 作废并重取 |
| 凭据落文件 | 报告含令牌字样 | `SEC_FAIL` + 轮换 |
| 倍率混用 | `@1x` 与 `@2x` 直接比对 | 统一倍率重导出 |

## 七、验收清单

1. 三件套齐，模式判定写在报告首段。
2. 每个 PAGE-ID 有 node-id 与导出文件，四态各 1 行。
3. token 表同名同值，逐行可核。
4. 凭据零命中，接入路径与降级方式已记录。
5. 基线更新有变更单，无「以现状为基线」。

## 铁律引用

IRON-35 设计基线唯一｜IRON-25 凭据零落库｜IRON-17 产物外置｜IRON-22 文档必含逻辑图｜配套 `product/figma-design-handoff.md`、`testing/uitest-visual-regression.md`。
