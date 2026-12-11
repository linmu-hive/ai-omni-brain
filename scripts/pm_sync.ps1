# ============================================================================
# 项目记忆同步闭环与漂移检查（PowerShell 5.1+，与 pm_sync.sh 等价）
#
# 用法：
#   powershell -File pm_sync.ps1 -Init -MemDir <dir> -Hash8 <hash8>
#   powershell -File pm_sync.ps1 -MemDir <dir> -Domain <域> -File <路径> -Fact <结论> -Evidence <锚点>
#   powershell -File pm_sync.ps1 -Check -MemDir <dir>
# 退出码：0 = MEMORY_OK / MEMORY_SYNC_OK / MEMORY_INIT_OK；1 = MEMORY_DRIFT / MEMORY_BUDGET_FAIL；2 = 参数错误
# ============================================================================
param(
    [string]$MemDir,
    [string]$Domain,
    [string]$File,
    [string]$Fact,
    [string]$Evidence,
    [string]$Hash8,
    [switch]$Init,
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

$Domains = @('core','product','qa','ui-design','ui-test','ops')
$SizeLimit = 8192
function W([string]$p, [string]$t) { [IO.File]::WriteAllText($p, $t, $Utf8NoBom) }
function A([string]$p, [string]$t) { [IO.File]::AppendAllText($p, $t, $Utf8NoBom) }
function ReadText([string]$p) { return [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) }
function Epoch { return [int][DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }

function Get-ShaHex([string]$text) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $b = $sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($text)); $s = ''; foreach ($x in $b) { $s += $x.ToString('x2') }; return $s } finally { $sha.Dispose() }
}
function Get-Fingerprint([string]$d) {
    $sb = (ReadText (Join-Path $d 'CHANGELOG.md'))
    foreach ($f in (Get-ChildItem (Join-Path $d 'domains') -Filter '*.md' | Sort-Object Name)) { $sb += (ReadText $f.FullName) }
    return (Get-ShaHex $sb).Substring(0, 16)
}
function Get-Meta([string]$d, [string]$key) {
    foreach ($l in ([IO.File]::ReadAllLines((Join-Path $d 'META.tsv'), [Text.Encoding]::UTF8))) {
        $p = $l -split "`t"; if ($p.Count -ge 2 -and $p[0] -eq $key) { return $p[1] }
    }
    return ''
}
function Emit-Keys([string]$s) {
    $out = New-Object System.Collections.Generic.List[string]
    $L = $s.Length
    for ($i = 0; $i -lt $L - 1; $i++) {
        $a = $s[$i]; $b = $s[$i + 1]
        if ([int]$a -lt 128 -or [int]$b -lt 128) { continue }
        $punct = '，。、；：？！“”‘’（）《》【】…—·「」『』'
        if ($punct.Contains($a) -or $punct.Contains($b)) { continue }
        $out.Add([string]$a + [string]$b)
    }
    foreach ($t in ($s -split '[^A-Za-z0-9_.-]+')) {
        if ($t.Length -ge 3 -and $t -match '[A-Za-z]') { $out.Add($t.ToLowerInvariant()) }
    }
    return ,$out
}
function Build-Index([string]$d, [int]$seq) {
    $best = @{}
    foreach ($f in (Get-ChildItem (Join-Path $d 'domains') -Filter '*.md' | Sort-Object Name)) {
        $dom = [IO.Path]::GetFileNameWithoutExtension($f.Name)
        $lines = [IO.File]::ReadAllLines($f.FullName, [Text.Encoding]::UTF8)
        $blk = 1
        $inCode = $false
        for ($i = 0; $i -lt $lines.Count; $i++) {
            $ln = $i + 1; $line = $lines[$i]
            if ($line -match '^\s*```') { $inCode = -not $inCode; continue }
            if ($inCode) { continue }
            $isHead = $line -match '^#{2}\s'
            if ($isHead) { $blk = $ln }
            if ($line -match '^\s*$' -or $line -match '^>') { continue }
            foreach ($k in (Emit-Keys $line)) {
                $kk = $k + "`t" + $dom
                if (-not $best.ContainsKey($kk) -or $ln -gt $best[$kk].Ln) {
                    $best[$kk] = @{ Ln = $ln; Blk = $blk }
                }
            }
        }
    }
    $rows = New-Object System.Collections.Generic.List[string]
    foreach ($kk in $best.Keys) {
        $p = $kk -split "`t"; $v = $best[$kk]
        $rows.Add($p[0] + "`t" + $p[1] + "`tdomains/" + $p[1] + '.md:' + $v.Blk + '-' + $v.Ln + "`t" + $seq)
    }
    $arr = $rows.ToArray()
    [Array]::Sort($arr, [System.StringComparer]::Ordinal)
    $text = ''
    foreach ($r in $arr) { $text += $r + "`n" }
    return $text
}
function Test-Budget([string]$d) {
    $bad = 0
    $paths = @((Join-Path $d 'PROJECT_MEMORY.md')) + @(Get-ChildItem (Join-Path $d 'domains') -Filter '*.md' | ForEach-Object { $_.FullName })
    foreach ($p in $paths) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $sz = (Get-Item -LiteralPath $p).Length
        if ($sz -gt $SizeLimit) { Say "[FAIL] 超 8KB: $p ($sz B)"; $bad++ }
    }
    return $bad
}

if ([string]::IsNullOrWhiteSpace($MemDir)) { Say '[ERROR] 必须给 -MemDir'; exit 2 }

# ---------------------------------------------------------------- -Init
if ($Init) {
    $h = if ([string]::IsNullOrWhiteSpace($Hash8)) { 'unknown' } else { $Hash8 }
    $dd = Join-Path $MemDir 'domains'
    if (-not (Test-Path $dd)) { [void](New-Item -ItemType Directory -Path $dd -Force) }
    $t = Epoch
    $pm = "# Project Memory $h`n" +
          "- **Project**: $h | **Mode**: 0-TO-1 | **Stack**: 待定`n" +
          "- **Hash8**: ``$h`` | **Seq**: ``0`` | **Updated_At**: ``$t```n" +
          '- **Domains**: `core,product,ui-design,qa,ui-test,ops`' + "`n" +
          '- **Entry**: 待登记 | **Contract**: 待登记' + "`n" +
          '- **Conventions**: 枚举 / DTO / GET+POST / 逻辑删除' + "`n" +
          '- **Recent**: seq=0 domain=core fact=初始化' + "`n" +
          '- **Load_Budget**: 入口 8KB / 域片 3x8KB / 总量 24KB' + "`n"
    W (Join-Path $MemDir 'PROJECT_MEMORY.md') $pm
    W (Join-Path $MemDir 'CHANGELOG.md') "# Changelog（追加式，禁改历史行）`nseq=0 domain=core file=NONE fact=初始化 evidence=INIT supersedes=NONE`n"
    foreach ($d in $Domains) {
        $p = Join-Path $dd ($d + '.md')
        if (-not (Test-Path $p)) { W $p ("# 域记忆：${d}`n`n## 事实`n（每条带 #<锚点>）`n`n## 决策`n（D-<序号>：依据 / 结论 / 生效 seq）`n`n## 变更锚点`n") }
    }
    $fp = Get-Fingerprint $MemDir
    W (Join-Path $MemDir 'META.tsv') ("Seq`t0`nUpdated_At`t$t`nFingerprint`t$fp`nDomain_Count`t6`n")
    W (Join-Path $MemDir 'INDEX.tsv') (Build-Index $MemDir 0)
    Say 'MEMORY_INIT_OK seq=0 domains=6'
    exit 0
}

# ---------------------------------------------------------------- -Check
if ($Check) {
    $bad = 0
    foreach ($f in @('PROJECT_MEMORY.md','CHANGELOG.md','INDEX.tsv','META.tsv')) {
        if (-not (Test-Path (Join-Path $MemDir $f) -PathType Leaf)) { Say "[FAIL] 缺五类文件之一: $f"; $bad++ }
    }
    if (-not (Test-Path (Join-Path $MemDir 'domains') -PathType Container)) { Say '[FAIL] 缺 domains/ 目录'; $bad++ }
    if ($bad -gt 0) { Say "MEMORY_DRIFT（$bad 项异常）"; exit 1 }

    $cseq = 0
    foreach ($l in ([IO.File]::ReadAllLines((Join-Path $MemDir 'CHANGELOG.md'), [Text.Encoding]::UTF8))) {
        if ($l -match '^seq=([0-9]+)') { $v = [int]$Matches[1]; if ($v -gt $cseq) { $cseq = $v } }
    }
    $iseq = 0
    foreach ($l in ([IO.File]::ReadAllLines((Join-Path $MemDir 'INDEX.tsv'), [Text.Encoding]::UTF8))) {
        $p = $l -split "`t"; if ($p.Count -ge 4) { $v = [int]$p[3]; if ($v -gt $iseq) { $iseq = $v } }
    }
    $mseq = [int](Get-Meta $MemDir 'Seq')
    $mfp = Get-Meta $MemDir 'Fingerprint'
    if ($cseq -ne $iseq -or $cseq -ne $mseq) { Say "[FAIL] Seq 不一致: CHANGELOG=$cseq INDEX=$iseq META=$mseq"; $bad++ }
    $fp = Get-Fingerprint $MemDir
    if ($fp -ne $mfp) { Say "[FAIL] 指纹漂移: META=$mfp 实算=$fp"; $bad++ }
    $fresh = Build-Index $MemDir $mseq
    if ($fresh -ne (ReadText (Join-Path $MemDir 'INDEX.tsv'))) { Say '[FAIL] INDEX 过期（域片已变，须重建）'; $bad++ }
    $bad += (Test-Budget $MemDir)
    Say '------------------------------------------------------------------'
    if ($bad -eq 0) { Say "MEMORY_OK（seq=$mseq，五类齐全，预算达标）"; exit 0 }
    Say "MEMORY_DRIFT（$bad 项异常，禁带漂移改文件）"
    exit 1
}

# ---------------------------------------------------------------- 四步同步
if ([string]::IsNullOrWhiteSpace($Domain) -or [string]::IsNullOrWhiteSpace($File) -or [string]::IsNullOrWhiteSpace($Fact) -or [string]::IsNullOrWhiteSpace($Evidence)) {
    Say '[ERROR] 同步模式需 -Domain -File -Fact -Evidence'; exit 2
}
if ($Domains -notcontains $Domain) { Say "[ERROR] 非法域名 $Domain"; exit 2 }
if ($Fact -match '\s' -or $Evidence -match '\s') { Say '[ERROR] fact/evidence 禁含空格'; exit 2 }
foreach ($f in @('PROJECT_MEMORY.md','CHANGELOG.md','INDEX.tsv','META.tsv')) {
    if (-not (Test-Path (Join-Path $MemDir $f) -PathType Leaf)) { Say "[ERROR] 记忆未初始化: 缺 $f"; exit 2 }
}
if (-not (Test-Path (Join-Path (Join-Path $MemDir 'domains') ($Domain + '.md')))) { Say "[ERROR] 缺域片: $Domain"; exit 2 }

$old = [int](Get-Meta $MemDir 'Seq')
$bus = Join-Path $env:USERPROFILE '.ai-omni-brain\memory\SYNC_BUS.md'
$bseq = 0
if (Test-Path $bus) { foreach ($l in ([IO.File]::ReadAllLines($bus, [Text.Encoding]::UTF8))) { if ($l -match 'Seq.*`([0-9]+)`') { $bseq = [int]$Matches[1]; break } } }
$new = $old + 1; if ($bseq -ge $new) { $new = $bseq + 1 }

A (Join-Path $MemDir 'CHANGELOG.md') "seq=$new domain=$Domain file=$File fact=$Fact evidence=$Evidence supersedes=NONE`n"
A (Join-Path (Join-Path $MemDir 'domains') ($Domain + '.md')) "- #$Evidence seq=$new file=$File fact=$Fact`n"
W (Join-Path $MemDir 'INDEX.tsv') (Build-Index $MemDir $new)
$fp = Get-Fingerprint $MemDir; $t = Epoch
W (Join-Path $MemDir 'META.tsv') ("Seq`t$new`nUpdated_At`t$t`nFingerprint`t$fp`nDomain_Count`t6`n")
$pmp = Join-Path $MemDir 'PROJECT_MEMORY.md'
$lines = @()
foreach ($l in ([IO.File]::ReadAllLines($pmp, [Text.Encoding]::UTF8))) {
    if ($l -match '^- \*\*Recent\*\*') { $lines += "- **Recent**: seq=$new domain=$Domain fact=$Fact" } else { $lines += $l }
}
W $pmp (($lines -join "`n") + "`n")

if ((Test-Budget $MemDir) -gt 0) { Say 'MEMORY_BUDGET_FAIL（域片超 8KB，收窄后重跑）'; exit 1 }
Say "MEMORY_SYNC_OK seq=$new domain=$Domain evidence=$Evidence"
exit 0
