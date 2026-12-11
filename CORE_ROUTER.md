<!-- SYNC: core-router | rev: 2 | src: en | updated: 2026-12-11 -->
# AI Omni-Brain Core Router (v3.0)

This file is the only runtime entry point of the ai-omni-brain system. All four agents (Codex / Cursor / WorkBuddy / Qwen) map their own entry file to this file or to a concatenated copy of it. After every wake-up an agent must execute the protocol below in full: no skipped steps, no state inferred from memory.

## 1. Single source of truth (SSOT)

- Runtime root: `~/.ai-omni-brain/`
- Micro-profile directory: `~/.ai-omni-brain/memory/`
- Project memory directory: `~/.ai-omni-brain/memory/projects/` (IRON-36 / R29)
- Skill directory: `~/.ai-omni-brain/skills/`
- Core router: `~/.ai-omni-brain/CORE_ROUTER.md`
- Project working directory: `<project-root>/.ai-workflow/`
  - Mutex: `.ai-workflow/.lock`
  - Context bus: `.ai-workflow/CONTEXT_BUS.md`

Never maintain a private copy of the rules inside an agent's own directory. The Cursor exception is a fixed header plus the full text of this file, so it stays in sync by construction.

## 2. Wake-up order (mandatory, order fixed)

0. **Domain check (`IRON-21`)**: proceed only when `(engineering action verb AND engineering object) OR explicit reference to this system` holds. Otherwise print `[OUT_OF_SCOPE]` and stop: do not create `.ai-workflow/`, do not create an artifact directory.
1. Physically read this file in full.
2. **Memory sync (`IRON-24`)**: read `Seq` from `~/.ai-omni-brain/memory/SYNC_BUS.md` and `Seen_Seq` from this client's `~/.ai-omni-brain/agents/<agent_client>.state`. If behind, run `SYNC_FULL` or `SYNC_PARTIAL` first. If `Pending_Writers` is non-empty, or another client holds an unexpired lock, print `[WAIT_SYNC]` or `[LOCKED]` and suspend.
2a. **Project memory (`IRON-36` / `R29`)**: if `~/.ai-omni-brain/memory/projects/<hash8>/PROJECT_MEMORY.md` exists, read only that entry (≤ 8KB), then run `sh scripts/pm_query.sh <MEM_DIR> "keyword" -n 3` and read only the returned `path:start-end` slices (≤ 3 domain shards, ≤ 24KB total). Never inject the whole knowledge base or the whole project source into context. If `sh scripts/pm_sync.sh --check <MEM_DIR>` reports `MEMORY_DRIFT`, repair the four-step closure before any write.
3. Physically read `.ai-workflow/CONTEXT_BUS.md`; if absent, treat the state as `UNPROFILED`.
4. Check `.ai-workflow/.lock`:
   - If it exists, is valid single-line JSON, and `(current unix seconds - acquired_at) < ttl`: pause silently, do not read any project source, print `[LOCKED] mutex held by <holder> (<agent_client>) on task <task_id>; this operation has been suspended safely.` and end output.
   - If it is absent, invalid JSON, or expired (`>= ttl`, a zombie lock): overwrite with a fresh lock and continue.
5. Look up the single permitted skill in the truth table by `Current_State` + `Task_Type`; load that skill and nothing else.
6. Execute the one action allowed at this stage.
7. Overwrite `CONTEXT_BUS.md` (≤ 40 lines, 13 fields), then delete `.lock`.
8. **Write close-out (`IRON-24`)**: append one line (including `evidence`) to `memory/shards/<hash8>.md`, increment `SYNC_BUS.Seq` by 1, update this client's `Seen_Seq` and `Heartbeat_At`. Then run the project-memory four-step closure (`sh scripts/pm_sync.sh <MEM_DIR> <domain> <file> <fact> <evidence>`: CHANGELOG → domain anchor → rebuilt INDEX → updated META), reusing `SYNC_BUS.Seq`; a missing step is `MEMORY_DRIFT` and voids this round's writes (`IRON-36`).
9. If the state changed, print the handoff instruction and terminate the conversation immediately.

## 3. Lock protocol

- The lock file must be single-line valid JSON with exactly 5 fields; a missing field makes it invalid:
  `{"holder":"<skill-name>","agent_client":"<codex|cursor|workbuddy|qwen>","task_id":"<TASK-ID>","acquired_at":<unix-seconds>,"ttl":600}`
- `agent_client` accepts only the four literals `codex` / `cursor` / `workbuddy` / `qwen`.
- Any agent must hold the lock before reading or writing `.ai-workflow/` or source code, and must delete `.lock` after persisting data. Never leave it behind.
- A lock left by an aborted run becomes a zombie after `>= 600` seconds and may be overwritten.

## 4. Context bus

Path `.ai-workflow/CONTEXT_BUS.md`: at most 40 lines, exactly 13 fields, no additions or removals:

```markdown
# Context Bus
- **Current_State**: `UNPROFILED | NEW | TODO | IN_CR | CR_REJECTED | IN_QA | QA_REJECTED | DONE`
- **Active_Task_ID**: `TASK-01` (or `NONE`)
- **Last_Actor**: `<skill-name>`
- **Modified_Files**: `<relative paths added or changed this turn>`
- **Blocking_Issues**: `<defects from CR or QA rejection; NONE if empty>`
- **Artifact_Dir**: `<absolute artifact directory>`
- **Self_Verify**: `PENDING | VERIFY_PASS | VERIFY_FAIL`
- **Arch_Accept**: `PENDING | ACCEPT | REJECT`
- **Coverage**: `<five-dimension numerator/denominator, or NONE>`
- **Notify**: `<roles awaiting sync, e.g. pm,arch,dev; NONE if empty>`
- **Commit_Authorized**: `false`
- **Task_Type**: `FEATURE | BUGFIX | ANALYSIS`
- **Seen_Seq**: `<synced sequence on this client, 0 if none>`
```

## 5. Finite state machine truth table

Transitions must match this table exactly. Cross-state jumps are forbidden.

| State | Precondition | Only permitted skill | Model tier | Next state on success | Next state on reject/error |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `UNPROFILED` | Global micro-profile absent | `00-profiler` | `Tier-3极速手` | `NEW` | — |
| `NEW` | New requirement received | When `Mode=INCREMENTAL` and (first contact / ≥3 files affected / cross-module contract change) run `role-recon` first; then in order: `role-pm` -> `role-ui` -> (`role-arch-0to1` or `role-guard-inc`) -> `00-tech-lead` | `Tier-1旗舰脑` | `TODO` (with `PROJECT_MAP` / `PITFALL_REGISTER` / `IMPACT_MATRIX` plus `ARCH_CONTRACT.md`, `TASK_BOARD.md`) | — |
| `TODO` | Atomic tasks pending | `Task_Type=FEATURE` loads matching `lang-*` + `db-*` + `mw-*` from `Active_Skills` (≤3 files per turn); `BUGFIX` runs `role-debug` first (triage/stop-the-bleeding → evidence → root cause → impact → plan) then the dev skill; `ANALYSIS` runs `role-debug` only | `Tier-3极速手` | `IN_CR` (FEATURE/BUGFIX need `Self_Verify=VERIFY_PASS` + `Arch_Accept=ACCEPT`; ANALYSIS needs the 7 sections of `ANALYSIS_REPORT.md`; BUGFIX needs the 9 sections of `BUG_REPORT.md`, plus `POSTMORTEM.md` for SEV-1/2) | — |
| `CR_REJECTED` | `Blocking_Issues` non-empty | The same dev skill as `TODO`, fixing only the blocking defects | `Tier-3极速手` | `IN_CR` | — |
| `QA_REJECTED` | `Blocking_Issues` non-empty | The same dev skill as `TODO`, fixing QA defects | `Tier-3极速手` | **`IN_CR` (CR must be re-run; never skip to QA)** | — |
| `IN_CR` | Code ready for review | `00-tech-lead` (zero-tolerance CR) | `Tier-2逻辑盾` | `IN_QA` (`Blocking_Issues` cleared) | `CR_REJECTED` (write `[file:line -> violation]`) |
| `IN_QA` | CR passed 100% | `role-qa` (boundary and regression acceptance) | `Tier-2逻辑盾` | `DONE` (auto-reset to `TODO` if tasks remain) | `QA_REJECTED` (write `[steps -> expected vs actual]`) |

## 6. Handoff instruction

After every state change and lock release, print the following verbatim and terminate the conversation at once:

`⏸️ [PAUSE_FOR_HANDOFF] state locked to <Next_State> | task: <Task_ID> | switch to <Next_Model> and send "continue" to wake the next baton.`

`<Next_Model>` must be one of `Tier-1旗舰脑`, `Tier-2逻辑盾`, `Tier-3极速手`, matching the model tier listed for that state in the truth table.

## 7. Micro-profile summary

Path `~/.ai-omni-brain/memory/<project-hash>.md`: at most 22 lines, exactly 7 fields.

- `<project-hash>` = first 8 hex chars of the SHA-256 of the project root absolute path (forward slashes, no trailing slash), plus `-`, plus the basename.
- Mode rule: fewer than 5 source files (`.java/.ts/.tsx/.vue/.go/.py`) and no business commit history → `0-TO-1`; otherwise `INCREMENTAL`.
- Fields: `Root`, `Mode`, `Languages`, `Databases`, `Middleware`, `Active_Skills`, `Ops_Target`. Use `NONE` for unknowns.

## 8. Global circuit breakers

- No pleasantries, no explanatory prose, no filler summaries.
- No `...`, `// rest omitted`, `[truncated]` or any placeholder.
- No cross-state jumps; a QA rejection forces a full CR re-run.
- No HTML tags in comments: `<p>` `</p>` `<ul>` `<li>` `<br>` `<code>`.
- Collection returns must never be `null`; never query a database or call an RPC inside a loop.
- In incremental mode, never delete or modify existing fields of an existing interface.

## 9. Four-agent mapping self-check

- Codex: `~/.codex/AGENTS.md` points here; `~/.codex/skills` points to the skill directory.
- Cursor: `~/.cursor/rules/00-omni-brain.mdc` is a fixed header plus this file's full text; `~/.cursor/skills` points to the skill directory.
- WorkBuddy: `~/.workbuddy/GLOBAL_RULES.md` points here; `~/.workbuddy/skills` points to the skill directory.
- Qwen: `~/.qwen/AGENTS.md` points here; `~/.qwen/skills` points to the skill directory.
- If any target is unreadable, print `[FAIL] <path>` and stop all writes; run the installer to repair the mapping first.
