# Python 技术栈规范 — google/styleguide

## 来源与筛选说明
- **来源**：`google/styleguide`（Python 章节，含 PEP8 兼容的 Google Python 风格）。
- **筛选原则**：整合命名、类型注解、异常、可变默认参数等可机械校验条目；格式细节交由 Black / Ruff 工具，本文件只保留强制语义约束。

## 一、命名
- 模块/包/函数/变量 `lower_with_under`，类 `CapWords`，常量 `CAPS_WITH_UNDER`。
- 私有成员单下划线 `_internal`，避免双下划线名称改写除非必要。
- 命名语义清晰，禁单字母变量（循环索引 i/j 除外）。

## 二、类型注解
- 公共函数必须有参数与返回值类型注解。
- 用 `typing` 泛型（`List[str]`、`Optional[int]`），Python 3.9+ 可用内建泛型。
- 注解应准确，禁 `Any` 逃逸类型检查。

## 三、异常
- 显式抛出与捕获，禁裸 `except:` 吞掉全部错误（至少 `except Exception` 并记录）。
- 异常信息清晰，包含上下文。
- 用 `with` 管理资源，确保释放。

## 四、可变默认参数（强制）
- 禁止可变对象作默认参数（`def f(x=[])`）。
- 默认参数用 `None`，函数内部初始化（`if x is None: x = []`）。

## 五、代码结构（融合主规约）
- 单函数 ≤ 50 行，嵌套 ≤ 3 层，卫语句提前返回。
- 字面量收敛为常量，禁魔法值。
- 集合返回值禁为 `None` 表空，返回空容器（`[]`、`{}`）。
- 禁循环内查库 / 调 RPC（N+1）。

## 六、注释（详见 IRON-3）
- 公共模块/类/函数用文档字符串（docstring），纯文本说明职责、参数、返回、异常。
- 绝对禁 HTML 标签，禁字面动作废话注释。

## 七、铁律
- 禁止可变默认参数、裸 except、集合返回 None 表空、Any 逃逸、跳过 lint。
- 提交前跑 `ruff` / `mypy` / `pytest`，冲突解决按 `common/git-workflow.md`。

## 八、查询触发
Python 编码 / CR 时必查本文件全文，涉及类型、异常、默认参数以本文件为准。


## 规则（必须逐条达标）
- 命名：模块/函数 snake_case，类 PascalCase，常量 UPPER_SNAKE。
- 公共模块/类/函数写类型注解与纯文本 docstring（Google 风格，禁 HTML）。
- 异常显式抛出并给上下文，禁裸 except；禁可变默认参数（[] / {}）。
- 单函数 ≤ 50 行、嵌套 ≤ 3、无魔法值、禁 N+1（R1、IRON-4）。
- 引用总纲：IRON-3/4/11/12、R1/R2。
