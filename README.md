<!-- SYNC: readme | rev: 5 | src: en | updated: 2026-12-11 -->
# ai-omni-brain

![skills](https://img.shields.io/badge/skills-22-blue)
![iron rules](https://img.shields.io/badge/iron_rules-36-critical)
![knowledge shards](https://img.shields.io/badge/knowledge_shards-69-informational)
![runtime deps](https://img.shields.io/badge/runtime_deps-0-brightgreen)
![validators](https://img.shields.io/badge/validators-2_native-success)
![PRs](https://img.shields.io/badge/PRs-welcome-brightgreen)

**Role-based SDLC skills for AI coding agents**: an 8-state FSM, 36 iron rules, 69 knowledge shards, two synced bundles, a two-level retrieval index, and two native validators that refuse to let a stage be skipped. Zero runtime dependencies — every rule is plain Markdown, every check is POSIX `sh` or Windows PowerShell.

[中文说明](README.zh-CN.md) · [Install](INSTALL.md) · [Router](CORE_ROUTER.md) · [Iron rules](skills/ai-omni-brain-sre/references/knowledge-convergence.md)

## Why this exists

AI agents write code fast and skip steps even faster. The failure is rarely a syntax error — it is a **skipped stage**: no PRD, no impact analysis, tests that pass because they never ran, a "fix" that broke three callers.

| What usually happens | What this repo enforces instead |
| :--- | :--- |
| Agent jumps from prompt to code | 3 stages, 8 states, one allowed action per turn |
| "Tests pass" with no artifact on disk | `IRON-10`: no physical file, no PASS verdict |
| Review is a vibe check | Zero-tolerance CR: violations must cite `[file:line -> rule]` |
| Bug "fixed" by restarting | `IRON-26`: stop the bleeding first, ban destructive evidence loss |
| Editing legacy code you never read | `IRON-27`: recon produces 3 artifacts before any source change |
| English README drifts from the Chinese one | `IRON-28`: paired files, equal `rev`, structurally equivalent |

Every rule above is machine-checked. The validator prints one verdict per branch and exits `1` on the first violation.

## Architecture

```mermaid
flowchart LR
    U["User request"] --> G{"Domain match?<br/>IRON-21"}
    G -- "no" --> N["OUT_OF_SCOPE<br/>no files created"]
    G -- "yes" --> P["00-profiler<br/>micro-profile + Mode"]
    P --> D["Stage 1 · Define<br/>pm / ui / arch / tech-lead"]
    D --> B["Stage 2 · Build<br/>lang / db / mw skills"]
    B --> V["Self-verify<br/>+ arch pre-accept"]
    V --> C["Stage 3 · Assure<br/>CR then QA then REFEREE"]
    C --> F["DONE"]
    B --> R["role-recon<br/>recon before legacy edits"]
    C -.-> S["showcase / growth<br/>bilingual docs"]
```

Three properties make it enforceable rather than aspirational:

- **One action per turn.** Each wake-up performs exactly one FSM-permitted step, writes the artifact, then hands off and stops.
- **Artifacts are physical evidence.** A verdict without a file on disk is rejected by design.
- **Rules are addressed, not remembered.** Every role loads exactly one knowledge shard by lookup, never from memory.

## Quick start

### Windows

```powershell
cd D:\ai-omni-brain
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### macOS / Linux

```bash
cd /path/to/ai-omni-brain
bash install.sh
```

The installer creates `~/.ai-omni-brain` as the single source of truth, links 23 skill directories into the agent skill folder, maps `CORE_ROUTER.md` to Codex / Cursor / Qwen entry files, and appends `.ai-workflow/` to your global gitignore. Manual steps: [INSTALL.md](INSTALL.md).

## Repository layout

```
ai-omni-brain/
├── CORE_ROUTER.md                 Unified entry for Codex / Cursor / WorkBuddy / Qwen
├── install.sh                     POSIX installer (macOS / Linux / Git Bash / WSL)
├── install.ps1                    Windows installer (PowerShell 5.1+)
├── README.md                      English (authoritative)
├── README.zh-CN.md                Chinese mirror, same structure
├── docs/REPO_PRESENTATION.md      About copy, Topics, badges, fact sheet
├── docs/GROWTH_DRAFTS.md          Launch copy: About, Codex, Reddit, V2EX (local only)
└── skills/
    ├── ai-omni-brain-sre/         Meta skill: orchestration + knowledge base + validators
    │   ├── SKILL.md
    │   ├── references/            FSM, schemas, iron rules, 69 shards
    │   └── scripts/               validate_pipeline.sh / validate_pipeline.ps1
    ├── 00-profiler/               Micro-profile and Mode detection
    ├── 00-tech-lead/              Task split, zero-tolerance CR, pre-accept
    ├── role-pm/                   PRD, state transitions, AC-IDs
    ├── role-ui/                   UI spec, four states, anti-double-submit
    ├── role-arch-0to1/            Greenfield architecture and data model
    ├── role-guard-inc/            Incremental guard: reuse, compatibility, perf
    ├── role-recon/                Legacy recon: map, pitfalls, impact, baseline
    ├── role-debug/                Triage, evidence, root cause, postmortem
    ├── role-github-showcase/      README, About, Topics, layout
    ├── role-github-growth/        Launch posts, titles, truth table
    ├── role-qa/                   Test design, 100% coverage, referee
    ├── lang-java-core/            Java (Alibaba p3c)
    ├── lang-java-comment/         Java comment intent
    ├── lang-ts-core/              TypeScript
    ├── lang-ts-comment/           TypeScript comment intent
    ├── lang-go-core/              Go (uber-go)
    ├── lang-python-core/          Python (google style)
    ├── db-mysql-redis/            MySQL / Redis
    ├── mw-es-mq/                  Elasticsearch / message queue
    ├── ops-ssh-log/               Read-only remote triage
    ├── ops-deploy-audit/          Deploy audit and rollback
    ├── ops-mcp-governance/        MCP registry, credentials, retirement
    └── ops-github-showcase/       Repo facade wrapper
```

## The pipeline: 3 stages, 8 states

| Stage | State | Owner | Artifact |
| :--- | :--- | :--- | :--- |
| 1 · Define | `UNPROFILED` | `00-profiler` | Micro-profile, Mode |
| 1 · Define | `NEW` | `role-pm` → `role-ui` → arch → `00-tech-lead` | PRD, UI spec, arch contract, task board |
| 2 · Build | `TODO` | `lang-*` / `db-*` / `mw-*` | Code + intent comments |
| 2 · Build | `TODO` (verify) | Dev skill self-check | `SELF_VERIFY.md`, `VERIFY_PASS` |
| 2 · Build | `TODO` (pre-accept) | Arch roles | `ARCH_ACCEPT.md`, `ACCEPT` |
| 3 · Assure | `IN_CR` | `00-tech-lead` | CR record |
| 3 · Assure | `CR_REJECTED` | Dev skill | Fix, then back to `IN_CR` |
| 3 · Assure | `IN_QA` | `role-qa` | `QA_REPORT.md`, coverage 100% |
| 3 · Assure | `IN_QA` (conflict) | pm + arch + qa | `REFEREE.md` |
| 3 · Assure | `QA_REJECTED` | Dev skill | Fix, **must** re-enter `IN_CR` |
| Done | `DONE` | none | Acceptance report |

Cross-cutting branches run in any state: `B2-DIAG` (bugfix / analysis), `B9-MCP`, `B9-SHOWCASE`, `B9-GROWTH`, `B9-BILINGUAL`. The validator evaluates all 21 branches and prints one verdict each.

## Knowledge base routing

Load one shard, not the library. `INDEX.md` is the only always-loaded file; a hit maps an intent to exactly one shard.

```text
references/knowledge-base/INDEX.md      only always-loaded entry (< 7KB)
references/knowledge-base/ROUTER.md     per-role routing, fallback table
references/IRON-CARD.md                 one-line card for all 36 rules
```

69 shards, each under 8KB: 13 role shards, 9 stack shards, 9 testing shards (3 UI-testing + 1 requirement-trace), 29 common shards, 9 product/UI-spec shards (git, artifacts, self-verify, test trust, tooling, docs, comments, MCP, memory, project memory, encoding, security, retrieval index, incident response ×5, legacy recon ×4, open-source ×3). Shards are located by a two-level ordered index (`scripts/kb_query.sh`) that returns `path:start-end`, so the agent reads the matching section instead of the whole file. A miss is a hard stop: the agent logs `Blocking_Issues: knowledge not covered` instead of improvising.

## The 36 iron rules

| Group | Rules | Enforced by |
| :--- | :--- | :--- |
| Flow integrity | `IRON-1` rework must re-enter CR · `IRON-2` lock before read/write · `IRON-10` no file no PASS | branch verdicts |
| Code hygiene | `IRON-3` no HTML in comments · `IRON-4` no null collections · `IRON-6` no `SELECT *` · `IRON-7` idempotent MQ | `B2-CODE` scan |
| Change safety | `IRON-5` no breaking existing fields · `IRON-15` reuse + compat + perf · `IRON-27` recon before legacy edits | `B1-RECON`, `B1-ARCH` |
| Evidence | `IRON-18` self-verify first · `IRON-19` arch pre-accept · `IRON-20` 4-way defect triage | `B2-VERIFY`, `B2-ACCEPT`, `B5-REF` |
| Delivery | `IRON-16` five-dimension 100% · `IRON-17` artifacts outside repo · `IRON-13` no commit by default | `B5-QA`, pollution scan |
| Docs & memory | `IRON-22` every doc has a diagram · `IRON-23` comments carry intent · `IRON-24` sync before write · `IRON-28` bilingual pairs · `IRON-30` zero mojibake (UTF-8, LF, no byte slicing) · `IRON-31` cross-platform output encoding · `IRON-36` project memory syncs on every edit | `B9-BILINGUAL`, `B9-ENCODING`, `B9-MEMORY` |
| Product surface | `IRON-32` page spec before code · `IRON-34` skills must be executable prose · `IRON-35` versioned Figma baseline for UI tests | `B1-UI` scan, `check_ui_baseline` |
| Tenancy | `IRON-33` tenant context from trusted source only · every query carries `tenant_id` | `B1-ARCH` scan |
| Operations | `IRON-26` stop bleeding before root cause · `IRON-25` credentials never on disk · `IRON-29` no remote publish | `B2-DIAG`, `B9-MCP`, `B9-GROWTH` |

Full text, violation consequences, and the 24-role × 65-item matrix: `references/knowledge-convergence.md`.

## Two dedicated bundles

The total library stays intact as the single source of truth. Two bundles are exported from it every time the sync runs — one for product/UI people, one for testing people. UI testing lives inside the testing bundle (Figma baseline, visual regression, a11y and cross-browser matrices), so there is no third standard to maintain.

```text
packages/manifest.tsv            sync manifest (TAB: source / bundle / destination)
packages/SYNC.md                 generated SHA256 record (52 entries)
packages/product/SKILL.md        product + UI spec bundle
packages/qa/SKILL.md             testing + UI-test bundle
packages/qa/references/ui-test/  UI testing chapter (6 shards)
packages/product/references/ui-design/  UI design spec chapter (5 shards)
packages/qa/references/qa-requirement-trace.md  requirement-to-result trace
scripts/sync_packages.sh         sync from total library
scripts/sync_packages.ps1        PowerShell equivalent
```

Bundle `references/` are byte-for-byte copies: never edit them by hand. Change the shard in the total library, register it in `manifest.tsv`, rerun the sync, then verify with `sh scripts/sync_packages.sh --check`. Missing, differing, or unlisted copies report `SYNC_DRIFT` and block delivery of that bundle. The installer runs the sync automatically.

Project memory (`IRON-36` / `R29`) is a separate mechanism from the cross-agent sync bus: each project gets a versioned, domain-partitioned memory under `~/.ai-omni-brain/memory/projects/<hash8>/`. Every edit must append a CHANGELOG line, a domain anchor, a rebuilt index and META — `scripts/pm_sync.sh --check` reports `MEMORY_DRIFT` otherwise. New sessions load only the entry index plus at most three domain slices via `scripts/pm_query.sh` (`path:start-end`), so context never overflows. The product and testing bundles each carry their own isolated domain mirrors.

## Artifacts never touch your repo

```
~/.ai-omni-brain/artifacts/<project>-<hash8>/     all workflow artifacts live here
├── PRD.md  UI_SPEC.md  ARCH_CONTRACT.md  SCHEMA.md  TASK_BOARD.md
├── SELF_VERIFY.md  ARCH_ACCEPT.md  QA_REPORT.md  REFEREE.md
├── db/*.sql                   DDL, migrations and data fixes stay out of your repo
└── .ai-workflow/              state, trace, lock

your-project/.ai-workflow/POINTER.md    the only residue: 5 keys, gitignored
```

A validator run then reports per-branch verdicts, cross-cutting iron-rule checks, and the next skill to load:

```text
[PASS] TODO          BUILD   dev:self-verify                SELF_VERIFY.md
[PASS] TODO          BUILD   arch:pre-accept                ARCH_ACCEPT.md
[PASS] IN_QA         ASSURE  role-qa                        QA_REPORT.md
[PASS] IRON-17  项目根零产物残留，产物位于外置目录
```

Reverse cases are rejected with exit code `1`: a missing `AC-xx` reference fails `B5-QA`; a conflict marker without `REFEREE.md` fails `B5-REF`; a `PRD.md` inside the repo root fails `IRON-17`; changed code without self-verify fails `B2-VERIFY`.

## Zero dependencies

| Component | Runtime |
| :--- | :--- |
| 22 skills, 69 shards, 2 bundles, all rules | **none** — plain Markdown |
| `install.ps1`, `validate_pipeline.ps1` | Windows PowerShell 5.1+ (built in) |
| `install.sh`, `validate_pipeline.sh` | POSIX `sh` + `awk` + `grep` (built in) |

There is not a single `.py` file in this repository. Python appears only as a *supported target language* in `stacks/python-google.md` and `skills/lang-python-core`.

## Bilingual by design

English is the authoritative file that agents execute; Chinese is the mirror a human reviews. Both carry a sync anchor `<!-- SYNC: slug | rev: n | src: en -->`, and the validator rejects a pair whose `rev` differs, whose heading counts differ, or whose code blocks are not byte-identical. Code, commands, paths, error codes and rule IDs are never translated. Cost of this discipline: one extra file per public document. Benefit: an agent and a reviewer can never be reading two different contracts.

## Limitations

- **Not a general assistant.** Chit-chat, translation, generic Q&A, and research are explicitly out of scope (`IRON-21`); the skill returns `[OUT_OF_SCOPE]` and creates nothing.
- **Not a code generator.** It governs *how* an agent works — stages, evidence, refusal — not what framework you pick.
- **Single-writer assumption per branch.** Cross-agent work requires `SYNC_BUS` and an agent lock; concurrent writes to one artifact are not merged automatically.
- **Human-in-the-loop by design.** No stage advances without an explicit confirmation from you.
- **Validator checks artifacts, not intent.** It cannot tell whether a PRD is *good* — only whether the required sections, numbers and diagrams exist.

## Contributing & license

- Issues and PRs are welcome, especially new stack shards (a language, a middleware, a cloud provider).
- Before opening a PR, read `common/git-workflow.md`: no reverse merges, conflicts resolved in 7 steps, no commit without explicit authorization.
- Documents must be paired (`X.md` + `X.zh-CN.md`) and structurally equivalent; `sh scripts/validate_pipeline.sh <repo>` must exit `0`.
- License: MIT (see `LICENSE`).
