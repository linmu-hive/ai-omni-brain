# 前端工程契约（Result 消费 / 请求层 / 组件边界 / 样式 / 安全）

## 来源与适用
Vue/React 工程实践（airbnb、antfu、Ant Design Pro）+ OWASP 前端安全 + 本体系 `api-contract-http.md`。适用于一切 Web 前端交付，框架无关；与 `roles/role-admin-multi-tenant.md`、`common/ui-spec-first.md` 配套。冲突时以本片的"边界与禁止"条款为准。

## 一、Result 消费（唯一解包口径）
后端统一响应为 `{ code, message, data, traceId, timestamp }`（见 `api-contract-http.md`）。

| 场景 | 前端动作 |
| :--- | :--- |
| `code === '0000'` | 取 `data`，不判断 `data` 是否为空以外的语义 |
| 401 / `10401` | 清登录态，跳登录，带回跳地址，**只弹一次** |
| 403 / `10403` | 提示无权限，不跳转，不重试 |
| 业务码（4xxx/5xxx） | 展示 `message`，按需给动作（如配额超限给"去升级"） |
| 5xx / 网络失败 | 统一"服务暂不可用"+ `traceId` 供报障，禁展示原始堆栈 |
| 超时 | 可重试的 GET 重试 ≤ 1 次；写请求**禁自动重试** |

禁：按 `message` 文本做分支；`code` 用数字 `0/1` 自行编造；每个页面各写一套解包逻辑；把 `traceId` 丢弃（报障时无法定位）。

## 二、请求层（唯一出口）
- 全项目仅一个 `request` 封装：注入令牌、注入 `X-Request-Id`、超时、错误归一、取消、日志采样。
- 业务代码**禁**直接调 `fetch/axios`，禁自行拼 baseURL、禁自行加鉴权头。
- 并发：同参数请求去重（列表页连点查询）；页面卸载取消在途请求。
- 上传：走独立封装，进度、分片、失败续传、类型大小前置校验。
- 下载/导出：走 Blob + `Content-Disposition` 解析，禁 `window.open` 带 token。
- 幂等：写请求由调用方生成 `Idempotency-Key`（UUID），重试复用同一键。
- Mock：仅开发环境，禁生产包引入 mock 数据。

## 三、状态边界（禁一锅炖）
| 状态类型 | 归处 | 禁止 |
| :--- | :--- | :--- |
| 服务端数据 | 请求层缓存 / 查询库（如 TanStack Query、Pinia 中的远端 store） | 手写全局变量缓存、复制一份到本地 state 长期持有 |
| 页面局部 UI | 组件内 state | 提到全局 store |
| 跨页共享（用户、权限、租户） | 全局 store，登录后初始化一次 | 每页重复拉取 |
| URL 可表达（筛选、分页、Tab） | 路由 query | 只存内存导致刷新丢失、无法分享 |

- 派生数据用计算属性，禁 `watch` 回写同源 state（易死循环）。
- 权限判断统一走 `hasPerm(code)` / `hasRole()`，禁在模板里散写字符串比较。

## 四、组件粒度与拆分阈值
命中任一即必须拆：
- 单文件 > 200 行（不含模板样式）或单函数 > 50 行。
- 一个组件内 > 3 个数据源（接口）或 > 3 个业务动作。
- 同一段模板逻辑复制 ≥ 2 次。
- 组件 props > 7 个，且其中 > 3 个是布尔开关（说明职责不清）。

拆法优先级：拆页面 > 拆容器/展示 > 抽 hook/composable > 抽通用组件。抽通用组件前必须已有 ≥ 2 处真实复用，禁"预判将来会用"。

## 五、样式与设计 token
- 颜色、字号、间距、圆角、阴影、层级一律走 token（CSS 变量或主题配置）；**禁魔法值**：`#3b82f6`、`13px`、`padding: 7px` 直接写进组件。
- 禁内联 style 写视觉属性（动态定位除外）；禁 `!important` 覆盖主题。
- 中性灰阶 + 单一主色（IRON-9）；禁高饱和渐变、堆阴影。
- 响应式断点统一，禁组件各自定义断点。
- 图标统一图标库，禁混用多套、禁 emoji 当图标。

## 六、安全（前端不是安全边界，但必须不制造漏洞）
- 禁 `v-html` / `dangerouslySetInnerHTML` 渲染用户输入；确需富文本须经白名单 sanitize。
- 令牌存储：优先 HttpOnly Cookie；若用 localStorage，必须接受 XSS 风险并配 CSP，禁把令牌写进 URL。
- 跳转地址白名单校验，禁开放重定向。
- 敏感字段前端脱敏只是展示层，禁据此认为数据安全（见 `data-security-masking.md`）。
- 生产禁开 sourcemap 公开、禁 console 打印令牌/手机号/身份证。
- 依赖新增须走 `tooling-policy.md`（先问开发者），禁为一个小功能引入大包。

## 七、前后端同源四条（缺一即联调翻车）
1. **字段**：JSON 驼峰、DB 下划线，转换在服务端；前端不写下划线字段。
2. **错误码**：前端按 `code` 分支，与后端枚举同源，禁文本匹配。
3. **分页**：请求 `{pageNum,pageSize,...}`，响应 `{list,total,pageNum,pageSize}`，禁自造结构。
4. **字典**：选项来自字典接口，前端只做 label 映射，禁硬编码枚举数组。

## 八、可观测与降级
- 全局错误上报带 `traceId`、路由、用户标识（脱敏）、UA；禁上报请求体全量。
- 关键页面有骨架屏/本地缓存兜底；接口失败不白屏。
- 灰度开关由配置下发，禁前端硬编码 `if (env === 'prod')` 控制功能。

## 九、验收清单
1. 全项目仅一个请求出口，业务层无裸 `axios/fetch`。
2. `code` 分支覆盖 401/403/业务码/5xx/超时五类。
3. 无魔法色值/字号/间距；token 覆盖 ≥ 95% 视觉属性。
4. 无 `v-html`/`dangerouslySetInnerHTML` 渲染用户输入。
5. 页面筛选与分页可从 URL 还原。
6. 组件拆分阈值无违反；无"预判复用"的通用组件。
7. 生产包无 mock、无明文令牌日志。
8. 四态与 `ui-spec-first.md` 契约一致。

## 铁律与规则
- **IRON-32 页面规格先行**：无页面契约禁写页面代码；组件拆分阈值超限即 FAIL。
- **R25 页面密度**：单文件 ≤ 200 行、单组件数据源 ≤ 3、主操作 ≤ 5。
- 引用总纲：IRON-9、IRON-32、R25；配套 `stacks/web-by-framework.md`、`stacks/api-contract-http.md`、`common/performance-budget.md`。
