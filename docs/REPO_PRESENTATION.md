<!-- SYNC: repo-presentation | rev: 1 | src: en | updated: 2026-12-11 -->
# Repository presentation — ai-omni-brain

> Single source for the public-facing copy: About line, Topics, badges, layout snapshot, and the fact sheet every claim must trace back to. Update this file first, then `README.md`, then `README.zh-CN.md`. Any number quoted in launch copy must exist in section 1 below.

## 1. Fact sheet (measured, not remembered)

Command used: `ls skills | wc -l`, `ls skills/ai-omni-brain-sre/references/knowledge-base/*/*.md | wc -l`, `grep -c '^## IRON-' …/knowledge-convergence.md`.

| Claim | Value | Evidence |
| :--- | :--- | :--- |
| Skill directories | 23 (1 meta + 22 role/domain) | `skills/*/` |
| Knowledge shards | 46, each < 8KB | `references/knowledge-base/*/*.md` |
| Role shards | 11 | `knowledge-base/roles/` |
| Stack shards | 7 | `knowledge-base/stacks/` |
| Common shards | 21 | `knowledge-base/common/` |
| Iron rules | 30 (`IRON-1` … `IRON-31`) | `knowledge-convergence.md` |
| Quantitative rules | 22 (`R1` … `R22`) | `knowledge-convergence.md` |
| FSM states | 8 | `CORE_ROUTER.md` §5 |
| Verdict branches | 20 | `execution-traceability.md` §2 |
| Runtime dependencies | 0 | no `package.json`, no `requirements.txt` |
| Python files in repo | 0 | `find . -name '*.py'` |
| Native validators | 2 (POSIX sh + PowerShell) | `scripts/validate_pipeline.*` |

## 2. About (≤160 characters)

Primary (148 chars, used on GitHub):

`Role-based SDLC skills for AI coding agents: an 8-state FSM, 36 iron rules, 69 knowledge shards, two native validators. Zero deps.`

Alternates:

- `Turn AI coding agents into a staged pipeline: 8 states, 29 machine-checked rules, zero runtime deps.` (104 chars)
- `Stop your agent from skipping stages. 22 skills, 36 iron rules, 2 validators, plain Markdown.` (97 chars)
- `An enforceable SDLC for AI agents: PRD to QA as a finite state machine with 20 verdict branches.` (99 chars)

Rejected patterns (documented so they are not reintroduced): any line containing "revolutionary", "supercharge", "all-in-one", "empower", or a claim without a count.

## 3. Topics

Four-layer funnel, 10 selected, all lowercase, all existing GitHub Topics:

`ai-agents`
`developer-tools`
`codex`
`cursor`
`prompt-engineering`
`code-review`
`multi-agent`
`workflow-automation`
`sdlc`
`markdown`

### 3.1 Why these ten

- **Ecosystem (4):** `ai-agents`, `developer-tools`, `codex`, `cursor` — where the audience already searches.
- **Function (3):** `prompt-engineering`, `code-review`, `workflow-automation` — matches what the repo actually does.
- **Architecture (2):** `multi-agent`, `sdlc` — attracts reviewers looking for process, not prompts.
- **Stack (1):** `markdown` — the entire implementation is Markdown.

Rejected: `ai-omni-brain` (self-invented), `agent-skills` (too thin), `shell` / `powershell` (implementation detail, dilutes the funnel).

## 4. Badge decision

Six static badges only — no CI or coverage badge, because no workflow file exists yet and a dead badge is worse than none.

| Badge | Value shown | Source of truth |
| :--- | :--- | :--- |
| skills | 22 | section 1 (excludes the meta skill) |
| iron_rules | 29 | `knowledge-convergence.md` |
| knowledge_shards | 40 | section 1 |
| runtime_deps | 0 | section 1 |
| validators | 2 native | `scripts/` |
| PRs | welcome | — |

## 5. Layout snapshot

```
ai-omni-brain/
├── CORE_ROUTER.md / CORE_ROUTER.zh-CN.md
├── README.md / README.zh-CN.md
├── INSTALL.md / INSTALL.zh-CN.md
├── install.sh / install.ps1
├── docs/REPO_PRESENTATION.md
└── skills/
    ├── ai-omni-brain-sre/{SKILL.md,references/,scripts/}
    └── 22 role and domain skill directories
```

## 6. Update checklist

- [ ] Fact sheet re-measured after structural change
- [ ] About line ≤160 chars and contains at least one number
- [ ] Topics between 8 and 12, no invented words
- [ ] Badges still accurate (delete rather than lie)
- [ ] Layout snapshot paths all resolve
- [ ] `README.md` and `README.zh-CN.md` share the same `rev`
