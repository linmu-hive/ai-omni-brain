# 跨智能体与跨会话记忆同步协议（IRON-24 / R17）

解决问题：同一项目被 Codex / Cursor / WorkBuddy / Qwen 等多个智能体接手时，**记忆不同步 → 用旧状态覆盖新事实**。本协议规定唯一序号源、运行状态可见、部分同步与等待机制。

## 一、目录结构（全部在用户主目录，不进业务项目）

```
~/.ai-omni-brain/
├── memory/
│   ├── SYNC_BUS.md                     全局唯一序号源（写者须递增 Seq）
│   ├── <hash8>-<name>.md               项目微档案（7 字段，已有）
│   └── shards/<hash8>.md               项目记忆分片（跨智能体共享事实，追加式）
├── agents/<agent_id>.state             每个智能体的运行状态与已读序号
├── sessions/<hash8>__<agent_id>__<YYYYMMDD-HHmm>.md   会话交接摘要
└── artifacts/<slug>/                   交付产物
```

`agent_id` 固定取值：`workbuddy` / `codex` / `cursor` / `qwen`（新增端必须先登记再使用）。

## 二、SYNC_BUS.md 格式（单文件，≤ 12 行）

```markdown
# Sync Bus
- **Seq**: `42`
- **Last_Writer**: `codex`
- **Updated_At**: `1765500000`
- **Pending_Writers**: `NONE`
- **Shards**: `demo-a1b2c3d4, other-9f8e7d6c`
```

- `Seq` 单调递增，任何写者写前先读、写后 +1，禁止回退或复用。
- `Pending_Writers`：正在写但未完成的 agent 列表（逗号分隔），为空填 `NONE`。

## 三、agent state 格式（每智能体一个文件，≤ 10 行）

```markdown
# Agent State
- **Agent_ID**: `workbuddy`
- **State**: `IN_CR`
- **Task_ID**: `TASK-01`
- **Seen_Seq**: `40`
- **Heartbeat_At**: `1765500000`
- **Hold_Lock**: `NONE`
```

`Hold_Lock` 填 `<hash8>:<task_id>` 或 `NONE`；`Heartbeat_At` 每轮更新，超 900s 未更新视为离线（可抢占）。

## 四、记忆分片 shard 格式（追加式，禁止改历史行）

```markdown
# Shard: demo-a1b2c3d4
- seq=41 agent=codex task=TASK-01 fact=订单查询改为走主键索引 evidence=SELF_VERIFY.md#L12 supersedes=NONE
- seq=42 agent=workbuddy task=TASK-01 fact=补充空值返回空对象 evidence=QA_REPORT.md#TC-002 supersedes=NONE
```

每条一行，六字段固定；`supersedes` 填被推翻的 seq 或 `NONE`。**只允许追加**，禁止修改或删除历史条目（可追溯性，IRON-10）。

## 五、进入任务前的同步五步（强制，缺步禁止执行）

1. 读 `SYNC_BUS.md` → 记 `BUS_SEQ`、`Pending_Writers`。
2. 读本端 `agents/<agent_id>.state` → 记 `MY_SEQ = Seen_Seq`。
3. **比较**：
   - `BUS_SEQ == MY_SEQ` → 记忆最新，继续。
   - `BUS_SEQ > MY_SEQ` → 必须同步后再执行（见第六节）。
   - `BUS_SEQ < MY_SEQ` → 异常（总线被回退），立即停，登记 `Blocking_Issues`，禁止写入。
4. **检查写者**：`Pending_Writers` 含他人 → 输出 `[WAIT_SYNC] <agent> 正在写 shard，等待其 Seq 落定（当前 BUS_SEQ）`，挂起不写。
5. **检查锁**：目标项目 `Hold_Lock` 被他人持有且心跳未超时 → 输出 `[LOCKED]` 并挂起（IRON-2）。

## 六、同步策略（可部分同步）

| 策略 | 触发条件 | 动作 |
| :--- | :--- | :--- |
| `SYNC_FULL` | 首次接手该项目，或落后 > 50 条 | 读 `shards/<hash8>.md` 全文 + 微档案 + `CONTEXT_BUS.md` |
| `SYNC_PARTIAL` | 落后 ≤ 50 条，或只需本项目 | 只读本项目 shard 中 `seq > MY_SEQ` 的条目（`awk` 过滤），不读其他项目 shard |
| `SYNC_SKIP` | `BUS_SEQ == MY_SEQ` | 不读 shard，直接用 `CONTEXT_BUS.md` 的物理状态 |

部分同步命令（零依赖）：
```sh
awk -v s="$MY_SEQ" 'match($0,/seq=([0-9]+)/,m){ if (m[1]+0 > s) print }' ~/.ai-omni-brain/memory/shards/<hash8>.md
```

**同步只解决"知道发生过什么"，状态真相仍以物理重读 `CONTEXT_BUS.md` 为准**（IRON-10）。冲突时以 BUS 为准并记入 shard（`supersedes`）。

## 七、写入收尾（每轮必须）

1. 追加 shard 一行，`seq` = 新序号，`evidence` 指向真实文件与章节。
2. `SYNC_BUS.Seq` = 新序号，`Last_Writer` = 本端，`Updated_At` = 当前秒。
3. 更新本端 `Seen_Seq` = 新序号，`Heartbeat_At` = 当前秒，`Hold_Lock` = `NONE`。
4. 写 `sessions/<hash8>__<agent>__<时间>.md` 交接摘要（≤ 12 行）：当前状态、完成任务、下一步、未决问题、必须读的文件。

禁止跳过第 1、3 步——否则下一棒必然读到旧记忆。

## 八、冲突消解（两会话/两智能体写了矛盾事实）

1. 两条 shard 并存，不删任何一条。
2. 优先级：**物理证据（`evidence` 可打开且内容一致）> 时间更新（`Updated_At` 大）> 经验判断**。
3. 败方追加一条 `supersedes=<胜方 seq>` 的记录，说明被推翻原因。
4. 无法判定 → 写 `REFEREE.md` 走三方裁决（IRON-20），禁止各改各的。

## 九、规则（R17）

- R17-1 一个项目一个 shard（按 `hash8` 分片），禁止跨项目混写。
- R17-2 agent state 必须真实：`State` 与 `CONTEXT_BUS.Current_State` 不一致时以 BUS 为准并立即修正 state。
- R17-3 心跳超 900s 视为离线；离线者的 `Hold_Lock` 可被抢占，但抢占必须先写入 shard 说明。
- R17-4 shard 条目必须含 `evidence`，无证据的事实禁止写入（`evidence=NONE` 仅允许用于"开始/结束"类事件）。
- R17-5 禁止把凭据、用户隐私、完整日志正文写进 shard；只写结论与证据路径。
- R17-6 跨会话接手时，第一句必须声明：`[MEMORY_SYNC] BUS_SEQ=x MY_SEQ=y 策略=SYNC_PARTIAL 已同步 n 条`。

## 十、违反后果

- 未同步就用旧记忆执行 → `IRON-24` 违规，本轮所有写入作废，必须回滚并重做。
- 修改或删除 shard 历史行 → `IRON-10` 违规，判可追溯性破坏，交付 FAIL。
- 多端并写不递增 Seq → 判并发污染，冻结写入并要求人工重建 `SYNC_BUS.md`。
- 校验器：横切 `IRON-24` 检查——`SYNC_BUS.md` 存在时，本端 `Seen_Seq` 落后 `Seq` 超过 0 即提示 `[COND]`，落后且已产生新 shard 条目则 FAIL。
