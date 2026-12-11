# ============================================================================
# 测试包 QA_REPORT 校验器（PowerShell 5.1+，与 check_qa_report.sh 等价）
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File check_qa_report.ps1 <QA_REPORT.md>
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
if ([string]::IsNullOrWhiteSpace($Path)) { Say '[ERROR] 用法: check_qa_report.ps1 <QA_REPORT.md>'; exit 2 }
if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { Say "[ERROR] 文件不存在: $Path"; exit 2 }

$Text = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $Path).Path, $Utf8NoBom)
$script:Pass = 0; $script:Fail = 0; $script:Warn = 0
function P([string]$m) { $script:Pass++; Say "[PASS] $m" }
function F([string]$m, [string]$fix) { $script:Fail++; Say "[FAIL] $m"; Say "[FIX]  $fix" }
function W([string]$m) { $script:Warn++; Say "[WARN] $m" }
function Has([string]$re) { return [regex]::IsMatch($Text, $re, [System.Text.RegularExpressions.RegexOptions]::Multiline) }
function Cnt([string]$re) { return ([regex]::Matches($Text, $re)).Count }

Say "QA_REPORT 校验: $Path"
Say ('-' * 66)

function Sec([string]$re, [string]$desc) {
    if (Has $re) { P "结构: $desc" } else { F "缺节: $desc" "补「$desc」一节（QA_REPORT 七节）" }
}
Sec '用例矩阵' '一、用例矩阵'
Sec '覆盖率|覆盖统计' '二、覆盖率统计'
Sec '边界|回归验证' '三、边界用例与回归'
Sec '四态|UI 状态' '四、UI 四态证据'
Sec '技术栈|规范与注释|注释核查' '五、规范与注释核查'
Sec '缺陷清单|误报' '六、缺陷清单与误报'
Sec '放行结论|结论' '七、放行结论'

if (Has '覆盖率:[ \t]*100%') { P '覆盖率: 100%' } else { F '缺 覆盖率: 100%' '五维分子/分母写全后显式写 覆盖率: 100%（QA-02）' }
if (Has '[0-9]+[ \t]*/[ \t]*[0-9]+') { P '覆盖率分子/分母可核' } else { F '缺分子/分母' '每维写 n/N' }
foreach ($d in @('需求', '接口', '状态迁移', '边界', '四态')) {
    if (Has ([regex]::Escape($d))) { P "五维: $d" } else { F "缺五维: $d" '五维覆盖表须含该维度' }
}
$map = Cnt 'AC-[0-9]{2}.*TC-|TC-.*AC-[0-9]{2}'
if ($map -ge 3) { P "AC->TC 映射: $map 行" } else { F "AC->TC 映射不足（$map 行，需 >=3）" '附 AC-xx -> TC-xx 映射表' }

# 需求→用例→结果追踪（QA-14~QA-18）
if ((Has 'PRD|ARCH_CONTRACT|UI_SPEC') -and (Has '跃迁表|状态机')) { P '输入契约四项齐' }
else { F '缺输入契约' '列出 PRD.md 的 AC-NN、状态机跃迁表、ARCH_CONTRACT.md 接口清单、UI_SPEC.md 四态文案' }
$stats = 0
foreach ($s in @('AC 总数','关联用例','孤儿 AC','孤儿 TC','已执行','未执行')) { if (Has ([regex]::Escape($s))) { $stats++ } }
if ($stats -eq 6) { P '六统计数字齐全' } else { F "六统计数字仅 $stats/6" '六统计数字须与 TRACE.md 逐项相等（QA-15）' }
if ((Has '孤儿 AC[ \t]*0') -and (Has '孤儿 TC[ \t]*0')) { P '无孤儿 AC/TC' }
else { F '存在孤儿 AC 或 TC' '孤儿必须为 0，补用例或补需求出处后再出报告（QA-15）' }

$col = 0
foreach ($c in @('用例 ID', '维度', '前置条件', '操作步骤', '预期结果', '实际结果', '判定')) {
    if (Has ([regex]::Escape($c))) { $col++ }
}
if ($col -eq 7) { P 'R10 七列齐全' } else { F "R10 仅 $col/7 列" '补齐七列，判定只允许 PASS/FAIL/UNSTABLE/未执行' }

if (Has '判定') {
    if (Has '基本正常|差不多|大概通过|疑似') { F '出现模糊判定词' '判定列只用四值（QA-03）' } else { P '判定值规范' }
} else { F '缺判定列' '补 R10 判定列' }

if (Has 'CODE_DEFECT|SPEC_DEFECT|TEST_DEFECT|ENV_DEFECT') {
    $types = 0
    foreach ($t in @('CODE_DEFECT', 'SPEC_DEFECT', 'TEST_DEFECT', 'ENV_DEFECT')) { if (Has $t) { $types++ } }
    P "缺陷已分类（$types/4 类出现）"
    if (Has '复跑|复现次数|RUN-2') { P '二次复跑证据字段存在' } else { F '缺陷缺二次复跑证据' '每条 CODE_DEFECT 附 2 次独立复跑（QA-07）' }
    if (Has 'UNSTABLE') { if (Has '波动源|定位') { P 'UNSTABLE 已定位' } else { W 'UNSTABLE 未写波动源' } }
} else { P '无缺陷（或缺陷区为空）' }

if (Has 'SPEC_DEFECT|争议|裁决') {
    if (Has 'REFEREE|Notify:[ \t]*pm,arch,dev') { P '裁决与 Notify 存在' } else { F '冲突缺裁决证据' '落 REFEREE.md 五节并写 Notify（QA-08）' }
} else { P '无冲突裁决触发' }

if (Has 'mermaid|stateDiagram|flowchart|\+---\+|-->') { P '含逻辑图' } else { F '缺逻辑图' '报告必含图且与正文一致（IRON-22）' }
if (Has 'DONE|QA_REJECTED') { P '放行/打回结论存在' } else { F '缺放行结论' '结论写 DONE 或 QA_REJECTED（QA-05）' }
if (Has '此处省略|其余类似|待补充|TODO:') { F '存在占位符' '逐条写全' } else { P '无占位符' }

Say ('-' * 66)
Say "通过 $script:Pass | 失败 $script:Fail | 警告 $script:Warn"
if ($script:Fail -eq 0) { Say 'QA_PASS'; exit 0 }
Say 'QA_FAIL'
exit 1
