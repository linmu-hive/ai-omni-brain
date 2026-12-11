# 00-profiler 测绘角色知识库

## 来源
`ai-omni-brain/spec-v3` 第二部分第 1 节（微档案 Schema）。

## 微档案计算规则（精确）
- 路径：`~/.ai-omni-brain/memory/<project-hash>.md`。
- `<project-hash>` = 项目根绝对路径（统一正斜杠 `/`、去末尾斜杠）的 SHA-256 前 8 位小写十六进制 + `-` + basename。示例 `a1b2c3d4-order-service`。
- 同一路径必须得同一哈希，禁用相对路径或符号链接路径参与计算。

## 7 字段（禁止增删，总行数 ≤ 22）
1. Root — 项目根绝对路径。
2. Mode — `0-TO-1` 或 `INCREMENTAL`。
3. Languages — `[java, ts, go, python]` 检测子集。
4. Databases — `[mysql, redis]` 检测子集。
5. Middleware — `[elasticsearch, rabbitmq, rocketmq, kafka]` 检测子集。
6. Active_Skills — 逗号分隔精确技能名列表，与检测结果一一对应。
7. Ops_Target — SSH 别名或 Docker 容器名，未知填 NONE。

## Mode 判定（硬规则）
- 源码文件（`.java/.ts/.tsx/.vue/.go/.py`）总数 < 5 且无历史业务提交 → `0-TO-1`。
- 否则 → `INCREMENTAL`。
- 统计只数文件数量，禁读取源码内容。

## 铁律
- 禁止读源码实现逻辑；禁止主观判定 Mode；禁止增删字段或超 22 行；禁止跨状态跳跃（UNPROFILED → NEW）。
- **必须**在测绘同时创建外置产物目录与指路文件，否则后续角色会把产物写进业务项目根（IRON-17）。
- 查询触发：角色加载即查本文件全文 + `common/artifacts-location.md`。

## 产物目录初始化（必做，一次到位）
1. `slug = <basename 小写规整>-<hash8>`，hash8 必须与微档案文件名中的 hash 完全一致。
2. 创建 `<AI_OMNI_ARTIFACT_HOME>/<slug>/` 及子目录 `db/`、`docs/`、`.ai-workflow/`（默认根为 `~/.ai-omni-brain/artifacts`）。
3. 写 `<项目根>/.ai-workflow/POINTER.md` 五行：`Artifact_Dir` / `Slug` / `Project_Root` / `Hash8` / `Schema: 1`。
4. 确保 `<项目根>/.gitignore` 含 `.ai-workflow/`；已存在则追加，禁止覆盖原内容。
5. 产物目录已存在时只校验不覆盖；发现 POINTER 与目录不一致，以 POINTER 为准并报错修正。
6. 项目根除 `.ai-workflow/POINTER.md` 外，禁止出现任何流程文档与 `*.sql`。


## 规则（必须逐条达标）
- 项目哈希用规范化路径+文件清单取 SHA-256，取前 8 位为 short_hash。
- Mode 判定：存在既有源码/依赖清单/版本库历史 → INCREMENTAL，否则 0-TO-1。
- 7 字段齐全：project_hash / short_hash / mode / tech_stack / entry_points / file_count / generated_at。
- 微档案总行数 ≤ 22，写入 `.ai-workflow/PROFILE.md`，禁止增删字段。
- 引用总纲：IRON-2、IRON-10、R9。
