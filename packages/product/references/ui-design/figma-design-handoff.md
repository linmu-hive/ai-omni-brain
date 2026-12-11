# Figma 设计交付规格（产品侧 → UI 测试基线）

## 来源与适用

来源：Figma 官方 Variables / Dev Mode / REST API 概念 + 本体系 IRON-22（图文一致）、IRON-32（页面规格先行）、IRON-35（设计基线唯一）。适用：产品/UI 侧把 Figma 稿变成**可机器校验的基线**；测试包据此做视觉验收。**本片只管交付规格，不管测试结论。**

## 一、Figma 文件与页面命名约定

| 对象 | 命名 | 说明 |
| :--- | :--- | :--- |
| 文件 | `<产品名>-<版本>` | 版本与 PRD 版本号对应 |
| 页面（Page） | `<端>-<模块>` | 例 `PC-用户管理` |
| 帧（Frame） | `PAGE-<NN>__<区块>__<状态>__<断点>` | 例 `PAGE-03__list__empty__1440` |
| 主组件 | `C/<组件名>` | 与前端组件目录同名 |
| 变量集合 | `tokens/<类别>` | `color` / `font` / `space` / `radius` / `shadow` |

规则：每个 `PAGE-ID` 在 Figma 至少有 1 个主帧；帧名里的 `PAGE-ID` 必须与 `UI_SPEC.md` 页面清单逐字一致，禁 `P03`、`page_3` 等别名。

## 二、版本锁定三件套（缺一禁判基线成立）

1. **File key**：Figma 文件 URL `figma.com/(file|design)/<file_key>/...` 中的 key。
2. **Node id**：帧的 `node-id=<数字>-<数字>`（URL 参数），每页/每态一条。
3. **版本**：REST `GET /v1/files/:key` 返回的 `version` 字段，或分支文件的 `branch key`；写入基线清单。

规则：**基线必须锁定到具体 version**，禁写「最新稿」「设计说改了」；设计变更须出「设计变更单」（旧 version、新 version、受影响 PAGE-ID 列表）后再更新基线。

## 三、导出规格（供视觉回归比对）

| 项 | 规格 |
| :--- | :--- |
| 格式 | PNG（无损）；禁 JPEG（压缩噪点污染 diff） |
| 倍率 | `@1x` 主基线 + `@2x` 高密核查；禁混用倍率比对 |
| 断点 | 375 / 768 / 1440 / 1920 四档，至少覆盖 `lg` 1440 |
| 视口 | 1440×900；`deviceScaleFactor` 固定 1 或 2 |
| 环境 | 关动画、固定字体、固定时区/语言/数据、禁用随机内容 |
| 命名 | `<PAGE-ID>__<区块>__<状态>__<断点>__<scale>.png` |

导出方式（任选）：Figma REST `GET /v1/images/:key?ids=<node-id>&format=png&scale=2`、Dev Mode MCP 的 `get_image`、或设计侧手工导出到 `figma-export/`。凭据只允许环境变量/系统密钥库（IRON-25），禁写入任何文件。

## 四、token 映射表（Figma ↔ 前端，双向可核）

| Figma Variable / Style | 前端 token | 值 | 校验 |
| :--- | :--- | :--- | :--- |
| `color/primary/default` | `--color-primary` | `#1677ff` | 同名同值 |
| `space/3` | `--space-3` | `12px` | 同名同值 |
| `font/body` | `--font-body` | `14px/21px` | 同名同值 |

规则：Variables（或 Styles）与前端 CSS 变量**同名同值**；新增变量须同步两侧并登记理由；禁前端私造 token 或 Figma 里有未实现的变量。映射表由产品/UI 侧产出，测试包按 `uitest-visual-regression.md` 做 computed style 比对。

## 五、Auto Layout 与组件约束

- 使用 Auto Layout 表达间距与响应式；间距值必须落在 `ui-visual-system.md` 的 6 档内。
- 文本样式只用 5 档字号 / 2 档字重；禁手写 `13px`。
- 图标来自单一图标库集合，尺寸 16/20/24；禁混用与 emoji 替代。
- 组件变体覆盖 default / hover / focus / disabled 四态；缺态即设计交付不合格。

## 六、交付检查单（设计侧自检 8 条）

1. 每个 `PAGE-ID` 有主帧，帧名符合命名约定。
2. File key、node-id、version 三件套齐，且写入基线清单。
3. 四态（Loading/Empty/Error/Success）各有帧或明确「复用组件态」。
4. 导出 PNG 覆盖必需断点与倍率，命名合规。
5. token 映射表完整，Figma 与前端同名同值。
6. 组件四态变体齐全。
7. 与 `UI_SPEC.md` 七要素、线框区块编号逐项对应。
8. 无凭据落文件、无外链图（IRON-22、IRON-25）。

## 七、反模式

| 反模式 | 后果 | 纠正 |
| :--- | :--- | :--- |
| 只给一张整页大图 | 无法按区块比对 | 按帧拆分并标 node-id |
| 「以最新稿为准」 | 基线漂移、回归误报 | 锁 version + 变更单 |
| 设计与前端各写一套色值 | 逐像素不一致 | token 同名同值 |
| 截图用 JPEG / 倍率混用 | diff 噪声 | 统一 PNG @1x/@2x |
| 帧名与 PAGE-ID 不一致 | 三向追溯断链 | 统一命名 |

## 铁律引用

IRON-32 页面规格先行｜IRON-35 设计基线唯一｜IRON-22 文档必含逻辑图｜IRON-25 凭据零落库｜R28 视觉回归阈值（测试侧）｜配套 `product/ui-reverse-wireframe.md`、`testing/uitest-figma-baseline.md`。
