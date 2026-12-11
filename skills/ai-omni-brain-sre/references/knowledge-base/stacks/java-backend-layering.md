# Java 后台分层与 DTO/枚举/逻辑删除

## 来源与适用
阿里嵩山版 + Spring Boot/MyBatis-Plus 国内主流实践 + OWASP。适用于 Java 后台与业务中台编码层。与 `java-alibaba-p3c.md` 并存：该片管命名/集合/并发/日志，本片管分层、数据边界、状态表达，冲突以本片为准。

## 铁律（零容忍，违反即熔断）
- **Entity 禁止出持久层**：不得作为 Controller 入参或返回值，不得直接序列化。出层即违规。
- **禁止魔法值**：状态、类型、标志、错误码、业务阈值一律用枚举或常量，禁 int/String 字面量散落。
- **禁止硬编码**：地址、账号、密钥、金额上限、分页上限、开关一律外置到配置或枚举，禁写死在代码。
- **禁止物理删除**：业务数据只做逻辑删除；物理删除仅限归档任务且需审计。
- **禁止 Controller 写业务**：Controller 只做协议转换、校验、组装，禁事务、禁查库、禁业务分支。
- 违反后果：CR 直接打回，判 `[文件:行号->违规项]`。

## 规则（必须逐条达标）
- 分层依赖单向：Controller → Service → Manager → Repository，禁止反向与跨层跳调。
- 每个对外接口对应一组 DTO：入 `ReqDTO`、出 `RespDTO`、查 `QueryDTO`。
- 枚举在数据库存编码值，Java 用枚举，前端字典由枚举生成，三处编码必须一致。
- 校验一律注解式（JSR-303），禁 Controller 内手写 if 判空。
- 事务只加在 Service 的写方法上，只包数据库操作。

## 一、五层职责边界

| 层 | 只做的事 | 禁止的事 |
| :--- | :--- | :--- |
| Controller | 接参、`@Validated`、调 Service、组装 `RespDTO` | 查库、开事务、写业务分支、拼 SQL |
| Service | 业务编排、事务边界、调 Manager/Repository | 拼 HTTP 响应、拿 `HttpServletRequest` |
| Manager | 通用能力（缓存、外部调用、跨域复用） | 承载单业务专属逻辑 |
| Repository/Mapper | 数据访问、单表 CRUD、条件构造 | 业务判断、跨表复杂编排 |
| Converter | Entity 与 DTO 互转、枚举与编码互转 | 查库、调远程 |

包结构：`controller / service（含 impl）/ manager / mapper / entity / dto（req、resp、query）/ converter / enums / config / common`。

## 二、DTO 五件套与数据边界
- `XxxReqDTO`：写接口入参，含 JSR-303 注解；`id` 在此承载，绝不出现在路径。
- `XxxQueryDTO`：查询入参，继承 `PageQuery`（页码/页长/排序）。
- `XxxRespDTO`：对外返回，只放该接口需要的字段，禁整表字段平铺。
- `XxxDTO`：跨层传递的内部结构（Service 之间），可不对外。
- `Entity`：与表一一对应，只在 Mapper 与 Converter 之间流动。

字段不同名用 `@JsonProperty` 显式声明，禁靠全局命名策略猜测。敏感字段（手机号、证件号）在 `RespDTO` 里就应是脱敏后的值，脱敏在 Converter 或序列化器完成，不在前端做。

## 三、枚举：状态与类型唯一表达
```java
public enum OrderStatus implements IEnum<Integer> {
    INIT(0, "待支付"), PAID(1, "已支付"), CLOSED(9, "已关闭");
    private final int code; private final String label;
}
```
- 数据库列存 `code`，`@EnumValue` 标注映射字段；查询条件用枚举，禁写 `status = 1`。
- 枚举必须自带 `label`，前端字典、导出文案、日志可读性共用同一来源。
- 新增状态只改枚举与字典，禁止在业务里加 `if (status == 3)`。
- 状态流转集中在枚举或状态机内（允许的 from→to 集合），禁散落判断。
- 错误码枚举见 `api-contract-http.md`；布尔开关用 `enabled/disabled` 枚举而非 `0/1` 散值。

## 四、逻辑删除（含唯一索引陷阱）
- 统一字段：`deleted`（0/1）+ `deleted_at` + `deleted_by`。
- MyBatis-Plus 用 `@TableLogic` 全局配置，查询自动追加 `deleted = 0`，禁手写过滤条件。
- **唯一索引必须带删除位**：`UNIQUE(user_no, deleted)` 会因多条 `deleted=1` 冲突；正确做法是 `deleted` 存删除时间戳（0 表示未删）或改用 `deleted_flag` 参与联合唯一，另加独立唯一约束表。
- 恢复接口显式写 `deleted = 0` 并校验唯一键占用；恢复与新建共用同一唯一性校验。
- 关联表先删子后删父，禁留孤儿数据。
- 物理删除仅归档任务执行，必须记录数量、范围、执行人，可回滚。

## 五、参数校验与异常
- DTO 上用 `@NotNull/@NotBlank/@Size/@Pattern/@Min/@Max`，分组校验区分新增与修改。
- 业务规则校验放 Service，抛携带 `ErrorCode` 的异常，由全局处理器转换。
- 禁吞异常（catch 后仅返回「系统错误」）；要么处理，要么包装上抛。
- 空集合返回 `Collections.emptyList()`，禁返回 `null`。

## 六、事务与并发
- `@Transactional(rollbackFor = Exception.class)` 只加在 Service 写方法；同类自调用失效，需拆类。
- 事务内禁远程调用、发消息；改用提交后事件。
- 更新用乐观锁 `version`；库存扣减用条件更新（`where stock >= n`），禁先查后改。

## 七、性能红线
- 禁循环内查库（N+1）：批量用 `IN` 查询后内存拼装，或一次联表。
- 列表禁返大字段（TEXT/BLOB），需要时走详情接口。
- 分页有上限，深分页用游标。
- 缓存读写走 Manager，键名见 `db-mysql-redis.md`。

## 八、时间、金额与类型
- 时间用 `LocalDateTime`，DB 存 UTC 或统一东八区并写明；禁 `Date` 与字符串混用。
- 金额用 `BigDecimal`，禁 `double`；比较用 `compareTo`。
- 布尔字段不加 `is` 前缀；枚举在 JSON 中同时给 `code` 与 `label`。

## 九、提交前自检
1. 无 Entity 出现在 Controller 签名与返回值。
2. 无字面量状态、类型、阈值；全部枚举或常量。
3. 无物理删除业务调用。
4. Controller 内无查库、无事务、无循环业务。
5. 唯一索引与逻辑删除字段相容，已用手工 SQL 验证重复插入与恢复。
6. 校验注解齐全，无手写判空。
