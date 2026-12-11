# 产物外置目录规范（IRON-17）

## 一、为什么必须外置

流程产物（PRD、UI 规格、架构契约、任务板、验收报告、自验记录、SQL 迁移、临时文档）一旦写进业务项目根目录，就会被 `git add .` 顺带提交，污染业务仓库与提交历史，事后清理成本极高。因此：**业务项目根目录只放源码与项目自身必需配置，流程产物一律外置**。

## 二、目录布局（唯一合法布局）

根目录由环境变量 `AI_OMNI_ARTIFACT_HOME` 决定，未设置时默认 `~/.ai-omni-brain/artifacts`。

```
<AI_OMNI_ARTIFACT_HOME>/<slug>/
├── PRD.md               产品需求（role-pm）
├── UI_SPEC.md           UI/UX 规格（role-ui）
├── ARCH_CONTRACT.md     架构契约（role-arch-0to1 / role-guard-inc）
├── SCHEMA.md            数据表设计（0-TO-1 必产）
├── TASK_BOARD.md        任务板（00-tech-lead）
├── SELF_VERIFY.md       开发自验记录（lang-* / db-* / mw-*）
├── ARCH_ACCEPT.md       架构预验收记录（架构角色）
├── QA_REPORT.md         测试验收报告（role-qa）
├── REFEREE.md           冲突裁决书（仅发生产品/测试冲突时产出）
├── db/                  全部 *.sql（DDL / 迁移 / 修复脚本 / 初始化数据）
├── docs/                其他过程文档（排障记录、评审纪要、临时说明）
└── .ai-workflow/
    ├── CONTEXT_BUS.md   上下文总线
    ├── TRACE.md         执行轨迹
    └── .lock            互斥锁
```

## 三、slug 生成规则（必须与微档案 hash 同源）

1. `basename`：项目根目录名转小写，非 `[a-z0-9]` 字符逐个替换为 `-`，连续 `-` 折叠为一个，去掉首尾 `-`；结果为空则用 `project`。
2. `hash8`：项目根**绝对路径**（统一正斜杠、去尾斜杠）的 SHA-256 前 8 位小写十六进制。
3. `slug = <basename>-<hash8>`，与 `~/.ai-omni-brain/memory/<hash8>-<basename>.md` 的 hash 必须一致。

生成命令（任选其一，必须在项目根执行一次并落盘 POINTER）：

```sh
# macOS / Linux / Git Bash
ROOT_ABS=$(cd "$1" && pwd | sed 's#\\#/#g; s#/*$##')
H8=$(printf '%s' "$ROOT_ABS" | sha256sum | cut -c1-8)
BASE=$(basename "$ROOT_ABS" | tr 'A-Z' 'a-z' | sed 's/[^a-z0-9]/-/g; s/--*/-/g; s/^-//; s/-$//')
: "${BASE:=project}"
ART="${AI_OMNI_ARTIFACT_HOME:-$HOME/.ai-omni-brain/artifacts}/$BASE-$H8"
mkdir -p "$ART/db" "$ART/docs" "$ART/.ai-workflow"
```

```powershell
# Windows PowerShell 5.1+
$abs = (Resolve-Path $Root).Path.Replace('\','/').TrimEnd('/')
$sha = [System.Security.Cryptography.SHA256]::Create()
$h8  = (-join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($abs)) | % { $_.ToString('x2') })).Substring(0,8)
```

## 四、项目根唯一允许残留：`.ai-workflow/POINTER.md`

项目根**只允许**存在一个指路文件，用于让任何智能体在不知道 slug 的情况下定位产物目录。格式固定为纯文本 `Key: Value` 五行，禁止表格、禁止 JSON、禁止放进代码块：

```
Artifact_Dir: <产物目录绝对路径>
Slug: <basename-hash8>
Project_Root: <项目根绝对路径>
Hash8: <hash8>
Schema: 1
```

同时必须保证 `.gitignore` 含 `.ai-workflow/`（或 `.ai-workflow/*`），使 POINTER 永远无法被提交。二者缺一即违反 IRON-17。

解析顺序（智能体与校验器一致）：
1. 读 `<项目根>/.ai-workflow/POINTER.md` 的 `Artifact_Dir:` 行 → 命中即用。
2. 未命中 → 在 `AI_OMNI_ARTIFACT_HOME` 下查找后缀为 `-<basename>` 的目录 → 命中即用并补写 POINTER。
3. 仍未命中 → 视为工作流未启动，先由 `00-profiler` 建目录与 POINTER，禁止退化为写项目根。

## 五、明令禁止（违反即 FAIL）

- 在项目根或任意源码子目录写 `PRD.md`、`UI_SPEC.md`、`ARCH_CONTRACT.md`、`SCHEMA.md`、`TASK_BOARD.md`、`SELF_VERIFY.md`、`ARCH_ACCEPT.md`、`QA_REPORT.md`、`REFEREE.md`、`CONTEXT_BUS.md`、`TRACE.md`。
- 在项目内新建任何 `*.sql`（建表、改表、迁移、修数、初始化）。全部落 `db/`，命名 `V<序号>__<用途>.sql` 或 `<用途>_<yyyymmdd>.sql`。
- 把执行输出、dump、日志、截图直接写入项目根；需要留存则写 `docs/` 并在文件名带任务号。
- 用 `git add .` / `git add -A` 代替精确路径（叠加 IRON-13 默认禁提交）。

## 六、例外条款（唯一）

项目**本身已存在**迁移机制（Flyway `src/main/resources/db/migration`、Liquibase changelog 等）且用户明确要求入库时：必须在 `ARCH_CONTRACT.md` 登记例外条目，写明框架、路径、命名规范与回滚方式，并在 `TASK_BOARD.md` 对应任务标注「迁移入库豁免」。未登记即视为违规。即使豁免，`SCHEMA.md` 与设计说明仍留在产物目录，不得入库。

## 七、职责

- `00-profiler`：首次测绘时创建产物目录、`db/`、`docs/`、`.ai-workflow/` 与 POINTER，并写入 `.gitignore` 条目。
- 全部角色：写入任何产物前先解析 `Artifact_Dir`，禁止使用项目根相对路径。
- `00-tech-lead`（CR）与 `role-qa`：必须核查项目根无产物残留，发现即打回并附路径。
