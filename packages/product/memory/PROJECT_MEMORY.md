# Project Memory 入口模板

> 由 `sync_packages` 从 `templates/memory/` 同步生成，包内副本禁手改。运行态入口写在 `~/.ai-omni-brain/memory/projects/<hash8>/PROJECT_MEMORY.md`，≤ 8KB（R29-1）。

- **Project**: <名称> | **Mode**: <0-TO-1|INCREMENTAL> | **Stack**: <封闭枚举值>
- **Hash8**: `xxxxxxxx` | **Seq**: `0` | **Updated_At**: `0`
- **Domains**: <见本包 memory/DOMAINS.txt>
- **Entry**: <入口文件相对路径> | **Contract**: <契约文件相对路径>
- **Conventions**: 枚举 / DTO / GET+POST / 逻辑删除（逐条可判定，禁「尽量/适当」）
- **Recent**: （最近 5 条：seq=<n> domain=<域> fact=<结论>）
- **Load_Budget**: 入口 8KB / 域片 3×8KB / 总量 24KB

加载协议：新会话先读本文件 → `pm_query.sh` 命中 ≤ 3 域片 → 只读 `路径:起行-止行`；禁整库注入（IRON-36 / R29）。
