# ============================================================================
# 专用分发包同步器（PowerShell 5.1+ 零依赖，与 sync_packages.sh 等价）
#
# 用法：
#   powershell -NoProfile -ExecutionPolicy Bypass -File sync_packages.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File sync_packages.ps1 -Check
#
# 退出码：0 = SYNC_OK；1 = 漂移/清单错误；2 = 路径或环境错误
# ============================================================================
param(
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
if ([Console]::IsOutputRedirected) {
    $script:OutStream = New-Object System.IO.StreamWriter([Console]::OpenStandardOutput(), $Utf8NoBom)
    $script:OutStream.AutoFlush = $true
    function Say([string]$s) { $script:OutStream.WriteLine($s) }
} else {
    try { [Console]::OutputEncoding = $Utf8NoBom } catch { }
    function Say([string]$s) { [Console]::Out.WriteLine($s) }
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Repo = Split-Path -Parent $ScriptDir
$Kb = Join-Path $Repo 'skills/ai-omni-brain-sre/references/knowledge-base'
$Pkg = Join-Path $Repo 'packages'
$Manifest = Join-Path $Pkg 'manifest.tsv'

if (-not (Test-Path -LiteralPath $Manifest -PathType Leaf)) { Say "[ERROR] 清单不存在: $Manifest"; exit 2 }
if (-not (Test-Path -LiteralPath $Kb -PathType Container)) { Say "[ERROR] 总库不存在: $Kb"; exit 2 }

$Err = 0
$N = 0
$Expected = New-Object System.Collections.Generic.List[string]
$SyncRows = New-Object System.Collections.Generic.List[string]

$Text = [System.IO.File]::ReadAllText($Manifest, $Utf8NoBom)
foreach ($line in ($Text -split "`n")) {
    $line = $line.TrimEnd("`r")
    if ($line -eq '' -or $line.StartsWith('#')) { continue }
    $parts = $line -split "`t"
    if ($parts.Count -ne 3) { Say "[ERROR] 清单字段不全: $line"; $Err++; continue }
    $src = $parts[0]; $pkgName = $parts[1]; $dst = $parts[2]
    if ($pkgName -notin @('product', 'qa')) { Say "[ERROR] 未知目标包: $pkgName"; $Err++; continue }
    if ($dst.Contains('..') -or $dst.StartsWith('/')) { Say "[ERROR] 非法目标路径: $dst"; $Err++; continue }
    if ($src -match '^(templates|scripts)/') { $from = Join-Path $Repo ($src -replace '/', [IO.Path]::DirectorySeparatorChar) }
    else { $from = Join-Path $Kb ($src -replace '/', [IO.Path]::DirectorySeparatorChar) }
    $to = Join-Path (Join-Path $Pkg $pkgName) ($dst -replace '/', [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath $from -PathType Leaf)) { Say "[FAIL] 来源文件缺失: $src"; $Err++; continue }
    $N++
    $rel = "$pkgName/$dst"
    $Expected.Add($rel)
    if ($Check) {
        if (-not (Test-Path -LiteralPath $to -PathType Leaf)) {
            Say "[DRIFT] 缺少: $rel"
            Say '[FIX]  运行 scripts/sync_packages.ps1'
            $Err++
        } else {
            $h1 = (Get-FileHash -LiteralPath $from -Algorithm SHA256).Hash.ToLower()
            $h2 = (Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash.ToLower()
            if ($h1 -ne $h2) {
                Say "[DRIFT] 内容不一致: $rel"
                Say "[FIX]  改总库 $src 后重跑同步，禁改副本"
                $Err++
            } else { Say "[PASS] $rel" }
        }
    } else {
        $dir = Split-Path -Parent $to
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Copy-Item -LiteralPath $from -Destination $to -Force
        Say "[SYNC] $rel <- $src"
        $h = (Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash.ToLower()
        $SyncRows.Add("| $pkgName | $dst | $src | ``$h`` |")
    }
}

# 副本目录里不应存在清单外的文件
$found = New-Object System.Collections.Generic.List[string]
foreach ($d in @((Join-Path $Pkg 'product/references'), (Join-Path $Pkg 'qa/references'), (Join-Path $Pkg 'product/memory'), (Join-Path $Pkg 'qa/memory'))) {
    if (Test-Path -LiteralPath $d -PathType Container) {
        Get-ChildItem -LiteralPath $d -Recurse -File | ForEach-Object {
            $f = $_.FullName.Substring($Pkg.Length + 1).Replace('\', '/')
            $found.Add($f)
        }
    }
}
foreach ($extra in ($found | Where-Object { $Expected -notcontains $_ })) {
    Say "[EXTRA] 清单外副本: $extra"
    $Err++
}

if (-not $Check -and $Err -eq 0) {
    $stamp = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# 专用包同步记录（自动生成，禁手改）')
    $lines.Add('')
    $lines.Add("- 生成时间: ``$stamp``")
    $lines.Add('- 引擎: `powershell`')
    $lines.Add('- 事实源: `skills/ai-omni-brain-sre/references/knowledge-base/`')
    $lines.Add('- 清单: `packages/manifest.tsv`')
    $lines.Add('- 摘要算法: `SHA256`')
    $lines.Add("- 条目数: ``$N``")
    $lines.Add('')
    $lines.Add('| 目标包 | 目标文件 | 来源分片 | SHA256 |')
    $lines.Add('| :--- | :--- | :--- | :--- |')
    foreach ($r in $SyncRows) { $lines.Add($r) }
    [System.IO.File]::WriteAllLines((Join-Path $Pkg 'SYNC.md'), $lines, $Utf8NoBom)
    Say "[WRITE] packages/SYNC.md（$N 条）"
}

Say ('-' * 66)
if ($Err -eq 0) {
    if ($Check) { Say "SYNC_OK（$N 条，无漂移）" } else { Say "SYNC_OK（已同步 $N 条）" }
    exit 0
}
if ($Check) { Say "SYNC_DRIFT（$Err 项异常，禁交付）" } else { Say "SYNC_FAIL（$Err 项异常）" }
exit 1
