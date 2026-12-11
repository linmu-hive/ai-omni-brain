#!/bin/sh
# 门面 / 双语 / 增长草稿 三分支夹具自测（IRON-28/29 · R21/R22）
# 用法：sh selftest_showcase.sh
set -u
LC_ALL=C.UTF-8
export LC_ALL
DIR=$(cd "$(dirname "$0")" && pwd)
VALIDATOR="$DIR/validate_pipeline.sh"
BASE="/tmp/omni-showcase-selftest.$$"
mkdir -p "$BASE"
PASS_CNT=0
FAIL_CNT=0

mkcase() {
    CASE="$BASE/$1"; PROJ="$CASE/proj"; SSOT="$CASE/ssot"; ART="$CASE/art/proj"
    mkdir -p "$PROJ/docs" "$PROJ/.ai-workflow" "$ART/.ai-workflow" "$SSOT/memory"
    printf 'Artifact_Dir: %s\nSlug: proj\nProject_Root: %s\nHash8: deadbeef\nSchema: 1\n' "$ART" "$PROJ" > "$PROJ/.ai-workflow/POINTER.md"
    printf '%s\n' '.ai-workflow/' > "$PROJ/.gitignore"
}

write_readme() {
    printf '%s\n' \
        '<!-- SYNC: readme | rev: 1 | src: en | updated: 2026-12-11 -->' \
        '# demo' \
        '![b](https://img.shields.io/badge/x-1-blue)' \
        '## Arch' \
        '```mermaid' \
        'flowchart LR' \
        '  A["a"] --> B["b"]' \
        '  B --> C["c"]' \
        '```' \
        '## Quick start' \
        '```bash' \
        'bash install.sh' \
        '```' \
        '## Layout' \
        '```' \
        'demo/' \
        '|-- a.md' \
        '`-- b.md' \
        '```' \
        '## Limitations' \
        'Nothing here.' > "$1"
}

write_readme_zh() {
    printf '%s\n' \
        '<!-- SYNC: readme | rev: 1 | src: en | updated: 2026-12-11 -->' \
        '# demo' \
        '![b](https://img.shields.io/badge/x-1-blue)' \
        '## 架构' \
        '```mermaid' \
        'flowchart LR' \
        '  A["a"] --> B["b"]' \
        '  B --> C["c"]' \
        '```' \
        '## 快速开始' \
        '```bash' \
        'bash install.sh' \
        '```' \
        '## 目录' \
        '```' \
        'demo/' \
        '|-- a.md' \
        '`-- b.md' \
        '```' \
        '## 边界' \
        '无。' > "$1"
}


write_readme_full() {
    printf '%s\n' \
        '<!-- SYNC: readme | rev: 1 | src: en | updated: 2026-12-11 -->' \
        '# demo' \
        '![b](https://img.shields.io/badge/x-1-blue)' \
        '## Arch' \
        '```mermaid' \
        'flowchart LR' \
        '  A["a"] --> B["b"]' \
        '  B --> C["c"]' \
        '```' \
        '## Quick start' \
        '```bash' \
        'bash install.sh' \
        '```' \
        '## Layout' \
        '```' \
        'demo/' '├── a.md' '└── b.md' \
        '```' \
        '## Limitations' \
        'Nothing here.' > "$1"
}

write_readme_zh_full() {
    printf '%s\n' \
        '<!-- SYNC: readme | rev: 1 | src: en | updated: 2026-12-11 -->' \
        '# demo' \
        '![b](https://img.shields.io/badge/x-1-blue)' \
        '## 架构' \
        '```mermaid' \
        'flowchart LR' \
        '  A["a"] --> B["b"]' \
        '  B --> C["c"]' \
        '```' \
        '## 快速开始' \
        '```bash' \
        'bash install.sh' \
        '```' \
        '## 目录' \
        '```' \
        'demo/' '├── a.md' '└── b.md' \
        '```' \
        '## 边界' \
        '无。' > "$1"
}

write_pres() {
    printf '%s\n' \
        '# Repo presentation' \
        '## About' \
        '`Role-based SDLC skills for AI agents, 29 rules, zero deps.`' \
        '## 3. Topics' \
        '`ai-agents`' \
        '`developer-tools`' \
        '`codex`' \
        '`cursor`' \
        '`code-review`' \
        '`multi-agent`' \
        '`sdlc`' \
        '`markdown`' \
        '`prompt-engineering`' \
        '`workflow-automation`' \
        '### 3.1 Why' \
        'Ten tags.' > "$1"
}

write_growth() {
    printf '%s\n' \
        '# GROWTH_DRAFTS' \
        '## 1. About 与 Topics' \
        '### 备选标题' \
        '1. A one' '2. B two' '3. C three' \
        '`ai-agents`' \
        '[此处插入 首页截图]' \
        '## 2. Codex 帖' \
        '### 备选标题（EN）' \
        '1. D one' '2. E two' '3. F three' \
        '## 3. Reddit 帖' \
        '### 备选标题（EN）' \
        '1. G one' '2. H two' '3. I three' \
        '## 4. V2EX / 掘金' \
        '### 备选标题' \
        '1. J one' '2. K two' '3. L three' \
        '## 5. 真实性核对表' \
        '| 卖点 | 证据文件路径 | 核验结论 |' > "$1"
}

LAST_CASE=""
check() {
    NAME="$1"; EXP="$2"; BR="$3"
    if [ "$LAST_CASE" != "$CASE" ]; then
        OUT=$(cd "$PROJ" && AI_OMNI_SSOT="$SSOT" AI_OMNI_ARTIFACT_HOME="$CASE/art" sh "$VALIDATOR" "$PROJ" 2>&1)
        LAST_CASE="$CASE"; LAST_OUT="$OUT"
    else
        OUT="$LAST_OUT"
    fi
    LINE=$(printf '%s\n' "$OUT" | grep "$BR " | head -n 1)
    V=$(printf '%s' "$LINE" | awk '{print $1}' | tr -d '[]')
    if [ "$V" = "$EXP" ]; then
        PASS_CNT=$((PASS_CNT+1)); printf '[OK]   %-24s %s -> %s\n' "$NAME" "$BR" "$V"
    else
        FAIL_CNT=$((FAIL_CNT+1)); printf '[BAD]  %-24s %s 期望%s 实际%s\n' "$NAME" "$BR" "$EXP" "${V:-NONE}"
        printf '%s\n' "$OUT" | grep -A1 "$BR " | head -n 2
    fi
}

# t1 全规范
mkcase t1
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
write_pres "$PROJ/docs/REPO_PRESENTATION.md"; write_growth "$PROJ/docs/GROWTH_DRAFTS.md"
check "全规范门面+草稿" PASS B9-SHOWCASE
check "全规范双语" PASS B9-BILINGUAL
check "全规范增长草稿" PASS B9-GROWTH

# t2 缺中文镜像
mkcase t2
write_readme_full "$PROJ/README.md"; write_pres "$PROJ/docs/REPO_PRESENTATION.md"
check "缺中文镜像" FAIL B9-SHOWCASE
check "缺中文镜像(双语)" FAIL B9-BILINGUAL

# t3 rev 不等
mkcase t3
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
write_pres "$PROJ/docs/REPO_PRESENTATION.md"
sed -i 's/rev: 1/rev: 2/' "$PROJ/README.zh-CN.md"
check "双语 rev 不等" FAIL B9-BILINGUAL

# t4 标题数不等
mkcase t4
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
write_pres "$PROJ/docs/REPO_PRESENTATION.md"
printf '%s\n' '### extra' >> "$PROJ/README.zh-CN.md"
check "标题数不等" FAIL B9-BILINGUAL

# t5 缺架构图
mkcase t5
printf '%s\n' \
    '<!-- SYNC: readme | rev: 1 | src: en | updated: 2026-12-11 -->' \
    '# demo' \
    '![b](https://img.shields.io/badge/x-1-blue)' \
    '## Quick start' \
    '```bash' \
    'bash install.sh' \
    '```' \
    '## Layout' \
    '```' \
    'demo/' \
    '```' \
    '## Limitations' \
    'None.' > "$PROJ/README.md"
write_readme_zh_full "$PROJ/README.zh-CN.md"; write_pres "$PROJ/docs/REPO_PRESENTATION.md"
check "门面缺架构图" FAIL B9-SHOWCASE

# t6 Topics 不足 8
mkcase t6
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
printf '%s\n' \
    '# Repo presentation' \
    '## 3. Topics' \
    '`ai-agents`' \
    '`codex`' \
    '### 3.1 Why' \
    'Only two.' > "$PROJ/docs/REPO_PRESENTATION.md"
check "Topics 不足 8 个" FAIL B9-SHOWCASE

# t7 草稿缺 Reddit 节
mkcase t7
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
write_pres "$PROJ/docs/REPO_PRESENTATION.md"; write_growth "$PROJ/docs/GROWTH_DRAFTS.md"
grep -v 'Reddit' "$PROJ/docs/GROWTH_DRAFTS.md" > "$PROJ/docs/g.tmp"
mv "$PROJ/docs/g.tmp" "$PROJ/docs/GROWTH_DRAFTS.md"
check "草稿缺 Reddit 节" FAIL B9-GROWTH

# t8 草稿禁词
mkcase t8
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
write_pres "$PROJ/docs/REPO_PRESENTATION.md"; write_growth "$PROJ/docs/GROWTH_DRAFTS.md"
printf '%s\n' '这是一次颠覆性的发布。' >> "$PROJ/docs/GROWTH_DRAFTS.md"
check "草稿含禁词" FAIL B9-GROWTH

# t9 草稿含推送指令
mkcase t9
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
write_pres "$PROJ/docs/REPO_PRESENTATION.md"; write_growth "$PROJ/docs/GROWTH_DRAFTS.md"
printf '%s\n' '发完记得执行 git push origin main' >> "$PROJ/docs/GROWTH_DRAFTS.md"
check "草稿含 git push" FAIL B9-GROWTH

# t10 草稿缺图位与证据表
mkcase t10
write_readme_full "$PROJ/README.md"; write_readme_zh_full "$PROJ/README.zh-CN.md"
write_pres "$PROJ/docs/REPO_PRESENTATION.md"
printf '%s\n' \
    '# GROWTH_DRAFTS' \
    '## 1. About 与 Topics' \
    '### 备选标题' \
    '1. A one' '2. B two' '3. C three' \
    '## 2. Codex 帖' \
    '### 备选标题（EN）' \
    '1. D one' '2. E two' '3. F three' \
    '## 3. Reddit 帖' \
    '### 备选标题（EN）' \
    '1. G one' '2. H two' '3. I three' \
    '## 4. V2EX / 掘金' \
    '### 备选标题' \
    '1. J one' '2. K two' '3. L three' > "$PROJ/docs/GROWTH_DRAFTS.md"
check "草稿缺图位与证据表" FAIL B9-GROWTH

# t11 裸项目 → 全 SKIP
mkcase t11
check "裸项目门面" SKIP B9-SHOWCASE
check "裸项目双语" SKIP B9-BILINGUAL
check "裸项目草稿" SKIP B9-GROWTH

echo "----------------------------------------"
echo "通过 $PASS_CNT / 失败 $FAIL_CNT"
rm -rf "$BASE"
[ "$FAIL_CNT" -eq 0 ]
