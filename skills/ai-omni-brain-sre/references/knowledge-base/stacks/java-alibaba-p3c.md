# Java 技术栈规范 — 阿里巴巴嵩山版手册

## 来源与版本（精确锚定）
- **权威仓库**：`github.com/alibaba/p3c`（Alibaba Java Coding Guidelines，Apache-2.0）。
- **手册版本**：《Java开发手册（嵩山版）》，仓库根目录 PDF。嵩山版是 2022 年发布的版本，为当前整合基准版本。
- **配套工具**：`p3c-pmd`（PMD 规则集）、`idea-plugin` / `eclipse-plugin`（IDE 实时检测，实现手册 53 条规则）。
- **筛选原则**：整合手册中可机械校验、与本体系量化红线不冲突的条目；命名/常量/集合/并发/异常/SQL 全量保留；与主规约冲突处以主规约 K 系列为准并在文末消解。

## 一、命名规约（强制）
- 类名 UpperCamelCase，例外 DO/BO/DTO/VO/AO/PO/UID（如 `UserDO`、`HtmlDTO`）。
- 方法名、参数名、成员变量、局部变量 lowerCamelCase。
- 常量全大写 + 下划线分隔，语义完整（`MAX_STOCK_COUNT`，禁 `MAX_COUNT`）。
- 抽象类 `Abstract`/`Base` 开头，异常类 `Exception` 结尾，测试类以被测类名 + `Test` 结尾。
- 数组用 `int[] array` 类型紧挨写法，禁 `String args[]`。
- POJO 布尔变量不加 `is` 前缀（避免框架序列化错误）。
- 包名全小写，点分隔符间仅一个自然语义英语单词。

## 二、常量与魔法值
- 禁止魔法值直接出现在代码；字面量收敛为常量或枚举。
- 长整型 `Long` 初始化用大写 `L`，禁小写 `l` 与数字混淆。

## 三、代码结构（融合主规约定量红线）
- 单函数有效代码行 ≤ 50；条件/循环嵌套 ≤ 3 层，超限用卫语句提前返回。
- DTO / VO / Entity 严格物理隔离，禁止混用或继承。
- 集合返回值禁为 `null`，返回空集合（`Collections.emptyList()`）。
- 严禁 for 循环内查库 / 调 RPC（N+1）。

## 四、集合处理（嵩山版）
- 判空统一用 `isEmpty()`，禁 `size() == 0`。
- `Map` 遍历用 `entrySet()`，禁 `keySet()` 后再 get（性能）。
- 泛型通配符 `<T extends A>` / `<T super A>` 按 PECS 原则使用。
- 集合转数组用 `toArray(new String[0])`，禁 `toArray()` 无参。

## 五、并发处理（嵩山版）
- 线程资源必须通过线程池提供，禁止显式 `new Thread`。
- 线程池禁 `Executors` 创建（OOM 风险），用 `ThreadPoolExecutor` 明确构造。
-  SimpleDateFormat 非线程安全，用 ThreadLocal 或 DateTimeFormatter。
- 高并发下锁粒度最小化，避免锁竞争。

## 六、异常与日志
- 异常禁止吞掉后不处理；捕获必须做有意义处理或重新抛出。
- 日志用占位符 `{}`，禁字符串拼接；生产环境禁 `System.out`。
- 错误码分层，业务异常与系统异常区分。

## 七、注释规约（纯文本 + 零 HTML，融合 IRON-3）
- 公共类与方法用纯文本 Javadoc：业务职责描述 + `@param` + `@return` + `@throws`。
- **绝对禁止** `<p>` `</p>` `<ul>` `<li>` `<br>` `<code>` 等 HTML 标签。
- 禁止解释字面动作的废话注释（如 `// 获取用户ID`）。

## 八、SQL 规约（融合 IRON-6）
- 禁 `SELECT *`，显式列字段。
- 索引最左前缀原则，禁索引列用函数或隐式转换。
- 分页查询 count 与 limit 配套，深分页用游标。

## 九、冲突消解
本文件（阿里嵩山版）与主规约 `knowledge-convergence.md` 铁律冲突时：铁律 > 本文件手册条目。例中主规约要求"函数 ≤ 50 行"严于手册默认，以 50 行为准。

## 十、查询触发
Java 编码 / CR 时必查本文件全文；命名、集合、并发、异常、SQL、注释有疑问以此为准。提交前建议跑 `p3c-pmd` 扫描。


## 铁律（零容忍，违反即熔断）
- 注释禁 HTML 标签与废话注释（IRON-3）；公共类/方法必写纯文本 Javadoc（IRON-12）。
- 禁 `SELECT *`、禁索引列用函数（IRON-6）；集合返回禁 null（IRON-4）；禁循环内查库（N+1）。
- 严禁 AI 自由发挥框架用法、依赖版本、字段命名，一切以契约与嵩山版手册为准（IRON-11）。
- 违反后果：CR 直接打回，判 `[文件:行号->违规项]`。

## 规则（必须逐条达标）
- 命名、常量、集合、并发、异常、日志、SQL 严格遵循嵩山版手册（详见上文各节）。
- 单函数 ≤ 50 行、嵌套 ≤ 3、无魔法值、DTO/VO/Entity 隔离（R1）。
- 公共 API 注释含业务职责 + @param + @return + @throws（R2）。
- 引用总纲：IRON-3/4/6/11/12、R1/R2。
