<#
.SYNOPSIS
ai-omni-brain 执行可追溯性与分支落地合规校验器（Windows PowerShell 零依赖版）。

.DESCRIPTION
与 validate_pipeline.sh 判定逻辑完全等价，双原生覆盖 Windows 与 Unix。
仅依赖 Windows 自带的 PowerShell 5.1+，无需 Python、Node 或任何第三方运行时。
输出：产物目录、当前执行位置、14 个分支结构落地判定、合规结论、下一步应加载技能。
判定依据：references/execution-traceability.md 的分支-结构-判定矩阵。

.PARAMETER ProjectRoot
项目根路径。

.EXAMPLE
.\validate_pipeline.ps1 "D:\my-project"
#>
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$ProjectRoot
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch { }

$PASS = 'PASS'; $FAIL = 'FAIL'; $MISSING = 'MISSING'; $SKIP = 'SKIP'
$SSOT = if ($env:AI_OMNI_SSOT) { $env:AI_OMNI_SSOT } else { Join-Path $HOME '.ai-omni-brain' }
$ArtHome = if ($env:AI_OMNI_ARTIFACT_HOME) { $env:AI_OMNI_ARTIFACT_HOME } else { Join-Path $SSOT 'artifacts' }

$ABNORMAL_KEYS = @('并发重复', '超时断网', '空数据', '越权', '状态回退')
$UI_STATES = @('Loading', 'Empty', 'Error', 'Success')
$CODE_EXTS = @('.java', '.ts', '.tsx', '.go', '.py')
$HTML_TAGS = @('<p>', '</p>', '<ul>', '<li>', '<br>', '<code>')
$FORBIDDEN = @('PRD.md', 'UI_SPEC.md', 'ARCH_CONTRACT.md', 'SCHEMA.md', 'TASK_BOARD.md',
    'SELF_VERIFY.md', 'ARCH_ACCEPT.md', 'QA_REPORT.md', 'REFEREE.md', 'CONTEXT_BUS.md', 'TRACE.md')

$NEXT_SKILL = @{
    'UNPROFILED'  = '00-profiler'
    'NEW'         = 'role-pm → role-ui → 架构 → 00-tech-lead'
    'TODO'        = 'lang-*/db-*/mw-* → 自验 → 架构预验收'
    'IN_CR'       = '00-tech-lead(CR)'
    'CR_REJECTED' = '对应开发技能(修复+自验后回IN_CR)'
    'IN_QA'       = 'role-qa(五维100%)'
    'QA_REJECTED' = '对应开发技能(修复+自验后强制回IN_CR)'
    'DONE'        = '无'
}
$NEXT_SKILL_TYPED = @{
    'BUGFIX'   = 'role-debug(根因) → 开发技能修复 → 自验 → 架构预验收'
    'ANALYSIS' = 'role-debug(ANALYSIS_REPORT 七节，禁改源码)'
}
$PHASE_CN = @{
    'DEFINE'     = 'P1-DEFINE'
    'BUILD'      = 'P2-BUILD'
    'ASSURE'     = 'P3-ASSURE'
    'ASSURE-REJ' = 'P3-ASSURE-REJ'
    'DONE'       = 'DONE'
}

function Read-TextUtf8 {
    param([string]$Path)
    try {
        return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    } catch {
        return ''
    }
}

function Resolve-ArtRoot {
    param([string]$Root, [string]$Base)
    $ptr = Join-Path $Root '.ai-workflow/POINTER.md'
    if (Test-Path $ptr -PathType Leaf) {
        foreach ($line in (Read-TextUtf8 $ptr) -split "`n") {
            if ($line -match '^\s*Artifact_Dir\s*:\s*(.+?)\s*$') {
                $d = $Matches[1].Trim().Trim('`')
                if ($d -and (Test-Path $d -PathType Container)) {
                    return @{ dir = (Resolve-Path $d).Path; src = 'POINTER' }
                }
            }
        }
    }
    if (Test-Path $ArtHome -PathType Container) {
        $cands = @(Get-ChildItem -Path $ArtHome -Directory -Filter "*-$Base" -ErrorAction SilentlyContinue)
        if ($cands.Count -eq 0) {
            $cands = @(Get-ChildItem -Path $ArtHome -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name.ToLower().EndsWith('-' + $Base.ToLower()) })
        }
        if ($cands.Count -gt 0) { return @{ dir = $cands[0].FullName; src = '扫描产物根' } }
    }
    return @{ dir = $null; src = '未解析' }
}

function Find-Artifact {
    param([string]$Root, [string]$Art, [string]$Name)
    $cands = @()
    if ($Art) { $cands += (Join-Path $Art $Name); $cands += (Join-Path $Art ('docs/' + $Name)) }
    $cands += (Join-Path $Root ('.ai-workflow/artifacts/' + $Name))
    $cands += (Join-Path $Root $Name)
    foreach ($c in $cands) { if (Test-Path $c -PathType Leaf) { return $c } }
    return $null
}

function Test-ArtifactInProject {
    param([string]$Root, [string]$Name)
    $paths = @(
        (Join-Path $Root $Name),
        (Join-Path $Root ('.ai-workflow/' + $Name)),
        (Join-Path $Root ('.ai-workflow/artifacts/' + $Name))
    )
    foreach ($c in $paths) { if (Test-Path $c -PathType Leaf) { return $true } }
    return $false
}

function Test-Diagram {
    param([string]$Text)
    if ([string]::IsNullOrEmpty($Text)) { return $false }
    if ($Text -match '(?m)^```mermaid') { return $true }
    $hasBox = $Text.Contains('+---')
    $hasPipe = $Text -match '(?m)^\s*\|'
    $hasArrow = $Text.Contains('-->')
    return ($hasBox -and $hasPipe -and $hasArrow)
}

function Get-SecretHits {
    param([string]$Art, [string]$Root)
    $pattern = 'sk-[A-Za-z0-9]{12,}|ghp_[A-Za-z0-9]{12,}|AKIA[0-9A-Z]{12,}|xoxb-[0-9]{6,}|BEGIN [A-Z ]*PRIVATE KEY|(password|passwd|secret|token)\s*[=:]\s*["'']?[A-Za-z0-9_\-]{8,}'
    $hits = @()
    $dirs = @()
    if ($Art) { $dirs += $Art; $dirs += (Join-Path $Art 'docs') }
    $dirs += $Root
    foreach ($d in $dirs) {
        if (-not (Test-Path $d -PathType Container)) { continue }
        Get-ChildItem -Path $d -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -notmatch '\\\.git\\|\\node_modules\\|\\skills\\|\\packages\\|\.min\.js$' } |
            Select-Object -First 400 |
            ForEach-Object {
                if ($hits.Count -ge 3) { return }
                $t = ''
                try { $t = [System.IO.File]::ReadAllText($_.FullName) } catch { return }
                if ($t -match $pattern) { $hits += $_.FullName }
            }
    }
    return $hits
}

function Get-ProjectMode {
    param([string]$Pointer, [string]$BaseName, [string]$Ssot)
    $mode = 'UNKNOWN'
    $hash8 = ''
    if (Test-Path $Pointer -PathType Leaf) {
        foreach ($line in (Read-TextUtf8 $Pointer) -split "`n") {
            if ($line -match 'Hash8') { if ($line -match '([0-9a-f]{8})\b') { $hash8 = $Matches[1] } }
        }
    }
    if ($hash8 -ne '') {
        $cand = Join-Path (Join-Path $Ssot 'memory') "$hash8-$BaseName.md"
        if (Test-Path $cand -PathType Leaf) {
            foreach ($line in (Read-TextUtf8 $cand) -split "`n") {
                if ($line -match 'Mode') { if ($line -match '`([^`]+)`') { $mode = $Matches[1].Trim(); break } }
            }
        }
    }
    return $mode
}

function Parse-ContextBus {
    param([string]$CbPath)
    $info = @{
        state = 'UNPROFILED'; task = 'NONE'; actor = 'NONE'
        modified = 'NONE'; blocking = 'NONE'; notify = 'NONE'
        taskType = 'NONE'; seenSeq = '0'; exists = (Test-Path $CbPath -PathType Leaf)
    }
    if (-not $info.exists) { return $info }
    foreach ($line in (Read-TextUtf8 $CbPath) -split "`n") {
        $line = $line.TrimEnd("`r")
        if ($line -match 'Current_State') {
            if ($line -match '`([A-Z_]+)`') { $info.state = $Matches[1] }
        } elseif ($line -match 'Active_Task_ID') {
            if ($line -match '`([A-Za-z0-9_-]+)`') { $info.task = $Matches[1] }
        } elseif ($line -match 'Last_Actor') {
            if ($line -match '`([A-Za-z0-9_-]+)`') { $info.actor = $Matches[1] }
        } elseif ($line -match 'Modified_Files') {
            if ($line -match '`([^`]+)`') { $info.modified = $Matches[1] }
        } elseif ($line -match 'Blocking_Issues') {
            $idx = $line.IndexOf(':')
            if ($idx -ge 0) { $info.blocking = $line.Substring($idx + 1).Trim().Trim('`') }
        } elseif ($line -match 'Notify') {
            if ($line -match '`([^`]*)`') { $info.notify = $Matches[1] }
        } elseif ($line -match 'Task_Type') {
            if ($line -match '`([A-Z_]+)`') { $info.taskType = $Matches[1] }
        } elseif ($line -match 'Seen_Seq') {
            if ($line -match '`(\d+)`') { $info.seenSeq = $Matches[1] }
        }
    }
    return $info
}

function Parse-Trace {
    param([string]$TraceFile)
    $rows = @()
    if (-not (Test-Path $TraceFile -PathType Leaf)) { return $rows }
    foreach ($line in (Read-TextUtf8 $TraceFile) -split "`n") {
        $line = $line.TrimEnd("`r")
        $parts = @($line -split '\|' | ForEach-Object { $_.Trim() })
        if ($parts.Count -eq 7 -and $parts[0] -match '^\d+$') {
            $rows += [pscustomobject]@{
                seq = [int]$parts[0]; ts = $parts[1]; fromState = $parts[2]
                toState = $parts[3]; actor = $parts[4]; task = $parts[5]; gate = $parts[6]
            }
        }
    }
    return $rows
}

function Get-ShortHash {
    param([string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        $hash = $sha.ComputeHash($bytes)
        return -join ($hash | ForEach-Object { $_.ToString('x2') })
    } finally {
        $sha.Dispose()
    }
}

function Get-ProjectProfile {
    param([string]$Root)
    $absRoot = (Resolve-Path $Root).Path.Replace('\', '/').TrimEnd('/')
    $h8 = (Get-ShortHash $absRoot).Substring(0, 8)
    $base = Split-Path $Root -Leaf
    $expected = "$h8-$base.md"
    $mem = Join-Path $SSOT 'memory'
    if (-not (Test-Path $mem -PathType Container)) {
        return @{ text = $null; name = $expected; hashOk = $false; expected = $expected }
    }
    $pattern = '-' + $base + '.md'
    $cands = @(Get-ChildItem -Path $mem -Filter "*$pattern" -File -ErrorAction SilentlyContinue)
    if ($cands.Count -gt 0) {
        $p = $cands[0]
        return @{
            text = (Read-TextUtf8 $p.FullName); name = $p.Name
            hashOk = ($p.Name -eq $expected); expected = $expected
        }
    }
    return @{ text = $null; name = $expected; hashOk = $false; expected = $expected }
}

function Judge-B0 {
    param($Root, $Art, $Pointer, $Profile)
    if ($null -eq $Profile.text) { return @($MISSING, '微档案不存在') }
    $fields = @('Root', 'Mode', 'Languages', 'Databases', 'Middleware', 'Active_Skills', 'Ops_Target')
    $found = @($fields | Where-Object { $Profile.text.Contains("**$_**") })
    $lines = @($Profile.text -split "`n" | Where-Object { $_.Trim().Length -gt 0 }).Count
    $modeOk = ($Profile.text -match '0-TO-1|INCREMENTAL')
    $errs = @()
    if ($found.Count -ne 7) { $errs += "字段$($found.Count)/7" }
    if ($lines -gt 22) { $errs += "行数$lines>22" }
    if (-not $modeOk) { $errs += 'Mode缺失' }
    if (-not $Profile.hashOk) { $errs += "文件名应为$($Profile.expected)" }
    if (-not $Art) { $errs += '产物目录未建立(IRON-17)' }
    if (-not (Test-Path $Pointer -PathType Leaf)) { $errs += 'POINTER缺失' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, "7字段齐全/$lines行/产物目录+POINTER就位")
}

function Judge-B1Pm {
    param($Root, $Art)
    $p = Find-Artifact $Root $Art 'PRD.md'
    if ($null -eq $p) { return @($MISSING, 'PRD.md 未落地') }
    $txt = Read-TextUtf8 $p
    $errs = @()
    if (-not ($txt.Contains('状态机') -or $txt.Contains('状态跃迁'))) { $errs += '缺业务状态机跃迁表' }
    $missAbn = @($ABNORMAL_KEYS | Where-Object { -not $txt.Contains($_) })
    if ($missAbn.Count -gt 0) { $errs += '缺异常边界:' + ($missAbn -join '/') }
    if (-not ($txt -match '验收标准|验收断言|Acceptance')) { $errs += '缺验收标准' }
    if (-not ($txt -match 'AC-\d+')) { $errs += '验收标准无AC编号(无法100%映射)' }
    if (-not (Test-Diagram $txt)) { $errs += '缺业务状态机逻辑图(IRON-22)' }
    if ($txt -match '\b(class|def|func|SELECT \*)\b') { $errs += '含实现代码/SELECT*' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '状态机表+5类边界+AC编号+逻辑图齐全，无实现代码')
}

function Judge-B1Ui {
    param($Root, $Art)
    $p = Find-Artifact $Root $Art 'UI_SPEC.md'
    if ($null -eq $p) { return @($MISSING, 'UI_SPEC.md 未落地') }
    $txt = Read-TextUtf8 $p
    $errs = @()
    $miss = @($UI_STATES | Where-Object { -not $txt.Contains($_) })
    if ($miss.Count -gt 0) { $errs += '缺四态:' + ($miss -join '/') }
    if (-not ($txt.Contains('灰阶') -or $txt.Contains('灰度'))) { $errs += '缺中性灰阶' }
    if (-not $txt.Contains('主色')) { $errs += '缺单一主色' }
    if (-not ($txt -match '防连点|禁用态|幂等.*Token|Token.*幂等')) { $errs += '缺防连点' }
    if (-not ($txt.Contains('页面清单') -or ($txt -match 'PAGE-\d+'))) { $errs += '缺页面清单(PAGE-ID)' }
    if (-not ($txt.Contains('线框') -or $txt.Contains('线框图'))) { $errs += '缺ASCII线框' }
    if (-not ($txt.Contains('一页一职') -or $txt.Contains('单一职责') -or $txt.Contains('主区块'))) { $errs += '缺一页一职/密度上限' }
    if (-not ($txt.Contains('性能预算') -or ($txt -match 'p95|LCP'))) { $errs += '缺性能预算' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '四态+单主色+防连点+页面清单+线框+密度+性能预算齐全')
}

function Judge-B1Arch {
    param($Root, $Art, $Profile)
    $p = Find-Artifact $Root $Art 'ARCH_CONTRACT.md'
    if ($null -eq $p) { return @($MISSING, 'ARCH_CONTRACT.md 未落地') }
    $txt = Read-TextUtf8 $p
    $isInc = ($null -ne $Profile.text) -and $Profile.text.Contains('INCREMENTAL')
    $errs = @()
    if ($isInc) {
        if (-not ($txt.Contains('回滚') -or $txt.Contains('兼容'))) { $errs += '增量模式缺兼容/回滚方案' }
        if ($txt -match '删除.*字段|移除.*字段') { $errs += '出现删字段授权(违反增量铁律)' }
    } else {
        foreach ($k in @('幂等', '越权', '缓存穿透')) { if (-not $txt.Contains($k)) { $errs += "缺$k" } }
        $sc = Find-Artifact $Root $Art 'SCHEMA.md'
        if ($null -eq $sc) { $errs += '0-1模式缺SCHEMA.md' }
        elseif (-not (Test-Diagram (Read-TextUtf8 $sc))) { $errs += 'SCHEMA缺ER图(IRON-22)' }
    }
    if (-not (Test-Diagram $txt)) { $errs += '缺组件/结构逻辑图(IRON-22)' }
    $mt = $false
    foreach ($f in @($p, (Find-Artifact $Root $Art 'PRD.md'), (Find-Artifact $Root $Art 'UI_SPEC.md'))) {
        if ($null -ne $f -and $f -ne '' -and (Test-Path $f)) {
            if ((Read-TextUtf8 $f) -match '多租户|SaaS|租户隔离') { $mt = $true }
        }
    }
    if ($mt) {
        if (-not ($txt.Contains('tenant_id') -or $txt.Contains('租户隔离') -or $txt.Contains('隔离模型'))) { $errs += '多租户缺隔离方案(IRON-33)' }
        $sc2 = Find-Artifact $Root $Art 'SCHEMA.md'
        if ($null -ne $sc2 -and -not (Read-TextUtf8 $sc2).Contains('tenant_id')) { $errs += 'SCHEMA缺tenant_id(IRON-33)' }
    }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    if ($isInc) { return @($PASS, '增量兼容/回滚方案齐全+逻辑图就位') }
    return @($PASS, '架构契约+数据表设计+逻辑图齐全')
}

function Judge-B1Lead {
    param($Root, $Art)
    $p = Find-Artifact $Root $Art 'TASK_BOARD.md'
    if ($null -eq $p) { return @($MISSING, 'TASK_BOARD.md 未落地') }
    $txt = Read-TextUtf8 $p
    $tasks = @([regex]::Matches($txt, 'TASK-\d+') | ForEach-Object { $_.Value })
    $errs = @()
    if ($tasks.Count -eq 0) {
        $errs += '无TASK-NN编号'
    } else {
        $nums = @($tasks | ForEach-Object { [int]($_ -split '-')[1] } | Sort-Object -Unique)
        $max = ($nums | Measure-Object -Maximum).Maximum
        $diff = @(1..$max | Where-Object { $nums -notcontains $_ })
        if ($diff.Count -gt 0) { $errs += '任务编号不连续' }
    }
    if (-not $txt.Contains('依赖')) { $errs += '缺依赖声明' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, "$($tasks.Count)个原子任务/编号连续/含依赖")
}

function Judge-B1Recon {
    param($Root, $Art, $State, $Mode)
    if ($Mode -eq '0-TO-1') { return @($SKIP, 'Mode=0-TO-1，不进存量测绘') }
    $pm = Find-Artifact $Root $Art 'PROJECT_MAP.md'
    $pr = Find-Artifact $Root $Art 'PITFALL_REGISTER.md'
    $im = Find-Artifact $Root $Art 'IMPACT_MATRIX.md'
    if ($null -eq $pm -and $null -eq $pr -and $null -eq $im) {
        if (@('TODO', 'IN_CR', 'CR_REJECTED', 'IN_QA', 'QA_REJECTED') -contains $State) {
            return @($FAIL, 'Mode=INCREMENTAL 已进入开发但三产物全缺(IRON-27)')
        }
        return @($MISSING, '存量项目未测绘：缺 PROJECT_MAP.md / PITFALL_REGISTER.md / IMPACT_MATRIX.md')
    }
    $errs = @()
    if ($null -eq $pm) { $errs += '缺PROJECT_MAP.md' } else {
        $t = Read-TextUtf8 $pm
        foreach ($k in @('形态', '依赖', '入口', '数据', '契约', '链路')) { if (-not $t.Contains($k)) { $errs += "PROJECT_MAP缺节:$k" } }
        if (-not (Test-Diagram $t)) { $errs += 'PROJECT_MAP缺逻辑图(IRON-22)' }
    }
    if ($null -eq $pr) { $errs += '缺PITFALL_REGISTER.md' } else {
        $t = Read-TextUtf8 $pr
        foreach ($k in @('ID', '位置', '类型', '证据', '触发', '影响面', '处置')) { if (-not $t.Contains($k)) { $errs += "坑表缺列:$k" } }
        if (-not ($t -match 'BLOCK|ISOLATE|DEFER|FIX_NOW')) { $errs += '坑表处置未用四策略' }
        if (-not ($t -match '\[[^\]]*:\d+\]')) { $errs += '坑表位置缺[文件:行号]' }
    }
    if ($null -eq $im) { $errs += '缺IMPACT_MATRIX.md' } else {
        $t = Read-TextUtf8 $im
        foreach ($k in @('变更点', '影响对象', '兼容性', '结论')) { if (-not $t.Contains($k)) { $errs += "影响矩阵缺列:$k" } }
        $cnt = @(@('代码', '数据', '契约', '配置', '运行时') | Where-Object { $t.Contains($_) }).Count
        if ($cnt -lt 3) { $errs += "影响矩阵五层覆盖不足($cnt/5)" }
        if (-not ($t -match '放行|需保护|阻断')) { $errs += '影响矩阵缺结论枚举' }
    }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '三产物齐全/六节+七列+五层/图与[文件:行号]在位')
}

function Judge-B2 {
    param($Root, $Ctx)
    $modified = @($Ctx.modified -split ',' | Where-Object { $_.Trim().Length -gt 0 -and $_.Trim() -ne 'NONE' } | ForEach-Object { $_.Trim() })
    $code = @($modified | Where-Object {
            $low = $_.ToLower(); $hit = $false
            foreach ($e in $CODE_EXTS) { if ($low.EndsWith($e)) { $hit = $true; break } }
            $hit
        })
    if ($code.Count -eq 0) { return @($MISSING, 'CONTEXT_BUS.Modified_Files 未登记源码变更') }
    if ($Ctx.mode -eq 'INCREMENTAL' -and $null -eq (Find-Artifact $Root $Art 'PROJECT_MAP.md')) {
        return @($FAIL, 'Mode=INCREMENTAL 但无 PROJECT_MAP.md(IRON-27 存量未测绘禁改源码)')
    }
    $errs = @()
    foreach ($rel in $code) {
        $fp = Join-Path $Root $rel
        if (-not (Test-Path $fp -PathType Leaf)) { $errs += "$rel 登记但物理文件不存在(IRON-10)"; continue }
        $txt = Read-TextUtf8 $fp
        foreach ($tag in $HTML_TAGS) { if ($txt.Contains($tag)) { $errs += "$rel 含HTML标签注释"; break } }
        if ($txt -match '//\s*(获取|设置|创建|删除)[\u4e00-\u9fff]') { $errs += "$rel 含字面动作废话注释" }
        if ($txt -match 'TODO|FIXME') { $errs += "$rel 含TODO/FIXME(疑似未完成/自由发挥)" }
        if (($txt -match '(?m)^\s*pass\s*$') -and ($txt -match '\bdef\s+\w+')) { $errs += "$rel 存在空pass函数体(疑似占位未实现)" }
    }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, "$($code.Count)个源码文件注释+留痕初检通过")
}

function Judge-B2Verify {
    param($Root, $Art, $Ctx)
    $p = Find-Artifact $Root $Art 'SELF_VERIFY.md'
    $hasCode = ($Ctx.modified -match '\.(java|ts|tsx|go|py)')
    if ($null -eq $p) {
        if ($hasCode) { return @($FAIL, '已登记源码变更但未落盘SELF_VERIFY.md(IRON-18)') }
        return @($MISSING, 'SELF_VERIFY.md 未落地')
    }
    $txt = Read-TextUtf8 $p
    $errs = @()
    foreach ($k in @('验证元信息', '后端', '前端', '一致性', '失败项', '自验结论')) {
        if (-not $txt.Contains($k)) { $errs += "缺节:$k" }
    }
    if (-not $txt.Contains('VERIFY_PASS')) { $errs += '结论非VERIFY_PASS' }
    $fences = ([regex]::Matches($txt, '```')).Count
    if ($fences -lt 6) { $errs += '命令代码块不足3处(无实证)' }
    $ev = ([regex]::Matches($txt, '退出码|exit|返回码|输出')).Count
    if ($ev -lt 2) { $errs += '缺输出摘要/退出码' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '六节齐全/前后端门禁有命令与输出/VERIFY_PASS')
}

function Judge-B2Accept {
    param($Root, $Art)
    $p = Find-Artifact $Root $Art 'ARCH_ACCEPT.md'
    if ($null -eq $p) {
        $s = Find-Artifact $Root $Art 'SELF_VERIFY.md'
        if ($null -ne $s -and (Read-TextUtf8 $s).Contains('VERIFY_PASS')) {
            return @($FAIL, '自验已通过但未落盘ARCH_ACCEPT.md(IRON-19)')
        }
        return @($MISSING, 'ARCH_ACCEPT.md 未落地')
    }
    $txt = Read-TextUtf8 $p
    $errs = @()
    foreach ($k in @('元信息', '契约一致性', '抽检', '红线', '结论')) {
        if (-not $txt.Contains($k)) { $errs += "缺节:$k" }
    }
    if (-not $txt.Contains('ACCEPT')) { $errs += '结论非ACCEPT' }
    $fences = ([regex]::Matches($txt, '```')).Count
    if ($fences -lt 4) { $errs += '独立复跑证据不足(需≥2条命令)' }
    if (-not $txt.Contains('复跑')) { $errs += '未记录独立复跑' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '五节齐全/含独立复跑证据/ACCEPT')
}

function Judge-B2Diag {
    param($Root, $Art, $Ctx)
    if ($Ctx.taskType -eq 'BUGFIX') {
        $p = Find-Artifact $Root $Art 'BUG_REPORT.md'
        if ($null -eq $p) { return @($FAIL, 'Task_Type=BUGFIX 但未落盘 BUG_REPORT.md(role-debug)') }
        $txt = Read-TextUtf8 $p
        $errs = @()
        foreach ($k in @('现象', '止损', '复现', '证据', '根因', '影响面', '修复', '回归', '结论')) { if (-not $txt.Contains($k)) { $errs += "缺节:$k" } }
        if (-not ($txt -match 'SEV-[1-4]')) { $errs += '未标SEV定级(R19)' }
        if (-not $txt.Contains('第一异常点')) { $errs += '未标第一异常点' }
        if (-not $txt.Contains('假设')) { $errs += '缺假设矩阵' }
        if (-not ($txt.Contains('反证') -or $txt.Contains('验证命令'))) { $errs += '假设无反证条件或验证命令' }
        if (-not $txt.Contains('回退')) { $errs += '止损缺回退方式(IRON-26)' }
        if (-not ($txt -match 'CODE_DEFECT|DATA_DEFECT|CONFIG_DEFECT|DEPENDENCY_DEFECT|ENV_DEFECT|SPEC_DEFECT')) { $errs += '未标根因六分类' }
        if (-not ($txt -match 'E[1-4]')) { $errs += '未标证据等级E1~E4' }
        if (-not (Test-Diagram $txt)) { $errs += '缺根因链逻辑图(IRON-22)' }
        if ($txt -match 'SEV-1|SEV-2|根因未明|原因未明') {
            $m = Find-Artifact $Root $Art 'POSTMORTEM.md'
            if ($null -eq $m) {
                $errs += 'SEV-1/2或根因未明缺POSTMORTEM.md(R19)'
            } else {
                $mt = Read-TextUtf8 $m
                foreach ($k in @('摘要', '影响', '时间线', '根因', '处置', '改进')) { if (-not $mt.Contains($k)) { $errs += "复盘缺节:$k" } }
                if (-not $mt.Contains('负责人')) { $errs += 'ActionItem缺负责人' }
                if (-not $mt.Contains('验收标准')) { $errs += 'ActionItem缺验收标准' }
                if ($mt -match '加强监控|提高意识|后续优化|加强测试|注意规范') { $errs += '复盘含空项改进(加强监控类)' }
            }
        }
        if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
        return @($PASS, '九节齐全/SEV+止损+假设矩阵+等级+逻辑图')
    }
    if ($Ctx.taskType -eq 'ANALYSIS') {
        $p = Find-Artifact $Root $Art 'ANALYSIS_REPORT.md'
        if ($null -eq $p) { return @($FAIL, 'Task_Type=ANALYSIS 但未落盘 ANALYSIS_REPORT.md(role-debug)') }
        $txt = Read-TextUtf8 $p
        $errs = @()
        foreach ($k in @('目标', '领域', '状态', '规则', '数据流', '边界', '结论')) { if (-not $txt.Contains($k)) { $errs += "缺节:$k" } }
        if (-not ($txt -match 'RULE-\d+')) { $errs += '规则表无RULE编号' }
        if (-not (Test-Diagram $txt)) { $errs += '缺逻辑图(IRON-22)' }
        if ($Ctx.modified -match '\.(java|ts|tsx|go|py)') { $errs += 'ANALYSIS禁改源码但Modified_Files含源码' }
        if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
        return @($PASS, 'ANALYSIS_REPORT七节齐全/RULE编号+逻辑图/未改源码')
    }
    return @($SKIP, "Task_Type=$($Ctx.taskType)，不需要诊断报告")
}

function Judge-Mcp {
    param($Root, $Art)
    $r = Find-Artifact $Root $Art 'MCP_REGISTRY.md'
    if ($null -eq $r) { return @($SKIP, '未声明 MCP（无 MCP_REGISTRY.md）') }
    $txt = Read-TextUtf8 $r
    $errs = @()
    foreach ($k in @('Name', 'Purpose', 'Transport', 'Tools_Allowed', 'Permission', 'Credential_Source', 'Owner')) {
        if (-not $txt.Contains($k)) { $errs += "缺列:$k" }
    }
    if (-not $txt.Contains('退役')) { $errs += '缺退役记录' }
    $sec = @(Get-SecretHits $Art $Root)
    if ($sec.Count -gt 0) { $errs += '疑似明文凭据:' + ($sec[0]) }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '七列齐全+退役记录+无凭据指纹')
}

function Get-SyncRev {
    param([string]$Text)
    if ($Text -match 'SYNC:[^|]*\|\s*rev:\s*(\d+)') { return [int]$Matches[1] }
    return -1
}

function Count-Heads {
    param([string]$Text)
    return ([regex]::Matches($Text, '(?m)^#{1,6}\s')).Count
}

function Count-Fences {
    param([string]$Text)
    return ([regex]::Matches($Text, '(?m)^```')).Count
}

function Get-BannedHit {
    param([string]$Text)
    $lines = $Text -split "`n" | Where-Object { $_ -notmatch '禁词' }
    $joined = $lines -join "`n"
    if ($joined -match '颠覆性|史诗级|赋能|重塑|宇宙最强|revolutionary|seamless|supercharge|game-changer|blazingly') { return $Matches[0] }
    return ''
}

function Judge-Showcase {
    param($Root)
    $en = Join-Path $Root 'README.md'
    $zh = Join-Path $Root 'README.zh-CN.md'
    $hasEn = Test-Path $en -PathType Leaf
    $hasZh = Test-Path $zh -PathType Leaf
    if (-not $hasEn -and -not $hasZh) { return @($SKIP, '无 README，未整理门面') }
    $errs = @()
    if (-not $hasEn) { $errs += '缺英文 README.md' }
    if (-not $hasZh) { $errs += '缺中文镜像 README.zh-CN.md(IRON-28)' }
    if ($hasEn -and $hasZh) {
        $t1 = Read-TextUtf8 $en
        $t2 = Read-TextUtf8 $zh
        $r1 = Get-SyncRev $t1; $r2 = Get-SyncRev $t2
        if ($r1 -lt 0 -or $r2 -lt 0) { $errs += '双语缺 SYNC 元数据' }
        elseif ($r1 -ne $r2) { $errs += "双语 rev 不等($r1/$r2)" }
        $n1 = Count-Heads $t1; $n2 = Count-Heads $t2
        if ($n1 -ne $n2) { $errs += "双语标题数不等($n1/$n2)" }
        $k1 = Count-Fences $t1; $k2 = Count-Fences $t2
        if ($k1 -ne $k2) { $errs += "双语代码块数不等($k1/$k2)" }
    }
    if ($hasEn) {
        $t1 = Read-TextUtf8 $en
        if (-not (Test-Diagram $t1)) { $errs += '缺架构图(IRON-22)' }
        if (-not ($t1 -match '```(bash|sh|powershell)')) { $errs += '缺可执行安装命令' }
        if (-not ($t1 -match '├──|└──')) { $errs += '缺目录树' }
        if (-not ($t1 -match 'img\.shields\.io|!\[')) { $errs += '缺徽章' }
        if (-not ($t1.Contains('Limitations') -or $t1.Contains('Not supported') -or $t1.Contains('边界'))) { $errs += '缺边界与不支持' }
        $b = Get-BannedHit $t1
        if ($b) { $errs += "README 含禁词:$b" }
    }
    $p = Join-Path $Root 'docs/REPO_PRESENTATION.md'
    if (Test-Path $p -PathType Leaf) {
        $pt = Read-TextUtf8 $p
        if (-not $pt.Contains('Topics')) { $errs += '缺 Topics 清单' }
        $tc = 0
        if ($pt -match '(?s)Topics(.*?)###') {
            $seg = $Matches[1]
            $tc = @([regex]::Matches($seg, '`[a-z0-9][a-z0-9-]*`') | ForEach-Object { $_.Value } | Sort-Object -Unique).Count
        }
        if ($tc -lt 8) { $errs += "Topics仅${tc}个(<8)" }
        if ($tc -gt 12) { $errs += "Topics${tc}个(>12)" }
    }
    else { $errs += '缺 docs/REPO_PRESENTATION.md(About+Topics 未落盘)' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, 'README 双语 rev 相等/架构图+命令+目录树+徽章+边界/About+Topics 就位')
}

function Judge-Growth {
    param($Root, $Art)
    $g = Find-Artifact $Root $Art 'GROWTH_DRAFTS.md'
    if ($null -eq $g) {
        foreach ($c in @((Join-Path $Root 'docs/GROWTH_DRAFTS.md'), (Join-Path $Root '.ai-workflow/GROWTH_DRAFTS.md'))) {
            if (Test-Path $c -PathType Leaf) { $g = $c; break }
        }
    }
    if ($null -eq $g) { return @($SKIP, '未要求写发布文案（无 GROWTH_DRAFTS.md）') }
    $t = Read-TextUtf8 $g
    $errs = @()
    foreach ($k in @('About', 'Topics', 'Codex', 'Reddit')) { if (-not $t.Contains($k)) { $errs += "缺节:$k" } }
    if (-not ($t.Contains('V2EX') -or $t.Contains('掘金'))) { $errs += '缺中文平台节(V2EX/掘金)' }
    $c = ([regex]::Matches($t, '备选标题')).Count
    if ($c -lt 4) { $errs += "备选标题仅${c}处(<4)" }
    $tt = ([regex]::Matches($t, '(?m)^\s*(1|2|3)[.、)]')).Count
    if ($tt -lt 12) { $errs += "标题候选${tt}条(<12)" }
    if (-not ($t -match '\[此处插入')) { $errs += '缺具体图位' }
    $b = Get-BannedHit $t
    if ($b) { $errs += "含禁词:$b" }
    $rw = @(($t -split "`n") | Where-Object { $_ -match 'git push|gh release|curl .*(reddit|v2ex|news\.ycombinator)' } | Where-Object { $_ -notmatch '禁止|不得|严禁|禁 |勿|No |never|not allowed|不含' })
    if ($rw.Count -gt 0) { $errs += '含远程写操作指令(IRON-29)' }
    if (-not $t.Contains('证据')) { $errs += '缺真实性核对表' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '四节齐全/12 条标题候选/图位+证据表就位/无禁词无推送指令')
}

function Judge-Bilingual {
    param($Root)
    $found = 0; $errs = @(); $miss = @()
    foreach ($b in @('README', 'INSTALL', 'CORE_ROUTER')) {
        $p = Join-Path $Root ($b + '.md')
        if (-not (Test-Path $p -PathType Leaf)) { continue }
        $found++
        if (-not (Test-Path (Join-Path $Root ($b + '.zh-CN.md')) -PathType Leaf)) { $miss += $b }
    }
    if ($found -eq 0) { return @($SKIP, '项目根无对外门面文档') }
    if ($miss.Count -gt 0) { $errs += '缺中文镜像:' + ($miss -join '、') + '(IRON-28)' }
    foreach ($b in @('README', 'INSTALL', 'CORE_ROUTER')) {
        $p = Join-Path $Root ($b + '.md')
        $q = Join-Path $Root ($b + '.zh-CN.md')
        if (-not (Test-Path $p -PathType Leaf)) { continue }
        if (-not (Test-Path $q -PathType Leaf)) { continue }
        $t1 = Read-TextUtf8 $p; $t2 = Read-TextUtf8 $q
        $r1 = Get-SyncRev $t1; $r2 = Get-SyncRev $t2
        if ($r1 -lt 0 -or $r2 -lt 0) { $errs += "$b 缺 SYNC 元数据" }
        elseif ($r1 -ne $r2) { $errs += "$b rev 不等($r1/$r2)" }
        $n1 = Count-Heads $t1; $n2 = Count-Heads $t2
        if ($n1 -ne $n2) { $errs += "$b 标题数不等($n1/$n2)" }
        $k1 = Count-Fences $t1; $k2 = Count-Fences $t2
        if ($k1 -ne $k2) { $errs += "$b 代码块数不等($k1/$k2)" }
    }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '门面文档双语成对/rev 相等/标题与代码块结构等价')
}

function Judge-Encoding {
    param($Root)
    $pointer = Join-Path $Root '.ai-workflow/POINTER.md'
    $readme = Join-Path $Root 'README.md'
    if ((-not (Test-Path $pointer -PathType Leaf)) -and (-not (Test-Path $readme -PathType Leaf))) {
        return @($SKIP, '非交付目录（无 POINTER 与 README）')
    }
    $files = @(Get-ChildItem -Path $Root -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { @('.md', '.sh', '.ps1') -contains $_.Extension -and $_.FullName -notmatch '[\\/]\.(git|idea)[\\/]' })
    $total = $files.Count
    $badn = 0
    $bad = @()
    $strict = New-Object System.Text.UTF8Encoding($false, $true)
    foreach ($f in $files) {
        $rel = $f.FullName.Substring($Root.Length).TrimStart('\', '/')
        $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
        $txt = $null
        $tag = ''
        try { $txt = $strict.GetString($bytes) } catch { $tag = '非法UTF8' }
        if ($tag -eq '') {
            if ([Array]::IndexOf($bytes, [byte]0) -ge 0) { $tag = 'NUL' }
            elseif ($txt.Contains([char]0xFFFD)) { $tag = 'U+FFFD' }
            elseif ($f.Extension -eq '.ps1') {
                if (-not ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)) { $tag = '缺BOM' }
                else {
                    $pcr = [regex]::Matches($txt, "`r").Count
                    $plf = [regex]::Matches($txt, "`n").Count
                    if ($pcr -gt 0 -and $pcr -ne $plf) { $tag = "PS1换行混用(CR=$pcr,LF=$plf)" }
                }
            }
            else {
                $cr = [regex]::Matches($txt, "`r").Count
                if ($cr -gt 0) { $tag = "含CR($cr)" }
            }
            if ($tag -eq '' -and $bytes.Length -gt 0) {
                if ($bytes[$bytes.Length - 1] -ne 0x0A) { $tag = '末行无换行' }
            }
        }
        if ($tag -ne '') {
            $badn++
            if ($bad.Count -lt 4) { $bad += ($tag + ':' + $rel) }
        }
    }
    # IRON-31：交付脚本必须显式声明输出编码（只查 scripts 目录，避免误伤业务侧构建脚本）
    $scripts = @(Get-ChildItem -Path $Root -Recurse -File -ErrorAction SilentlyContinue -Include '*.sh', '*.ps1' |
        Where-Object { $_.FullName -match '[\\/]scripts[\\/]' })
    foreach ($s in $scripts) {
        $relS = $s.FullName.Substring($Root.Length).TrimStart('\', '/')
        $body = Get-Content -LiteralPath $s.FullName -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($null -eq $body) { $body = '' }
        if ($s.Extension -eq '.sh') {
            if ($body -notmatch 'export\s+(LC_ALL|LANG)') { $badn++; if ($bad.Count -lt 4) { $bad += ('缺编码声明:' + $relS) } }
        }
        else {
            if ($body -notmatch 'OutputEncoding\s*=') { $badn++; if ($bad.Count -lt 4) { $bad += ('缺编码声明:' + $relS) } }
        }
    }
    if ($badn -gt 0) { return @($FAIL, ("扫描{0}个文本文件，{1}项违规：{2}" -f $total, $badn, ($bad -join '；'))) }
    return @($PASS, ("扫描{0}个文本文件：UTF-8/BOM/换行/末尾/FFFD/NUL 全通过，脚本编码声明齐全" -f $total))
}

function Judge-B9Memory {
    param([string]$Root)
    $manifest = Join-Path $Root 'packages/manifest.tsv'
    if (-not (Test-Path $manifest -PathType Leaf)) { return @($SKIP, '非本体系仓库（无 manifest.tsv）') }
    $bad = @()
    foreach ($pkg in @('product', 'qa')) {
        $pdir = Join-Path $Root "packages/$pkg/memory"
        $dom = Join-Path $pdir 'DOMAINS.txt'
        if (-not (Test-Path $dom -PathType Leaf)) { $bad += "缺DOMAINS.txt:$pkg"; continue }
        if (-not (Test-Path (Join-Path $pdir 'PROJECT_MEMORY.md') -PathType Leaf)) { $bad += "缺入口:$pkg" }
        $allow = @((Read-TextUtf8 $dom).Trim() -split ',')
        $dd = Join-Path $pdir 'domains'
        foreach ($f in @(Get-ChildItem $dd -Filter '*.md' -File -ErrorAction SilentlyContinue)) {
            if ($allow -notcontains $f.BaseName) { $bad += "越界域:$pkg`:$($f.BaseName)" }
        }
        foreach ($d in $allow) {
            if (-not (Test-Path (Join-Path $dd ($d + '.md')) -PathType Leaf)) { $bad += "缺域片:$pkg`:$d" }
        }
        if (-not (Test-Path (Join-Path $Root "packages/$pkg/references/project-memory.md") -PathType Leaf)) { $bad += "缺协议分片:$pkg" }
        if (-not (Test-Path (Join-Path $Root "packages/$pkg/scripts/check_memory.sh") -PathType Leaf)) { $bad += "缺域隔离脚本:$pkg" }
    }
    foreach ($p in @('skills/ai-omni-brain-sre/references/knowledge-base/common/project-memory.md', 'scripts/pm_sync.sh', 'scripts/pm_query.sh')) {
        if (-not (Test-Path (Join-Path $Root $p) -PathType Leaf)) { $bad += "缺$($p)" }
    }
    $memroot = Join-Path $env:USERPROFILE '.ai-omni-brain\memory\projects'
    if (Test-Path $memroot -PathType Container) {
        foreach ($md in @(Get-ChildItem $memroot -Directory -ErrorAction SilentlyContinue)) {
            $meta = Join-Path $md.FullName 'META.tsv'
            if (-not (Test-Path $meta -PathType Leaf)) { $bad += "运行态缺META:$($md.Name)"; continue }
            foreach ($f in @('PROJECT_MEMORY.md','CHANGELOG.md','INDEX.tsv','META.tsv')) {
                if (-not (Test-Path (Join-Path $md.FullName $f) -PathType Leaf)) { $bad += "运行态缺${f}:$($md.Name)" }
            }
            $ms = 0; $mt = Read-TextUtf8 $meta
            if ($mt -match '(?m)^Seq`t(\d+)') { $ms = [int]$Matches[1] }
            $cs = 0
            foreach ($l in ((Read-TextUtf8 (Join-Path $md.FullName 'CHANGELOG.md')) -split "`n")) {
                if ($l -match '^seq=(\d+)') { $v = [int]$Matches[1]; if ($v -gt $cs) { $cs = $v } }
            }
            $is = 0
            foreach ($l in ((Read-TextUtf8 (Join-Path $md.FullName 'INDEX.tsv')) -split "`n")) {
                $pp = $l -split "`t"; if ($pp.Count -ge 4 -and $pp[3] -match '^\d+$') { $v = [int]$pp[3]; if ($v -gt $is) { $is = $v } }
            }
            if ($ms -ne $cs -or $ms -ne $is) { $bad += "运行态Seq不一致:$($md.Name)" }
        }
    }
    if ($bad.Count -gt 0) { return @($FAIL, ($bad -join '；')) }
    return @($PASS, '两包域镜像/协议/脚本齐全，运行态记忆无漂移')
}

function Judge-Memory {
    param([string]$Ssot)
    $bus = Join-Path $Ssot 'memory/SYNC_BUS.md'
    if (-not (Test-Path $bus -PathType Leaf)) { return @($SKIP, '未启用跨端同步（无 SYNC_BUS.md，单端模式）') }
    $busTxt = Read-TextUtf8 $bus
    $bseq = 0
    if ($busTxt -match 'Seq[^`]*`(\d+)`') { $bseq = [int]$Matches[1] }
    if ($bseq -eq 0) { return @($FAIL, 'SYNC_BUS.md 缺 Seq 字段') }
    $now = [int][double]::Parse((Get-Date -UFormat %s))
    $lagFresh = @(); $lagOff = @(); $maxSeen = 0
    foreach ($a in @('workbuddy', 'codex', 'cursor', 'qwen')) {
        $st = Join-Path $Ssot ("agents/$a.state")
        if (-not (Test-Path $st -PathType Leaf)) { continue }
        $stTxt = Read-TextUtf8 $st
        $sq = 0
        if ($stTxt -match 'Seen_Seq[^`]*`(\d+)`') { $sq = [int]$Matches[1] }
        if ($sq -gt $maxSeen) { $maxSeen = $sq }
        if ($sq -lt $bseq) {
            $hb = 0
            if ($stTxt -match 'Heartbeat_At[^`]*`(\d+)`') { $hb = [int]$Matches[1] }
            if ($hb -gt 0 -and ($now - $hb) -le 900) { $lagFresh += "$a($sq)" } else { $lagOff += "$a($sq)" }
        }
    }
    if ($lagFresh.Count -gt 0) { return @($FAIL, "在线端落后未同步 BUS_SEQ=$bseq：" + ($lagFresh -join '、') + '（IRON-24）') }
    if ($lagOff.Count -gt 0) { return @($PASS, "无需等待：离线端" + ($lagOff -join '、') + "未同步，心跳>900s不阻塞；BUS_SEQ=$bseq") }
    if ($maxSeen -eq 0) { return @($PASS, 'SYNC_BUS 存在但尚无 agent state，按单端处理') }
    return @($PASS, "各端 Seen_Seq 已达 BUS_SEQ=$bseq")
}

function Judge-B3 {
    param($Root, $Art, $Ctx, $Trace)
    if (-not $Ctx.exists) { return @($SKIP, '工作流未启动，CR 分支不判定') }
    $errs = @()
    if ($Ctx.taskType -eq 'ANALYSIS') {
        $p = Find-Artifact $Root $Art 'ANALYSIS_REPORT.md'
        if ($null -eq $p) { $errs += 'ANALYSIS类型缺ANALYSIS_REPORT.md' }
        else {
            $t = Read-TextUtf8 $p
            foreach ($k in @('目标', '领域', '状态', '规则', '数据流', '边界', '结论')) { if (-not $t.Contains($k)) { $errs += "缺节:$k" } }
            if (-not ($t -match 'RULE-\d+')) { $errs += '规则表无RULE编号' }
            if (-not (Test-Diagram $t)) { $errs += '缺逻辑图(IRON-22)' }
        }
    } else {
        $s = Find-Artifact $Root $Art 'SELF_VERIFY.md'
        $a = Find-Artifact $Root $Art 'ARCH_ACCEPT.md'
        if ($null -eq $s) { $errs += '缺SELF_VERIFY.md' }
        elseif (-not (Read-TextUtf8 $s).Contains('VERIFY_PASS')) { $errs += '自验未通过' }
        if ($null -eq $a) { $errs += '缺ARCH_ACCEPT.md' }
        elseif (-not (Read-TextUtf8 $a).Contains('ACCEPT')) { $errs += '架构未ACCEPT' }
    }
    if ($errs.Count -gt 0) {
        if ($Ctx.state -in @('IN_CR', 'IN_QA', 'QA_REJECTED', 'DONE')) {
            return @($FAIL, '进入CR前置缺失:' + ($errs -join '、'))
        }
        return @($MISSING, '前置待产出:' + ($errs -join '、'))
    }
    $noIssue = ($Ctx.blocking -in @('NONE', '', '-'))
    $crPass = @($Trace | Where-Object { $_.fromState -eq 'IN_CR' -and $_.gate -eq 'PASS' }).Count -gt 0
    if ($noIssue -and $crPass) { return @($PASS, '双门禁齐备+Blocking_Issues清空+CR放行轨迹') }
    if ($noIssue) { return @($MISSING, '双门禁齐备但无CR放行轨迹') }
    $short = $Ctx.blocking; if ($short.Length -gt 40) { $short = $short.Substring(0, 40) }
    return @($FAIL, "仍存在Blocking_Issues($short)")
}

function Judge-B4 {
    param($Ctx, $Trace)
    $rej = @($Trace | Where-Object { $_.toState -eq 'CR_REJECTED' })
    if ($rej.Count -eq 0) { return @($MISSING, '无CR打回轨迹') }
    if ($Ctx.blocking.Contains('文件') -and $Ctx.blocking.Contains('行号')) {
        return @($PASS, '打回缺陷按[文件:行号->违规项]登记')
    }
    return @($FAIL, 'Blocking_Issues 未含文件:行号定位')
}

function Judge-B5 {
    param($Root, $Art)
    $p = Find-Artifact $Root $Art 'QA_REPORT.md'
    if ($null -eq $p) { return @($MISSING, 'QA_REPORT.md 未落地') }
    $txt = Read-TextUtf8 $p
    $errs = @()
    if (-not ($txt.Contains('复现步骤') -or $txt.Contains('预期'))) { $errs += '缺复现步骤/预期对比' }
    if (-not $txt.Contains('边界') -or -not $txt.Contains('回归')) { $errs += '缺边界或回归验证' }
    if (-not ($txt -match 'TC-[A-Za-z0-9]+')) { $errs += '无用例编号TC-' }
    if (-not ($txt -match '覆盖率\s*[:：]\s*100')) { $errs += '未声明覆盖率100%' }
    $pr = Find-Artifact $Root $Art 'PRD.md'
    if ($null -ne $pr) {
        $acs = @([regex]::Matches((Read-TextUtf8 $pr), 'AC-\d+') | ForEach-Object { $_.Value } | Sort-Object -Unique)
        $missAc = @($acs | Where-Object { -not $txt.Contains($_) })
        if ($missAc.Count -gt 0) { $errs += 'AC未覆盖:' + ($missAc -join '/') }
    }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '五维覆盖100%/AC全映射/边界+回归齐全')
}

function Judge-Referee {
    param($Root, $Art, $Ctx)
    $q = Find-Artifact $Root $Art 'QA_REPORT.md'
    $trig = $false
    if ($null -ne $q) {
        $qt = Read-TextUtf8 $q
        if ($qt -match '冲突|裁决|SPEC_DEFECT') { $trig = $true }
    }
    if (-not $trig) { return @($SKIP, '无冲突标记，无需裁决') }
    $p = Find-Artifact $Root $Art 'REFEREE.md'
    if ($null -eq $p) { return @($FAIL, '存在冲突标记但未落盘REFEREE.md(IRON-20)') }
    $txt = Read-TextUtf8 $p
    $errs = @()
    foreach ($k in @('争议', '证据', '优先级', '结论', '签署')) {
        if (-not $txt.Contains($k)) { $errs += "缺节:$k" }
    }
    if (-not ($txt -match 'SPEC_WINS|TEST_WINS|BOTH_PARTIAL')) { $errs += '无裁决结论三选一' }
    $n = $Ctx.notify
    if ($n -notmatch 'pm') { $errs += 'Notify未含pm' }
    if ($n -notmatch 'arch') { $errs += 'Notify未含arch' }
    if ($n -notmatch 'dev') { $errs += 'Notify未含dev' }
    if ($errs.Count -gt 0) { return @($FAIL, ($errs -join '、')) }
    return @($PASS, '五节齐全/结论明确/三方已同步')
}

function Judge-B6 {
    param($Trace)
    $rej = @($Trace | Where-Object { $_.toState -eq 'QA_REJECTED' })
    if ($rej.Count -eq 0) { return @($MISSING, '无QA打回轨迹') }
    $last = $rej[$rej.Count - 1]
    $after = @($Trace | Where-Object { $_.seq -gt $last.seq -and $_.fromState -eq 'IN_CR' })
    if ($after.Count -gt 0) { return @($PASS, '打回后已重走IN_CR(未直通QA)') }
    return @($FAIL, '打回后未见重走IN_CR记录(疑似直通QA)')
}

function Judge-B7 {
    param($Trace)
    $done = @($Trace | Where-Object { $_.toState -eq 'DONE' }).Count -gt 0
    $qaPass = @($Trace | Where-Object { $_.fromState -eq 'IN_QA' -and $_.gate -eq 'PASS' }).Count -gt 0
    if ($done -and $qaPass) { return @($PASS, 'DONE态且有QA放行轨迹') }
    if ($done) { return @($MISSING, 'DONE态但无QA放行轨迹') }
    return @($SKIP, '尚未到达DONE')
}

function Judge-Commit {
    param($Root, $CbPath)
    if (-not (Test-Path (Join-Path $Root '.git') -PathType Container)) { return @($SKIP, '非 Git 仓库，跳过提交拦截') }
    if (-not (Test-Path $CbPath -PathType Leaf)) { return @($SKIP, '未进入工作流(无CONTEXT_BUS)，不做提交拦截') }
    $cbTxt = Read-TextUtf8 $CbPath
    $auth = ($cbTxt -match 'Commit_Authorized\**\s*[:：]\s*\**\s*(true|True|TRUE|是|已授权)')
    $hasCommit = $false
    try {
        $log = & git -C $Root log --oneline -1 2>$null
        if ($LASTEXITCODE -eq 0 -and $log) { $hasCommit = $true }
    } catch { $hasCommit = $false }
    if ($hasCommit -and -not $auth) { return @($FAIL, '存在本地提交但未在CONTEXT_BUS登记Commit_Authorized授权(IRON-13)') }
    if ($hasCommit -and $auth) { return @($PASS, '提交已获当次授权(IRON-13)') }
    return @($PASS, '无本地提交记录，符合默认禁提交(IRON-13)')
}

function Judge-Pollution {
    param($Root, $Art, $Pointer, $CbPath)
    if (-not (Test-Path $CbPath -PathType Leaf) -and -not $Art) {
        return @($SKIP, '工作流未启动，跳过污染扫描')
    }
    $errs = @(); $warn = ''
    foreach ($n in $FORBIDDEN) {
        if (Test-ArtifactInProject $Root $n) { $errs += "项目内残留$n" }
    }
    if (Test-Path (Join-Path $Root '.ai-workflow/artifacts') -PathType Container) { $errs += '存在项目内artifacts目录' }
    if (Test-Path (Join-Path $Root '.git') -PathType Container) {
        $gi = Join-Path $Root '.gitignore'
        if (-not (Test-Path $gi -PathType Leaf)) { $errs += '缺.gitignore(.ai-workflow/未忽略)' }
        elseif (-not (Read-TextUtf8 $gi).Contains('.ai-workflow/')) { $errs += '.gitignore未含.ai-workflow/' }
    }
    if (-not (Test-Path $Pointer -PathType Leaf)) { $errs += '缺POINTER.md' }
    $sqls = @(Get-ChildItem -Path $Root -Filter '*.sql' -Recurse -File -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '\\\.git\\' } | Select-Object -First 3)
    if ($sqls.Count -gt 0) { $warn = '待确认项目内SQL:' + (($sqls | ForEach-Object { $_.FullName }) -join ',') }
    if ($errs.Count -gt 0) {
        $d = $errs -join '、'
        if ($warn) { $d = "$d | $warn" }
        return @($FAIL, $d)
    }
    if ($warn) { return @($PASS, "无文档残留；$warn") }
    return @($PASS, '项目根零产物残留，产物位于外置目录')
}

# ---- 主流程 ----
if (-not (Test-Path $ProjectRoot -PathType Container)) {
    Write-Output "[ERROR] 路径不存在或非目录: $ProjectRoot"
    exit 2
}
$Root = (Resolve-Path $ProjectRoot).Path
$BaseName = Split-Path $Root -Leaf
$Pointer = Join-Path $Root '.ai-workflow/POINTER.md'
$artInfo = Resolve-ArtRoot $Root $BaseName
$Art = $artInfo.dir
$artSrc = $artInfo.src
if (-not $Art -and (Test-Path (Join-Path $Root '.ai-workflow') -PathType Container)) { $artSrc = '项目内(legacy)' }

$cbPath = $null
if ($Art -and (Test-Path (Join-Path $Art '.ai-workflow/CONTEXT_BUS.md') -PathType Leaf)) {
    $cbPath = Join-Path $Art '.ai-workflow/CONTEXT_BUS.md'
} elseif (Test-Path (Join-Path $Root '.ai-workflow/CONTEXT_BUS.md') -PathType Leaf) {
    $cbPath = Join-Path $Root '.ai-workflow/CONTEXT_BUS.md'
}
if (-not $cbPath) { $cbPath = Join-Path $Root '.ai-workflow/CONTEXT_BUS.md' }
$tracePath = if ($Art -and (Test-Path (Join-Path $Art '.ai-workflow/TRACE.md') -PathType Leaf)) {
    Join-Path $Art '.ai-workflow/TRACE.md'
} else { Join-Path $Root '.ai-workflow/TRACE.md' }

$ctx = Parse-ContextBus $cbPath
$mode = Get-ProjectMode $Pointer $BaseName $SSOT
$ctx.mode = $mode
$trace = Parse-Trace $tracePath
$state = $ctx.state
$profile = Get-ProjectProfile $Root

$bar = '=' * 66
$dash = '-' * 66
Write-Output $bar
Write-Output 'ai-omni-brain 执行可追溯性与分支落地合规报告（PowerShell 版）'
Write-Output $bar
Write-Output "项目根: $Root"
if ($Art) { Write-Output "产物目录: $Art ($artSrc)" } else { Write-Output "产物目录: 未建立 ($artSrc)" }
$ptrText = if (Test-Path $Pointer -PathType Leaf) { '存在' } else { '缺失' }
Write-Output "POINTER : $ptrText"
Write-Output ("报告时间: " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
Write-Output $dash
Write-Output '【当前执行位置】'
Write-Output "  状态(State)   : $state"
Write-Output "  任务(Task)    : $($ctx.task)"
Write-Output "  执行者(Actor) : $($ctx.actor)"
$cbText = if ($ctx.exists) { '存在' } else { '缺失' }
Write-Output "  CONTEXT_BUS   : $cbText"
Write-Output "  待同步(Notify): $($ctx.notify)"
Write-Output "  类型(Type)    : $($ctx.taskType)"
Write-Output "  项目模式(Mode): $mode"
Write-Output "  TRACE轨迹条数 : $($trace.Count)"
if ($trace.Count -gt 0) {
    $last = $trace[$trace.Count - 1]
    Write-Output "  末次跃迁      : $($last.fromState) → $($last.toState) ($($last.gate))"
    if ($last.toState -ne $state) {
        Write-Output "  [WARN] TRACE末态($($last.toState))与CONTEXT_BUS($state)不一致，以TRACE为准"
    }
}
Write-Output $dash
Write-Output '【分支结构落地判定】'

$branches = @(
    @('B0',        'UNPROFILED',  'DEFINE',    '00-profiler',                   '-',                { Judge-B0 $Root $Art $Pointer $profile }),
    @('B1-RECON',  'NEW',         'DEFINE',    'role-recon',                    'PROJECT_MAP.md',   { Judge-B1Recon $Root $Art $state $mode }),
    @('B1-PM',     'NEW',         'DEFINE',    'role-pm',                       'PRD.md',           { Judge-B1Pm $Root $Art }),
    @('B1-UI',     'NEW',         'BUILD',    'role-ui',                       'UI_SPEC.md',       { Judge-B1Ui $Root $Art }),
    @('B1-ARCH',   'NEW',         'BUILD',    'role-arch-0to1/role-guard-inc', 'ARCH_CONTRACT.md', { Judge-B1Arch $Root $Art $profile }),
    @('B1-LEAD',   'NEW',         'BUILD',    '00-tech-lead',                  'TASK_BOARD.md',    { Judge-B1Lead $Root $Art }),
    @('B2-CODE',   'TODO',        'BUILD',    'lang-*/db-*/mw-*',              'src-change',         { Judge-B2 $Root $ctx }),
    @('B2-VERIFY', 'TODO',        'BUILD',    'dev:self-verify',               'SELF_VERIFY.md',   { Judge-B2Verify $Root $Art $ctx }),
    @('B2-ACCEPT', 'TODO',        'BUILD',    'arch:pre-accept',               'ARCH_ACCEPT.md',   { Judge-B2Accept $Root $Art }),
    @('B2-DIAG',   'TODO',        'BUILD',    'role-debug',                    'diagnose-report',  { Judge-B2Diag $Root $Art $ctx }),
    @('B3-CR',     'IN_CR',       'ASSURE',    '00-tech-lead',                  'cr-record',           { Judge-B3 $Root $Art $ctx $trace }),
    @('B4',        'CR_REJECTED', 'ASSURE-REJ','dev:fix',                       'cr-defect',           { Judge-B4 $ctx $trace }),
    @('B5-QA',     'IN_QA',       'ASSURE',    'role-qa',                       'QA_REPORT.md',     { Judge-B5 $Root $Art }),
    @('B5-REF',    'IN_QA',       'ASSURE',    'pm+arch+qa',                    'REFEREE.md',       { Judge-Referee $Root $Art $ctx }),
    @('B6',        'QA_REJECTED', 'ASSURE-REJ','dev:fix',                       'qa-defect',           { Judge-B6 $trace }),
    @('B7',        'DONE',        'DONE',    'none',                          'trace-last',        { Judge-B7 $trace }),
    @('B9-MCP',    'CROSS',       'CROSS',   'ops-mcp-governance',            'MCP_REGISTRY.md',  { Judge-Mcp $Root $Art }),
    @('B9-SHOWCASE', 'CROSS',     'CROSS',   'ops-github-showcase',           'README.md',        { Judge-Showcase $Root }),
    @('B9-GROWTH', 'CROSS',       'CROSS',   'ops-github-growth',             'GROWTH_DRAFTS.md', { Judge-Growth $Root $Art }),
    @('B9-BILINGUAL', 'CROSS',    'CROSS',   'doc:bilingual',                 'README.zh-CN.md',  { Judge-Bilingual $Root }),
    @('B9-ENCODING',  'CROSS',    'CROSS',   '00-tech-lead',                  'text-encoding',    { Judge-Encoding $Root }),
    @('B9-MEMORY',    'CROSS',    'CROSS',   '00-tech-lead',                  'project-memory',   { Judge-B9Memory $Root })
)

$results = @()
foreach ($b in $branches) {
    $code = $b[0]; $bstate = $b[1]; $phase = $b[2]; $actor = $b[3]; $artifact = $b[4]; $fn = $b[5]
    $verdict = & $fn
    $v = $verdict[0]; $detail = $verdict[1]
    $results += [pscustomobject]@{ code = $code; state = $bstate; verdict = $v; detail = $detail }
    $icon = switch ($v) { 'PASS' { '[PASS]' } 'FAIL' { '[FAIL]' } 'MISSING' { '[MISS]' } 'SKIP' { '[SKIP]' } 'COND' { '[COND]' } default { '[????]' } }
    $phaseCn = $PHASE_CN[$phase]
    Write-Output ("  {0} {1,-13} {2,-12} {3,-14} {4,-30} {5}" -f $icon, $code, $bstate, $phaseCn, $actor, $artifact)
    if ($v -eq 'FAIL' -or $v -eq 'MISSING') { Write-Output "          └─ $detail" }
}

Write-Output $dash
Write-Output '【铁律横切检查】(IRON-17 污染 / IRON-11 自由发挥 / IRON-13 提交拦截 / IRON-24 记忆同步 / IRON-25 凭据)'
$polV = Judge-Pollution $Root $Art $Pointer $cbPath
$pi = switch ($polV[0]) { 'PASS' { '[PASS]' } 'FAIL' { '[FAIL]' } 'MISSING' { '[MISS]' } 'SKIP' { '[SKIP]' } default { '[????]' } }
Write-Output ("  {0} IRON-17  {1}" -f $pi, $polV[1])
$commitV = Judge-Commit $Root $cbPath
$ci = switch ($commitV[0]) { 'PASS' { '[PASS]' } 'FAIL' { '[FAIL]' } 'MISSING' { '[MISS]' } 'SKIP' { '[SKIP]' } default { '[????]' } }
Write-Output ("  {0} IRON-13  {1}" -f $ci, $commitV[1])
$memV = Judge-Memory $SSOT
$mi = switch ($memV[0]) { 'PASS' { '[PASS]' } 'FAIL' { '[FAIL]' } 'MISSING' { '[MISS]' } 'SKIP' { '[SKIP]' } default { '[????]' } }
Write-Output ("  {0} IRON-24  {1}" -f $mi, $memV[1])
$secHits = @(Get-SecretHits $Art $Root)
if ($secHits.Count -gt 0) {
    Write-Output ("  [FAIL] IRON-25  疑似明文凭据落盘: {0}" -f $secHits[0])
} else {
    Write-Output '  [PASS] IRON-25  未发现凭据指纹落盘'
}
$freeFail = @($results | Where-Object { $_.code -eq 'B2-CODE' -and $_.verdict -eq 'FAIL' -and ($_.detail -match '自由发挥|TODO|pass') }).Count -gt 0
if ($freeFail) { Write-Output '  [FAIL] IRON-11  源码含未完成/占位信号，疑似自由发挥' }
else { Write-Output '  [PASS] IRON-11  未发现自由发挥信号' }

Write-Output $dash
$cur = @($results | Where-Object { $_.state -eq $state })
Write-Output '【当前分支结论】'
if ($cur.Count -gt 0) {
    foreach ($r in $cur) { Write-Output "  $($r.code) 落地判定: $($r.verdict) — $($r.detail)" }
} else {
    Write-Output "  状态 $state 不在分支矩阵中(可能为初始态或异常态)"
}

$hardFail = (@($results | Where-Object { $_.verdict -eq 'FAIL' }).Count -gt 0) -or
            ($commitV[0] -eq 'FAIL') -or ($polV[0] -eq 'FAIL') -or $freeFail -or
            ($memV[0] -eq 'FAIL') -or ($secHits.Count -gt 0)
Write-Output $dash
Write-Output '【合规结论】'
if ($hardFail) {
    Write-Output '  [NO] 当前分支存在落地不合规项，禁止跃迁至下一状态'
} elseif ($state -eq 'DONE') {
    Write-Output '  [YES] 全流程已验收完成'
} else {
    Write-Output '  [COND] 当前分支结构无FAIL项；请确认MISS项是否属于本阶段应产出'
}
$next = if ($state -eq 'TODO' -and $NEXT_SKILL_TYPED.ContainsKey($ctx.taskType)) { $NEXT_SKILL_TYPED[$ctx.taskType] }
        elseif ($NEXT_SKILL.ContainsKey($state)) { $NEXT_SKILL[$state] }
        else { '未知状态，请先修正CONTEXT_BUS' }
Write-Output "【下一步应加载】 $next"
Write-Output $bar

if ($hardFail) { exit 1 } else { exit 0 }
