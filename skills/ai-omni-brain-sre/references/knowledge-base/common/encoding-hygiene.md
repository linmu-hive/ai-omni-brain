# 编码卫生与零乱码（IRON-30 / IRON-31）

> 本片回答：为什么会出现乱码、怎么从机制上杜绝、写完怎么全量验证。适用于所有文本产物（md/sh/ps1/json/代码）。

## 一、七类成因（按真实发生频率排序）

| # | 成因 | 表现 | 触发动作 |
| :--- | :--- | :--- | :--- |
| 1 | **字节截断** | 整行变成不相关汉字（"阴循探捕"），或行尾出现 `?`／空框 | `cut -c1-200`、`substr($0,1,N)`、按 byte 切片后再 decode、日志按 200 字节截断 |
| 2 | **写入侧自动换行** | 原本纯 LF 的文件被整份改成 CRLF，`git diff` 整个文件变红 | Python `open(p,'w')`（Windows 默认 `newline=None` 会把 `\n` 写成 `\r\n`）、Node `writeFileSync` 未指定编码、编辑器保存策略 |
| 3 | 编码错配 | 全文或局部变成 `锟斤拷`／`????`／`Ã¤Â¸Â­` | 用 GBK/936 读 UTF-8 文件；Windows 终端 `chcp 936` 输出 UTF-8 |
| 4 | BOM 误判 | 首行多出 `<BOM>`，或 PowerShell 报「缺少终止符」 | UTF-8 BOM 该有（`.ps1` 在 PowerShell 5.1）却有／该无却有 |
| 5 | 换行混用 | Markdown 表格断裂、`sh` 报 `$'\r': command not found`、混合文件局部行为怪 | 编辑器 CRLF 与 LF 混排、跨平台复制粘贴 |
| 6 | 截断写入 | 文件末尾半个字符，`iconv` 在最后一字节报错 | 进程被 kill、磁盘满、并发写同一文件 |
| 7 | 归一化差异 | 中文文件名或 `é` 在 macOS 与 Linux 不匹配 | NFC／NFD 混用（中文一般不受影响，含注音与韩文时需注意） |

**第 1 类是本体系真实踩过的坑**：用 `cut -c` 按字节切开中文，UTF-8 解码器在截断点丢失同步，把后续字节当作续字节吞掉，于是**截断点之后的整行都映射成错误汉字**——看起来像"文件坏了"，实际文件完好，是**读的方式错了**。更麻烦的是：一旦输出流里出现非法字节，不少终端/UI 会**整段回退**到 GBK 或 latin-1 解码，于是连截断点之前的内容也一起变乱。

**第 2 类同样真实踩过**：用 Python 改完两个 md 文件后，整份文件从 LF 变成 CRLF，被新增的 `B9-ENCODING` 判定直接抓出。凡脚本写文件，必须显式关闭换行翻译。

## 二、读写五原则

1. **写**：一律 UTF-8 **无 BOM**，换行 **LF**，文件末尾**必须有换行**。唯一例外：`.ps1` 必须带 UTF-8 BOM（PowerShell 5.1 无 BOM 会把中文当 ANSI 解析而语法失败）；`.ps1` 的换行 LF 或 CRLF 均可，但同一文件内不得混用。
2. **读**：**先 decode 再截断**，永不先截断再 decode。禁用 `cut -c` 处理含中文的行；用 `awk '{print substr($0,1,N)}'`（locale 感知）、Python 字符串切片或整行输出。
3. **传**：管道与命令行参数保持 UTF-8 环境（`LANG=*.UTF-8`）；PowerShell 写文件显式 `-Encoding utf8`；Node 用 `fs.writeFile(p, s, 'utf8')`。
4. **存**：文件名用 UTF-8；禁在文件名放会触发 shell 展开的字符；同一仓库内换行风格必须单一。
5. **验**：写入后立即做**往返校验**（见第三节），不通过即视为未完成（对应 IRON-10「无物理证据禁判 PASS」）。

## 三、可执行验证（写完就跑）

```bash
# 1 非法 UTF-8（无输出即通过）
iconv -f UTF-8 -t UTF-8 "$F" >/dev/null

# 2 替换字符与 NUL（无输出即通过）
LC_ALL=C grep -n $'\xef\xbf\xbd' "$F"; LC_ALL=C grep -n $'\x00' "$F"

# 3 换行：md/sh 应为 0 个 CR
LC_ALL=C grep -c $'\r' "$F"

# 4 末尾换行（应输出 1）
tail -c 1 "$F" | od -An -c | grep -c '\\n'

# 5 表格列数（同一表内应恒定）
awk -F'|' '/^\|/{print NF-1}' "$F" | sort -u | wc -l
```

判定口径：1/2/5 应无异常，3 应为 `0`，4 应为 `1`。任一不符即 FAIL，禁止"先提交后修"。

## 四、边界与例外

- **`.ps1` 的 BOM 是必须项**，不是"可选优化"；去掉 BOM 会让中文 Windows 上的脚本直接解析失败（本体系曾因此修复过一次）。
- **中文注释与全角标点**本身不产生乱码；产生乱码的永远是**编码层**，不要用"改成英文"来掩盖问题。
- **JSON** 禁注释、禁尾逗号；非 ASCII 可保留原字符，不必转 `\uXXXX`，但必须 UTF-8 无 BOM（带 BOM 的 JSON 多数解析器直接报错）。
- **日志截断**：需要在日志里截断长文本时，按**字符**截断并显式标注 `…(truncated N chars)`，禁止裸字节截断。
- **终端显示**：看到乱码先判"文件坏"还是"显示坏"——`Read`/`cat` 整行看一次即可区分；文件坏则 `iconv` 报错，显示坏则 `iconv` 通过。

## 五、跨系统与输出层（IRON-31，文件合法不等于显示合法）

文件层全绿，仍可能在终端、管道、日志、重定向时乱码：输出层各自有默认编码且互不相同，任一处依赖默认就可能在别的机器上坏掉。

| 环境 | 默认行为 | 真实故障 |
| :--- | :--- | :--- |
| Windows 控制台（cmd/PowerShell 5.1） | 代码页 936（GBK） | UTF-8 中文显示为 `锟斤拷`／`????` |
| PowerShell 5.1 的 `>` 重定向 | **默认 UTF-16LE** | 生成的文件被 `grep` 当二进制 |
| PowerShell 5.1 `Out-File -Encoding utf8` | 写入 **BOM** | 下游当带 BOM 文本，JSON 解析失败 |
| PowerShell 7 | 默认 UTF-8 无 BOM | 同脚本在 5.1/7 结果不同 |
| Linux/macOS 且 `LANG=C` | 按 ASCII 处理 | 中文全部变 `?` |
| Git Bash（MSYS2） | 自身 UTF-8，但调 Windows 原生 exe 时按 ACP 转 | 一半正常一半乱码 |
| WSL 访问 `/mnt/c` | 走 Windows 侧编码 | 中文路径偶发失败 |
| 容器与 CI | `LANG` 常为 POSIX／runner 默认 | 本地正常、流水线乱码 |

### 输出层五条强制约定

1. **不假定终端编码**：任何脚本在开始时显式声明。`sh` 设 `LC_ALL=C.UTF-8`（不存在时退 `en_US.UTF-8`）；PowerShell 设 `[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)`；Python 设 `PYTHONIOENCODING=utf-8`；Node 用 `Buffer.from(s,'utf8')`。
2. **重定向必须显式编码**：PowerShell 5.1 禁裸 `>` 写文本；用 `[IO.File]::WriteAllText($p, $s, [Text.UTF8Encoding]::new($false))`（无 BOM）。`sh` 的 `>` 继承字节流，只要上游是 UTF-8 即安全。
3. **禁止二进制混流**：不得把图片、压缩包、UTF-16 输出混进同一 stdout。
4. **管道两端编码一致**：`sh` 管道传递字节，安全；跨进程调用（Git Bash→原生 exe、Python→PowerShell）必须显式转换，禁止默认继承。
5. **对外展示一律 UTF-8**：报告、日志、网页、CLI 输出统一 UTF-8，不随系统默认漂移；兼容老终端时显式转码而非改内容。

### 跨系统自检

```bash
# 确认 locale 与字节
locale | grep -i utf; printf '中文测试\n' | iconv -f UTF-8 -t UTF-8 >/dev/null && echo BYTES_OK
# PowerShell：确认输出编码为 UTF-8 且无 BOM
[Console]::OutputEncoding.WebName; [Text.UTF8Encoding]::new($false).GetPreamble().Length
```

判定：`locale` 含 `UTF-8`、`iconv` 通过、`GetPreamble().Length` 为 `0` 三者同时成立。

## 六、铁律与规则

- **铁律**：写入或修改任何文本文件后，必须通过第三节 1~5 项校验，且 `.ps1` 换行不得混用；未通过禁判完成、禁提交、禁同步到 SSOT。
- **输出层铁律（IRON-31）**：脚本与命令的输出编码必须显式声明，禁依赖系统默认；重定向写文本必须用无 BOM 的 UTF-8 写入；禁二进制混入文本流。跨平台交付时，五条约定逐条核对。
- **规则**：一次交付内全量扫描（不自查抽样）；md/sh 的 CR 计数必须为 0；`.ps1` 必须有 BOM 且 CR 与 LF 计数须同为 0 或相等（不得混用）；表格同表列数恒定；发现历史遗留混用须同批修复，禁留给下一轮。
- **引用角色**：全部写文件角色（pm/ui/arch/guard/recon/debug/qa/showcase/growth/lang-*/db/mw/ops）+ 00-tech-lead（CR 抽查）。
- **自动化**：校验器 `B9-ENCODING` 扫描全仓文本文件，非法 UTF-8、U+FFFD、NUL、md/sh 含 CR、`.ps1` 缺 BOM、`.ps1` 换行混用、末尾缺换行任一命中即 FAIL。
