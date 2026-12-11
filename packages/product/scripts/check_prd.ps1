# ============================================================================
# 产品套件 PRD 校验器（PowerShell 5.1+ 零依赖版，与 check_prd.sh 逐分支等价）
#
# 用法：powershell -NoProfile -ExecutionPolicy Bypass -File check_prd.ps1 <PRD.md>
# 退出码：0 = PRD_PASS；1 = 存在 FAIL；2 = 参数/文件错误
# ============================================================================
param(
    [Parameter(Position = 0)][string]$Path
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

if ([string]::IsNullOrWhiteSpace($Path)) {
    Say '[ERROR] 用法: check_prd.ps1 <PRD.md 路径>'
    exit 2
}
if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    Say "[ERROR] 文件不存在: $Path"
    exit 2
}

$Text = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $Path).Path, [System.Text.Encoding]::UTF8)
$script:Pass = 0
$script:Fail = 0
$script:Warn = 0

function P([string]$m) { $script:Pass++; Say "[PASS] $m" }
function F([string]$m, [string]$fix) { $script:Fail++; Say "[FAIL] $m"; Say "[FIX]  $fix" }
function W([string]$m) { $script:Warn++; Say "[WARN] $m" }
function Has([string]$re) { return [regex]::IsMatch($Text, $re, [System.Text.RegularExpressions.RegexOptions]::Multiline) }
function Cnt([string]$re) { return ([regex]::Matches($Text, $re, [System.Text.RegularExpressions.RegexOptions]::Multiline)).Count }

Say "PRD 校验: $Path"
Say ('-' * 66)

# 1 占位符
if (Has '此处省略|其余类似|待补充|TODO:|FIXME') {
    F '存在占位符' '删除省略式写法，逐条写全；禁「其余类似」「待补充」'
} else { P '无占位符' }

# 2 九节结构
function Sec([string]$re, [string]$desc) {
    if (Has $re) { P "结构: $desc" } else { F "缺结构: $desc" "补「$desc」一节，见 references/prd-spec.md" }
}
Sec '^#+[ \t]*.*(目标|范围)' '目标与范围'
Sec '^#+[ \t]*(二|2)?[ \t]*.*(角色|用户画像|persona|Persona)' '角色'
Sec '(需求条目|需求列表|用户故事)' '需求条目'
Sec '(状态机|跃迁表|状态迁移)' '状态机跃迁表'
Sec '(异常边界|边界场景|异常场景)' '五类异常边界'
Sec '(验收标准|AC-|Acceptance)' '验收标准'
Sec '(非功能|性能要求|NFR)' '非功能约束'
Sec '(页面任务|页面清单|PAGE-)' '页面任务清单'

# 3 跃迁表五列
$colOk = $true
foreach ($c in @('源状态', '触发事件', '守卫条件', '目标状态', '动作')) {
    if (-not (Has ([regex]::Escape($c)))) {
        $colOk = $false
        F "跃迁表缺列: $c" "补「$c」列；守卫条件须可判定（禁「条件满足」）"
    }
}
if ($colOk) { P '跃迁表五列齐全' }

# 4 五类异常边界
function Bnd([string]$re, [string]$desc) {
    if (Has $re) { P "边界: $desc" } else { F "缺边界: $desc" '补「触发 / 预期 / 可观测」三行，见 prd-spec.md 第三节' }
}
Bnd '并发' '并发重复'
Bnd '超时|断网' '超时断网'
Bnd '空数据|空态|无数据' '空数据'
Bnd '越权|未授权|无权限' '越权'
Bnd '状态回退|回退|反向流转' '状态回退'

# 5 AC 数量
$acN = Cnt 'AC-[0-9]{2}'
if ($acN -ge 3) { P "验收标准编号: $acN 条 AC" }
else { F "验收标准不足（AC=$acN，需 >=3）" '每条验收标准写 AC-01、AC-02…，无编号视为无效需求（PM-05）' }

# 6 P0 数量
$p0N = ([regex]::Matches($Text, '\|[ \t]*P0[ \t]*\|')).Count
if ($p0N -le 5) { P "P0 条数: $p0N（<=5）" }
else { F "P0 超限: $p0N 条（<=5）" '先砍范围或合并同页功能，禁全部标 P0（PM-06）' }

# 7 out-of-scope
if (Has 'out-of-scope|范围外|不做什么|Out of Scope') { P '范围外声明存在' }
else { F '缺范围外声明' '补「本期不做」至少 1 条具体功能（PM-02）' }

# 8 页面任务
$pgN = Cnt 'PAGE-[0-9]{2}'
if ($pgN -ge 1) { P "页面任务: $pgN 个 PAGE-ID" }
else { F '缺 PAGE-ID 页面任务清单' '每个业务动作映射唯一 PAGE-ID（PM-08 / IRON-32）' }

# 9 状态机图
if (Has 'stateDiagram') { P '状态机图: Mermaid stateDiagram' }
elseif (Has '-->|──>|\+---\+') { P '状态机图: ASCII' }
else { F '缺状态机图' '补 stateDiagram-v2，状态名与跃迁表逐字一致（IRON-22）' }

# 10 禁实现细节
if (Has 'CREATE TABLE|ALTER TABLE|@RestController|@Service|@Entity|public class|SELECT \*|npm install|pip install') {
    F '出现实现细节' '删建表/类名/注解/接口签名/依赖安装命令；PRD 只写业务（PM-07）'
} else { P '无实现细节' }

# 11 AC 行禁用词
$subj = 0
foreach ($line in ($Text -split "`n")) {
    if ($line -match 'AC-[0-9]{2}' -and $line -match '尽快|尽量|友好|美观|合理|稳定|流畅|好用') { $subj++ }
}
if ($subj -eq 0) { P 'AC 无主观词' }
else { F "AC 含主观词 $subj 处" '改为阈值/集合/状态/文件式断言（PM-05 与 acceptance-ac.md 第三节）' }

# 12 版本
if (Has 'v[0-9]+\.[0-9]+|版本') { P '版本号存在' } else { W '未发现版本号（建议 v1.0）' }

Say ('-' * 66)
Say "通过 $script:Pass | 失败 $script:Fail | 警告 $script:Warn"
if ($script:Fail -eq 0) {
    Say 'PRD_PASS'
    exit 0
}
Say 'PRD_FAIL'
exit 1
