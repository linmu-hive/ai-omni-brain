# MCP 治理规范（IRON-25 / R18）

来源锚定：MCP 官方规范（tools / resources / prompts 三类能力与权限边界）、最小权限原则（PoLP）、OWASP LLM Top 10（凭据泄露与工具滥用）。本规范只管"接入与治理"，不写具体 server 实现。

## 一、适用边界

- 命中即适用：新增/修改/删除 MCP server、配置权限与凭据、排查 MCP 工具失败、审计第三方工具链、把外部系统接入智能体。
- 不适用：普通库依赖安装（走 `tooling-policy.md`）、HTTP API 直接调用（走架构契约）。

## 二、铁律

1. **先问后接（IRON-11 延伸）**：任何新 MCP 接入前必须向开发者确认四要素——**用途、数据范围、权限级别、凭据来源**。缺一不得接入，禁止"先装上试试"。
2. **凭据零落库**：token / secret / 连接串只允许存在环境变量或系统密钥库（Windows 凭据管理器、macOS Keychain）。禁止写进仓库、产物目录、`*.md`、`mcp.json` 明文、日志、对话正文。发现即判 `IRON-8` + `IRON-25` 双违规。
3. **最小权限**：默认只授只读能力。写操作（create/update/delete/publish/deploy）必须逐条登记并说明业务必要性；禁止一次性授管理员或全库写权限。
4. **工具白名单**：只登记实际使用的 tool；未登记的 tool 禁止调用。禁止"全量暴露"第三方 server 的全部工具。
5. **可撤销**：任一 MCP 必须有明确退役方式（删配置 → 吊销凭据 → 记录时间与操作人），无退役方案的接入不合格。
6. **失败可降级**：MCP 不可用时必须有降级路径（读缓存 / 明确报错 / 人工介入），禁止静默吞掉工具错误后编造结果。

## 三、必产出：`<Artifact_Dir>/MCP_REGISTRY.md`

七列，缺列不合格：

| 列 | 内容 | 示例 |
| :--- | :--- | :--- |
| `Name` | 唯一标识 | `sheetagent` |
| `Purpose` | 一句话用途 + 不做什么 | 读表格数据；不改格式 |
| `Transport` | stdio / http / sse | `stdio` |
| `Tools_Allowed` | 白名单，逗号分隔 | `read_table,search_data` |
| `Permission` | `READ` / `READ_WRITE` / `ADMIN` | `READ` |
| `Credential_Source` | 环境变量名或密钥库条目（**只写名字，不写值**） | `env:MCP_SHEET_TOKEN` |
| `Owner` | 责任人 | `dev@team` |

另附「退役记录」小节：`Name / Retired_At / Revoked / Note`。

## 四、接入五步（缺步不合格）

1. 四要素确认（用途/数据范围/权限/凭据来源）→ 写入 `MCP_REGISTRY.md` 草稿。
2. 权限定级：默认 `READ`；需写操作逐条说明。
3. 凭据外置：写环境变量名，值由开发者本机设置；验证 `echo $ENV_NAME` 只显示掩码。
4. 连通性冒烟：只调用 1 个只读 tool，记录输入/输出摘要与耗时。
5. 失败演练：断开 server，确认错误可见且能降级；把演练结果写进 `SELF_VERIFY.md` 或 `docs/mcp-*.md`。

## 五、审计与留痕

- 每次写操作调用必须留痕：`时间 / 调用方 agent / tool / 目标 / 结果 / 是否可回滚`，写 `<Artifact_Dir>/docs/mcp-audit-<date>.md`。
- 每轮交付结束复查：是否出现新的未登记 MCP、是否有凭据被写进文件、白名单外调用。
- 跨智能体共用 MCP 时，凭据归属与权限在 `MCP_REGISTRY.md` 的 `Owner` 唯一，禁止各自复制一份凭据。

## 六、规则（R18）

- R18-1 命名：`mcp__<server>__<tool>` 保持原样，登记表用 `<server>` 名对齐。
- R18-2 一个 server 一个用途；用途超过一句话说明拆成两个 server。
- R18-3 禁止在 MCP 参数里放通配符范围（如全库、全表、全租户）；必须显式限定。
- R18-4 超时与重试：调用超时 ≤ 30s，重试 ≤ 2 次，写操作禁止自动重试（防重复写入）。
- R18-5 输出体积：单次返回 > 1MB 必须分页或裁剪，禁止把全量数据灌进上下文。
- R18-6 只读 server 不得申请写 scope；发现 scope 与用途不符判权限越界。

## 七、违反后果

- 凭据出现在任何文件 → 立即轮换凭据 + 删除文件 + 记 `IRON-8` 违规，交付判 FAIL。
- 未登记 MCP 或白名单外调用 → `IRON-25` 违规，CR 打回。
- 无退役方案 / 无降级路径 → 接入判不合格，禁止上生产。
- 权限越界（只读用途申请写权限）→ 判 `IRON-25` 违规并要求重新定级。
- 校验器：`B9-MCP` 分支检查 `MCP_REGISTRY.md` 七列齐全，并扫描 `sk-`、`ghp_`、`AKIA`、`password=`、`token=` 等凭据指纹，命中即 FAIL。
