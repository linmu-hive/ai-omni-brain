# ============================================================================
# UI 测试基线与报告校验器（PowerShell 5.1+，与 check_ui_baseline.sh 等价）
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File check_ui_baseline.ps1 <基线或报告.md>
# ============================================================================
param([Parameter(Position = 0)][string]$Path)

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
if ([string]::IsNullOrWhiteSpace($Path)) { Say '[ERROR] 用法: check_ui_baseline.ps1 <基线或报告.md>'; exit 2 }
if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { Say "[ERROR] 文件不存在: $Path"; exit 2 }

$Text = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $Path).Path, $Utf8NoBom)
$script:Pass = 0; $script:Fail = 0; $script:Warn = 0
function P([string]$m) { $script:Pass++; Say "[PASS] $m" }
function F([string]$m, [string]$fix) { $script:Fail++; Say "[FAIL] $m"; Say "[FIX]  $fix" }
function W([string]$m) { $script:Warn++; Say "[WARN] $m" }
function Has([string]$re) { return [regex]::IsMatch($Text, $re, [System.Text.RegularExpressions.RegexOptions]::Multiline) }
function Cnt([string]$re) { return ([regex]::Matches($Text, $re)).Count }

Say "UI 测试基线/报告校验: $Path"
Say ('-' * 66)

if (Has 'file_key|fileKey|figma.com/(file|design)/') { P 'Figma file key' } else { F '缺 Figma file key' '写 file key 与文件路径（UT-01）' }
if (Has 'node-id|[0-9]+-[0-9]+') { P 'node-id 存在' } else { F '缺 node-id' '每个 PAGE-ID 至少 1 个 node-id' }
if (Has 'version|branch') {
    if (Has 'latest|最新稿|以现状为准') { F '版本写 latest/最新稿' '锁具体 version 或 branch key（UT-02）' } else { P '版本已锁定（非 latest）' }
} else { F '缺版本锁定' '写 REST /v1/files 的 version；禁「最新稿」' }

$pg = Cnt 'PAGE-[0-9]{2}'
if ($pg -ge 1) { P "PAGE-ID 引用: $pg 处" } else { F '缺 PAGE-ID' '基线须按页面拆分，帧名与 UI_SPEC 一致' }
if (Has '\.png') {
    if (Has '@2x|scale=2|@1x') { P '导出倍率已声明' } else { F '导出缺倍率' '标 @1x 或 @2x，两端一致（R28）' }
    if (Has '\.jpe?g') { F '使用 JPEG 导出' '统一 PNG 无损' } else { P '导出格式 PNG' }
} else { F '缺导出图清单' '列 <PAGE-ID>__<区块>__<状态>__<断点>__<scale>.png' }
if (Has '1440|1920|375|768') { P '断点已声明' } else { F '缺断点' '至少覆盖 1440' }
if (Has 'token|Variable|CSS|--color|--space') { P 'token 映射表存在' } else { F '缺 token 映射表' 'Figma 与前端变量同名同值（UT-01）' }

if (Has '0\.10%|0\.1%|像素差异|ΔE|deltaE') {
    P '视觉阈值已写'
    if ((Has '0\.10%|0\.1%') -and (Has '1px|偏移') -and (Has 'ΔE|deltaE|2\.0')) { P '阈值三项齐（像素/偏移/色差）' } else { W '阈值项不全，逐项核 R28 十项' }
} else { F '缺视觉阈值' '报告写 10 项阈值实测值' }
if (Has '遮罩|mask|动态区') {
    if (Has '20%|面积|比例') { P '遮罩面积已声明' } else { W '遮罩未写面积比例（>20% 只能 PARTIAL）' }
} else { F '缺动态区遮罩清单' '逐行写 PAGE-ID / 区域 / 原因 / 遮罩形状（UT-06）' }

$dim = ([regex]::Matches($Text, '(?m)^\|.*(PASS|FAIL|UNSTABLE|未执行)')).Count
if ($dim -ge 10) { P "验收维度矩阵: $dim 行判定" } else { W "维度判定仅 $dim 行（每 PAGE-ID 需 >=10 项）" }
if (Has 'UI_TEST_PASS|UI_TEST_FAIL|UI_TEST_PARTIAL|BLOCKED_NO_BASELINE|UNSTABLE|VISUAL_REGRESSION|DOM_TOKEN_CHECK|MANUAL_WALKTHROUGH') { P '结论/模式在封闭枚举内' }
else { F '缺结论或模式' '写模式三选一 + 结论五值之一' }
if (Has 'BLOCKED_NO_BASELINE') { W '基线缺失模式：禁判 PASS，只列人工走查' }

if (Has '4\.5:1|aria|键盘|对比度') { P '可访问性项存在' } else { F '缺可访问性判定' 'a11y 七项逐项达标（UT-10）' }
if (Has 'Chrome|Edge|Firefox|Safari') { P '跨浏览器矩阵存在' } else { F '缺跨浏览器矩阵' '声明支持范围（UT-11）' }

if (Has 'figd_|X-Figma-Token|Bearer [A-Za-z0-9]|password=|BEGIN PRIVATE KEY') { F '疑似凭据落文件' '令牌只写变量名，立即轮换（IRON-25）' } else { P '凭据零命中' }
if (Has '以现状为基线|先让它过|以后再补基线') { F '基线漂移措辞' '禁以现状为新基线；须设计变更单（UT-02）' } else { P '无基线漂移措辞' }
if (Has '变更单|change[- ]?request') { P '设计变更单已登记' } else { W '未登记变更单（无变更可写 NONE）' }
if (Has 'mermaid|flowchart|\+---\+|-->') { P '含逻辑图' } else { F '缺逻辑图' '报告必含 Mermaid/ASCII 图（IRON-22）' }
if (Has '此处省略|其余类似|待补充|TODO:') { F '存在占位符' '逐条写全' } else { P '无占位符' }

Say ('-' * 66)
Say "通过 $script:Pass | 失败 $script:Fail | 警告 $script:Warn"
if ($script:Fail -eq 0) { Say 'UI_BASELINE_PASS'; exit 0 }
Say 'UI_BASELINE_FAIL'
exit 1
