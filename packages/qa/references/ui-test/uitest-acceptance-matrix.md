# UI 测试 · 验收维度矩阵、a11y 与报告（UT-09~UT-12）

## 来源与适用

来源：WCAG 2.1 AA + 中后台视觉走查清单 + 本体系 `product/ui-visual-system.md` / `product/ui-states-a11y.md` / IRON-9/16/22。适用：测试包 UI 专章的「测哪些、怎么判、报告怎么写」。

## 一、验收维度矩阵（每 PAGE-ID 至少 10 项判定）

| # | 维度 | 判定方法 | 达标线 |
| :--- | :--- | :--- | :--- |
| 1 | 布局结构 | Figma 帧 vs DOM 区块编号 `[B1]…[Bn]` | 一一对应，无多/缺块 |
| 2 | 密度 | 数主区块/主列表/主表单/主操作/筛选 | ≤3 / ≤1 / ≤1 / ≤5 / ≤4 |
| 3 | 间距 | computed padding/margin/gap vs token 表 | 精确匹配，取整 ≤1px |
| 4 | 字号字重行高 | computed font-* vs `font-` token | 四值精确匹配 |
| 5 | 颜色 | computed color/background vs Figma 变量 | ΔE2000 ≤ 2.0 |
| 6 | 圆角边框阴影 | computed 值 vs token | 精确匹配 |
| 7 | 图标 | 图标库/尺寸/语义 | 单一库，16/20/24 三档 |
| 8 | 文案与状态 | 四态文案 vs `UI_SPEC.md` | 逐字一致，无占位文案 |
| 9 | 四态 | 拦截/mock 触发四态 | 4/4 有证据 |
| 10 | 交互态 | hover/focus-visible/disabled + 防连点 | 4 态齐全 + 幂等键 |
| 11 | 响应式 | 375/768/1440/1920 四断点 | 无横向滚动、无截断 |
| 12 | 可访问性 | 见第二节 | 七项逐项达标 |
| 13 | 权限 | 无权限点 → 不渲染 | 0 个裸按钮 |
| 14 | 性能 | LCP / INP / 单页请求数 | R26 预算 |

每行记录：`PASS / FAIL / UNSTABLE / 未执行` + 证据路径（截图 / DOM 片段 / 命令输出）。未执行项 > 0 禁判 `UI_TEST_PASS`。

## 二、可访问性七项（UT-10）

| 项 | 标准 | 检查法 |
| :--- | :--- | :--- |
| 对比度 | 正文 ≥ 4.5:1，大字 ≥ 3:1 | computed color 计算 |
| 键盘 | 全流程 Tab 可达，顺序 = 视觉顺序 | 断鼠标走主流程 |
| 语义 | label / 可访问名 / aria-label | DOM 检查 |
| 焦点 | 弹窗焦点入内、关闭还回、Esc 可关 | 键盘复现 |
| 播报 | loading/错误/成功 `aria-live` | DOM 检查 |
| 动效 | `prefers-reduced-motion` 关闭非必要动效 | 系统设置切换 |
| 缩放 | 200% 无横向滚动与截断 | 浏览器缩放 |

## 三、跨浏览器与分辨率矩阵（UT-11）

| 环境 | 必测 | 说明 |
| :--- | :--- | :--- |
| Chrome 100+ / Edge 100+ | 是 | 与 Figma 导出基线同源 |
| Firefox / Safari（若产品声明支持） | 声明才测 | 未声明写「不适用」 |
| 375 / 768 / 1440 / 1920 | 前两档与 1440 必测 | 1920 视资源 |

每环境记录：截图路径 + 差异维度 + 结论；字体渲染差异按 R28 容差处理，禁把抗锯齿差异登记为缺陷。

## 四、UI_TEST_REPORT.md 六节模板

```text
# UI_TEST_REPORT <系统名> rev<n>
## 1 模式与基线
模式: VISUAL_REGRESSION | DOM_TOKEN_CHECK | MANUAL_WALKTHROUGH
Figma: file_key=<...> version=<...>; 基线清单=<路径>; 变更单=<编号或 NONE>
## 2 验收维度矩阵（14 项 × PAGE-ID，含证据路径）
## 3 视觉回归实测（10 项阈值实测值 + 差异区块 + 遮罩清单与面积）
## 4 可访问性与跨浏览器矩阵
## 5 缺陷清单（按 CODE/SPEC/TEST/ENV 四分类 + 两次复跑证据）
## 6 结论
结论: UI_TEST_PASS | UI_TEST_FAIL | UI_TEST_PARTIAL | BLOCKED_NO_BASELINE | UNSTABLE
```

报告必须含 Mermaid 或 ASCII 图（IRON-22），例 `flowchart LR` 画「Figma 基线 → 导出 → 比对 → 缺陷分类 → 结论」；图与结论一致。落 `<Artifact_Dir>/UI_TEST_REPORT.md`（IRON-17）。

## 五、与其他角色的边界（UT-12）

| 事项 | 归属 |
| :--- | :--- |
| 改设计稿 / 出变更单 | 产品与 UI（设计侧），测试禁改 Figma |
| 改前端样式修复视觉差异 | 开发技能，测试禁改业务代码 |
| 判 `SPEC_DEFECT` 后的裁决 | 三方裁决落 `REFEREE.md`（见 `qa-defect-referee.md`） |
| 五维覆盖率 | `QA_REPORT.md`，UI 测试报告不替代它 |
| 引入视觉回归工具 | 先问开发者（tooling-policy / IRON-25） |

## 六、验收清单

1. 每个 `PAGE-ID` 至少 10 项维度判定，未执行项 0。
2. 每项有判定值 + 证据路径。
3. 视觉阈值 10 项有实测值。
4. a11y 七项与跨浏览器矩阵有结论。
5. 报告六节齐全、含图、结论在五值内。
6. 缺陷走四分类 + 两次复跑，未直接改基线或设计稿。

## 铁律引用

IRON-35 设计基线唯一｜R28 视觉回归阈值｜IRON-9 四态与防连点｜IRON-16 五维 100%（四态由本报告供证）｜IRON-22 文档必含逻辑图｜IRON-10 可追溯｜配套 `testing/uitest-visual-regression.md`、`testing/qa-quality-gate.md`。
