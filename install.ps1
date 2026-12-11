# ai-omni-brain v3.0 installer (Windows PowerShell 5.1+)
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch { }
$ErrorActionPreference = 'Stop'

$SSOT = Join-Path $HOME '.ai-omni-brain'
$RepoDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Stamp = Get-Date -Format 'yyyyMMddHHmmss'
$GitIgnore = Join-Path $HOME '.gitignore_global'

function Log([string]$msg) { Write-Output $msg }

function Test-IsJsLink([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $false }
    $item = Get-Item -Force -LiteralPath $Path
    if ($item.LinkType -ne 'SymbolicLink') { return $false }
    $target = $item.Target
    return ($target -and ($target -eq $SSOT -or $target.StartsWith($SSOT + '\')))
}

function Backup-IfNeeded([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    if (Test-IsJsLink $Path) { Log "[SKIP] $Path 已指向 SSOT，保留"; return }
    $bak = "$Path.bak.$Stamp"
    Rename-Item -LiteralPath $Path -NewName (Split-Path -Leaf $bak)
    Log "[BAK] $Path -> $bak"
}

function Link-File([string]$Src, [string]$Dst) {
    $dir = Split-Path -Parent $Dst
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Backup-IfNeeded $Dst
    try {
        New-Item -ItemType SymbolicLink -Path $Dst -Target $Src -ErrorAction Stop | Out-Null
        Log "[LINK] $Dst -> $Src"
    } catch [UnauthorizedAccessException] {
        Copy-Item -LiteralPath $Src -Destination $Dst -Force
        Log "[COPY-FALLBACK] $Dst 无管理员权限，已强制复制文件: $Src"
    }
}

function Link-Dir([string]$Src, [string]$Dst) {
    $dir = Split-Path -Parent $Dst
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Backup-IfNeeded $Dst
    try {
        New-Item -ItemType SymbolicLink -Path $Dst -Target $Src -ErrorAction Stop | Out-Null
        Log "[LINK] $Dst -> $Src"
    } catch [UnauthorizedAccessException] {
        New-Item -ItemType Junction -Path $Dst -Target $Src -Force | Out-Null
        Log "[JUNCTION-FALLBACK] $Dst 无管理员权限，已降级为目录联接: $Src"
    }
}

# 1. SSOT initialization and full sync.
New-Item -ItemType Directory -Path (Join-Path $SSOT 'memory') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $SSOT 'memory\shards') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $SSOT 'agents') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $SSOT 'sessions') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $SSOT 'artifacts') -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $RepoDir 'CORE_ROUTER.md') -Destination (Join-Path $SSOT 'CORE_ROUTER.md') -Force
$SkillsDst = Join-Path $SSOT 'skills'
New-Item -ItemType Directory -Path $SkillsDst -Force | Out-Null
Copy-Item -Path (Join-Path $RepoDir 'skills\*') -Destination $SkillsDst -Recurse -Force
Log "[OK] SSOT 初始化完成: $SSOT"

# 1.1 Cross-agent sync bus (IRON-24): create once, never reset Seq.
$bt = [char]96
$bus = Join-Path $SSOT 'memory\SYNC_BUS.md'
$now = [int][double]::Parse((Get-Date -UFormat %s))
if (-not (Test-Path -LiteralPath $bus -PathType Leaf)) {
    $lines = @(
        '# Sync Bus',
        ('- **Seq**: ' + $bt + '1' + $bt),
        ('- **Last_Writer**: ' + $bt + 'installer' + $bt),
        ('- **Updated_At**: ' + $bt + $now + $bt),
        ('- **Pending_Writers**: ' + $bt + 'NONE' + $bt),
        ('- **Shards**: ' + $bt + 'NONE' + $bt)
    )
    Set-Content -LiteralPath $bus -Value $lines -Encoding UTF8
    Log "[WRITE] $bus (Seq=1)"
} else { Log '[SKIP] SYNC_BUS.md 已存在，保留原 Seq' }

# 1.2 Register this client as an agent with Seen_Seq = current bus Seq.
$busSeq = '1'
if (Test-Path -LiteralPath $bus -PathType Leaf) {
    $t = [System.IO.File]::ReadAllText($bus)
    if ($t -match 'Seq[^`]*`(\d+)`') { $busSeq = $Matches[1] }
}
foreach ($a in @('workbuddy', 'codex', 'cursor', 'qwen')) {
    $st = Join-Path $SSOT ('agents\' + $a + '.state')
    $lines = @(
        '# Agent State',
        ('- **Agent_ID**: ' + $bt + $a + $bt),
        ('- **State**: ' + $bt + 'UNPROFILED' + $bt),
        ('- **Task_ID**: ' + $bt + 'NONE' + $bt),
        ('- **Seen_Seq**: ' + $bt + $busSeq + $bt),
        ('- **Heartbeat_At**: ' + $bt + $now + $bt),
        ('- **Hold_Lock**: ' + $bt + 'NONE' + $bt)
    )
    Set-Content -LiteralPath $st -Value $lines -Encoding UTF8
    Log "[WRITE] $st"
}

# 1.3 专用分发包同步（总库 -> 产品/测试两份包，每次安装都同步一份）
$syncScript = Join-Path $RepoDir 'scripts\sync_packages.ps1'
if (Test-Path -LiteralPath $syncScript -PathType Leaf) {
    & powershell -NoProfile -ExecutionPolicy Bypass -File $syncScript
    if ($LASTEXITCODE -ne 0) { Log '[FAIL] 专用包同步失败'; exit 1 }
    Log '[OK] 专用包已与总库同步'
}

# 1.4 项目记忆运行态目录（IRON-36；具体项目由 pm_sync.ps1 -Init 按需初始化）
$memRoot = Join-Path $env:USERPROFILE '.ai-omni-brain\memory\projects'
if (-not (Test-Path -LiteralPath $memRoot)) { New-Item -ItemType Directory -Path $memRoot -Force | Out-Null }
Log "[OK] 项目记忆目录就绪: $memRoot（用 pm_sync.ps1 -Init 初始化具体项目）"

# 2-3. Four-client routing with non-destructive backup.
Link-File (Join-Path $SSOT 'CORE_ROUTER.md') (Join-Path $HOME '.codex\AGENTS.md')
Link-Dir $SkillsDst (Join-Path $HOME '.codex\skills')

# Cursor: fixed header + full router content, materialized as a real file.
$CursorRule = Join-Path $HOME '.cursor\rules\00-omni-brain.mdc'
$CursorDir = Split-Path -Parent $CursorRule
if (-not (Test-Path -LiteralPath $CursorDir)) { New-Item -ItemType Directory -Path $CursorDir -Force | Out-Null }
Backup-IfNeeded $CursorRule
$header = @('---','description: AI Omni-Brain Core Router','alwaysApply: true','---','')
$body = Get-Content -LiteralPath (Join-Path $SSOT 'CORE_ROUTER.md') -Raw -Encoding UTF8
Set-Content -LiteralPath $CursorRule -Value (($header -join "`n") + "`n" + $body) -Encoding UTF8
Log "[WRITE] $CursorRule (头部 + 全文)"
Link-Dir $SkillsDst (Join-Path $HOME '.cursor\skills')

Link-File (Join-Path $SSOT 'CORE_ROUTER.md') (Join-Path $HOME '.workbuddy\GLOBAL_RULES.md')
Link-Dir $SkillsDst (Join-Path $HOME '.workbuddy\skills')

Link-File (Join-Path $SSOT 'CORE_ROUTER.md') (Join-Path $HOME '.qwen\AGENTS.md')
Link-Dir $SkillsDst (Join-Path $HOME '.qwen\skills')

# 5. Global git ignore de-duplication.
if (-not (Test-Path -LiteralPath $GitIgnore)) { Set-Content -LiteralPath $GitIgnore -Value '' -Encoding UTF8 }
$lines = Get-Content -LiteralPath $GitIgnore
if ($lines -notcontains '.ai-workflow/') {
    Add-Content -LiteralPath $GitIgnore -Value '.ai-workflow/' -Encoding UTF8
    Log "[WRITE] 追加 .ai-workflow/ 到 $GitIgnore"
} else {
    Log "[SKIP] .ai-workflow/ 已存在"
}
git config --global core.excludesfile $GitIgnore

# 6. Idempotency health check.
Log '--- HEALTH CHECK ---'
$fail = 0
function Check-File([string]$Path) {
    if (Test-Path -LiteralPath $Path -PathType Leaf) { Log "[OK] $Path" } else { Log "[FAIL] $Path"; $script:fail++ }
}
function Check-Dir([string]$Path) {
    if (Test-Path -LiteralPath $Path -PathType Container) { Log "[OK] $Path" } else { Log "[FAIL] $Path"; $script:fail++ }
}
Check-File (Join-Path $HOME '.codex\AGENTS.md')
Check-Dir (Join-Path $HOME '.codex\skills')
Check-File $CursorRule
Check-Dir (Join-Path $HOME '.cursor\skills')
Check-File (Join-Path $HOME '.workbuddy\GLOBAL_RULES.md')
Check-Dir (Join-Path $HOME '.workbuddy\skills')
Check-File (Join-Path $HOME '.qwen\AGENTS.md')
Check-Dir (Join-Path $HOME '.qwen\skills')
Check-File $bus
Check-Dir (Join-Path $SSOT 'memory\shards')
Check-Dir (Join-Path $SSOT 'agents')
Check-Dir (Join-Path $SSOT 'sessions')

if ($fail -eq 0) { Log '[OK] 四端体检全部通过'; exit 0 } else { Log "[FAIL] 共 $fail 项未通过"; exit 1 }
