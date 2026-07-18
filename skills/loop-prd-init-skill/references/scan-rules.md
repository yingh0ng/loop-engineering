# 场景二：源文件扫描规则

场景二的核心是"文件即规格"。这份文档定义扫描什么、怎么排优先级、如何把源文件
内容转成 Task。

## 1. 扫描清单（按优先级）

在目标目录及其**一层**子目录里找下面这些文件。用 Glob 批量匹配，不要一个个翻：

| 优先级 | Glob 模式 | 说明 |
|--------|-----------|------|
| P0 | `**/PRD.md` | 已有 PRD → 触发覆盖确认流程 |
| P1 | `**/plan*.md`、`**/PLAN*.md` | 计划文档，最高价值 |
| P1 | `**/design*.md`、`**/DESIGN*.md` | 设计文档 |
| P1 | `**/spec*.md`、`**/SPEC*.md`、`**/*.prd` | 规格说明 |
| P2 | `docs/plans/**`、`docs/design/**`、`docs/spec/**` | docs 子目录约定（见 CLAUDE.md） |
| P2 | `docs/discuss/**` | 讨论/评审稿，可能含决策 |
| P3 | `**/requirements*.md` | 需求文档 |
| P4 | `README.md` | 仅当 P1~P3 全空时作为兜底 |

> CLAUDE.md 全局约定：计划文档放 `docs/plans/`，设计文档放 `docs/design/`，
> 讨论文档放 `docs/discuss/`。优先尊重这套布局。

## 2. 扫描操作

```
# 用 Glob 一次性扫（伪代码，实际调工具）
glob("docs/plans/**/*.md", base=目标目录)
glob("docs/design/**/*.md", base=目标目录)
glob("**/{plan,PLAN,design,DESIGN,spec,SPEC,requirements}*.md", base=目标目录)
glob("**/*.prd", base=目标目录)
glob("README.md", base=目标目录)   # 仅兜底
```

不要扫 `node_modules/`、`target/`、`build/`、`.git/`、`dist/`。

## 3. 通读与提取

**先全部读完再动笔**。读源文件时找：

- **动词密集的句子**："实现 X"、"支持 Y"、"修复 Z" → Task 候选
- **列表 / 表格 / 编号项** → 通常一项一个 Task，或一个 Task 的子项
- **接口签名 / 数据结构** → 写进 Task 的子项
- **验收标准 / Definition of Done** → 转成子项或测试点
- **TODO / 待办 / 后续** 标记 → 可能就是 Task

## 4. 多文件冲突处理

源文件之间矛盾时（常见：plan 和 design 不一致）：

1. 在 PRD 顶部「参考源文件」段下面加一段 `> ⚠️ 注意：`
2. 引用两个文件的具体段落（带文件名 + 小标题）
3. 写明你采用哪一种、为什么
4. 让用户在下一轮纠正——不要自己拍板改业务语义

例：

```markdown
## 参考源文件
- `docs/plans/cache.md`
- `docs/design/session.md`

> ⚠️ 注意：`docs/plans/cache.md` §2 说用 Redis 存 session，
> `docs/design/session.md` §3 说用本地 Caffeine。本 PRD 按 plan 走 Redis，
> 若设计稿为准请在下一轮指出。
```

## 5. 源文件 → Task 的映射建议

| 源文件结构 | Task 映射 |
|------------|-----------|
| 一个 plan 文件分多章节 | 一章 = 一个 Task |
| 一个 design 文件描述一个模块 | 整个模块拆 2~4 个 Task |
| 多个 plan 文件 | 每个文件至少贡献一个 Task |
| 讨论稿（discuss） | 提取已达成共识的结论为 Task，未决项不写 |

## 6. 何时放弃场景二

满足以下任一条件，退回场景一或停下问用户：

- 扫到的文件全是模板/脚手架（如刚 `git init` 的空 README）
- 源文件内容与"要做什么"无关（如纯运维 runbook）
- 源文件加密 / 二进制 / 无法解析

不要硬凑。场景二的价值在于源文件真有内容。
