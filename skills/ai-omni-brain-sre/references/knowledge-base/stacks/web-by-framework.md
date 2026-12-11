# Web 端技术栈规范（按框架制定）

## 来源与筛选说明
- **通用 JS/TS**：`github.com/airbnb/javascript`（业界流行规范）、`github.com/antfu/eslint-config`（现代 ESLint 预设，支持 React/Vue/TS/CSS/Markdown）。
- **阿里前端**：`eslint-config-ali`（遵循阿里巴巴 F2E Guidelines，支持 JS/TS/React/Vue/Node）。
- **UI 组件**：`github.com/shadcn-ui/ui`（React 组件规范）。
- **筛选原则**：Web 端规范**按技术栈分别制定**，禁止一套规则套所有框架。先读微档案 Languages / 项目依赖锁定技术栈，再取对应栈规范。通用 JS/TS 基线 + 特定框架附加规则叠加执行。

## 一、技术栈识别（强制前置）

1. 读微档案 Languages 与项目 `package.json` 依赖。
2. 判定主栈：React / Next.js / Vue / Nuxt.js / Svelte / 原生 HTML+Tailwind。
3. 判定语言：JavaScript / TypeScript。
4. 未识别出的栈禁止臆造规范，登记 `Blocking_Issues` 要求补充技术栈信息。

## 二、通用 JS/TS 基线（airbnb + antfu，全栈适用）
- 使用 `const` 优先，禁 `var`；不可变性优先，禁原地修改入参。
- 严格相等 `===`，禁 `==`。
- 单引号字符串（antfu 默认），语句分号按栈配置统一。
- 函数单一职责；箭头函数用于回调；避免嵌套三元。
- TypeScript：禁 `any` 逃逸类型检查；禁类型断言滥用；公共接口必须有类型标注。
- 集合/数组返回值禁为 `null` / `undefined` 表空，返回 `[]`。
- ESLint 配置由 antfu 预设起步，按栈叠加 airbnb 规则，禁 `--no-verify` 跳过。

## 三、React / Next.js 附加
- 组件单一职责，Props 显式类型（TS）。
- Hooks 依赖数组完整，禁遗漏依赖；effect 有清理函数。
- 状态提升与 Context 边界清晰，禁过度全局状态。
- Next.js：服务端/客户端组件边界明确，数据获取按 App Router 规范。
- 组件来自 shadcn/ui 时遵循其变体与无障碍原语。

## 四、Vue / Nuxt.js 附加
- Composition API 优先，Props 与 Emits 显式声明类型。
- 响应式数据用 `ref` / `reactive`，禁直接解构丢失响应性。
- 指令规范：`v-if` 与 `v-for` 不共用同一元素。
- Nuxt：页面/组件目录约定、数据获取按官方规范。

## 五、Svelte 附加
- 响应式声明用 `$:` 与 store 规范。
- Props 用 `export let` 并标注类型。
- 事件与绑定按官方规范，禁绕过响应式系统直接改 DOM。

## 六、原生 HTML + Tailwind 附加
- 原子类效用优先，禁自定义 CSS 与 Tailwind 混用无序。
- 响应式断点统一（sm/md/lg/xl），禁随意断点。
- 语义化标签与可访问性属性（aria-*）必填。

## 七、UI 四态与防连点（全栈强制，详见 role-ui.md）
- 每视图实现 Loading / Empty / Error / Success 四态。
- 表单提交禁用态 + 幂等 Token 双重防连点。
- 视觉：中性灰阶 + 单一主色，禁廉价渐变堆砌阴影。

## 八、注释规约（详见 knowledge-convergence.md IRON-3）
- TS 公共类与方法用纯文本 JSDoc：业务职责 + `@param` + `@return`。
- 绝对禁 HTML 标签，禁字面动作废话注释。

## 九、铁律
- 禁止跨栈混用规范；禁止未识别技术栈就编码。
- 禁止 `any`、禁集合返回 null、禁跳过 lint。
- 提交前必跑 lint / typecheck，冲突解决按 `common/git-workflow.md`。

## 十、查询触发
Web 编码 / CR 时必先按第一节锁定技术栈，再查对应节 + 通用基线。涉及具体框架 API 用法以该框架官方文档为准，本文件只给强制约束。


## 规则（必须逐条达标）
- 先识别技术栈（框架/版本/构建工具）再取对应规范，禁跨栈套用。
- 通用基线：airbnb + antfu，单函数 ≤ 50 行、嵌套 ≤ 3、禁魔法值、不可变性优先、禁 any。
- 组件/状态管理/路由按框架附加规范执行，命名与目录结构与现有项目一致。
- UI 四态与防连点全栈强制（IRON-9）；公共 API 写纯文本 JSDoc（IRON-12）。
- 引用总纲：IRON-9/11/12、R1/R2/R4。
