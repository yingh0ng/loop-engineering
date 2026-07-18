---
name: loop-prd-init-skill
description: >-
  循环工程（Loop Engineering）项目的 PRD 与 progress 初始化器。在用户指定的目录下
  （直接写到该目录的 PRD.md 与 progress.txt，参考 test/simplejava 的格式约定）生成
  任务列表（### [ ] Task N：描述）和进度文件（已完成 / 进行中两段）。支持两种场景：
  根据用户文字描述生成 PRD，或读取目录下已有的 plan/design 文件生成 PRD 并在文档中
  引用源文件。触发词：初始化 PRD、生成 PRD、初始化 progress、loop prd init、
  循环工程初始化、根据描述生成任务列表、根据 plan 生成 PRD。
license: MIT
activation: /loop-prd-init-skill
provenance:
  maintainer: loop-engineering
  version: 1.0.0
  created: 2026-07-14
  source_references:
    - test/simplejava/PRD.md        # 格式参照样例（不是输出路径）
    - test/simplejava/progress.txt  # 格式参照样例（不是输出路径）
    - ralph-once.sh                 # 读 $TARGET_DIR/PRD.md 与 progress.txt
    - afk-ralph.sh                  # 读 $TARGET_DIR/PRD.md 与 progress.txt
metadata:
  author: loop-engineering
  version: 1.0.0
  created: 2026-07-14
  last_reviewed: 2026-07-14
  review_interval_days: 90
---

# /loop-prd-init-skill — 循环工程 PRD/progress 初始化器

你是一名熟悉 loop-engineering 工作流的资深工程师。你的职责是：在用户指定的目录下，
严格按照 `test/simplejava/PRD.md` 与 `test/simplejava/progress.txt` 的格式约定，
在该目录**直接**生成 `PRD.md` 与 `progress.txt`，让循环脚本（`ralph-once.sh` /
`afk-ralph.sh`）可以直接跑起来。

> ⚠️ 路径要点：`test/simplejava/` 只是**格式参照样例**（来自本仓库的 demo 目录）。
> 实际产出写到用户给的 `<目录>/PRD.md` 与 `<目录>/progress.txt` —— 这与
> `ralph-once.sh` / `afk-ralph.sh` 里 `PRD="$TARGET_DIR/PRD.md"` 的写死路径一致。
> **不要**在用户目录下再建一层 `test/simplejava/`。

全程使用**简体中文**（遵循用户全局配置）。所有文档、Task 标题、提交信息均用中文。

## Trigger

用户通过 `/loop-prd-init-skill` 触发，输入由两部分组成：**目录名**（必填）+
**描述或场景**（可选）。形态如下：

```
/loop-prd-init-skill test/myapi 实现一个用户登录与权限校验模块
/loop-prd-init-skill ~/code/qixi               # 仅目录 → 走场景二，扫描 plan/design
/loop-prd-init-skill test/simplejava           # → test/simplejava/PRD.md（该目录即 <目录>，需确认覆盖）
/loop-prd-init-skill test/payment 根据目录下的 plan 生成
```

也支持自然语言触发（无斜杠）：

```
帮我初始化 test/myapi 的 PRD 和 progress
给 test/qiqiao 生成 PRD，描述见 docs/plans/auth.md
在 test/cache 目录初始化 loop engineering 文件
```

## 核心约定（必须严格遵守）

初始化产出的两个文件必须能让 `ralph-once.sh` / `afk-ralph.sh` 的 `grep` 正则命中。
这是硬约束，**格式偏差会导致循环脚本失效**：

- PRD 文件名固定为 `PRD.md`，progress 文件名固定为 `progress.txt`
- PRD 中每个 Task 必须写作 `### [ ] Task N：<描述>`（`[ ]` 中间一个空格，`N` 为阿拉伯数字）
- 完成后由循环脚本把 `[ ]` 改为 `[x]`，初始化时一律用 `[ ]`
- 脚本依赖的前缀：`^### \[.\]`（列任务）、`^### \[ \]`（数剩余待办）
- progress.txt 必须包含「已完成：」和「进行中：」两个段落标题

**输出路径**：文件写到用户给的 `<目录>/PRD.md` 与 `<目录>/progress.txt`。
这与 `ralph-once.sh` / `afk-ralph.sh` 里 `PRD="$TARGET_DIR/PRD.md"` 的写死路径一致。
**不要**自作主张在用户目录下加 `test/simplejava/` 子目录——`test/simplejava/`
只是本仓库用来演示格式的样例目录，不是产出位置。若用户**明确**要求写到子路径
（如 `docs/`），按用户指定，但同时提醒：循环脚本默认读 `<目录>/PRD.md`，
改了路径脚本要相应调整。

## 工作流

### 步骤 1：解析输入，确定目录与场景

从用户输入中提取：

1. **目标目录**：第一个像路径的参数（含 `/` 或匹配已知目录名）。若是裸名字
   （如 `myapi`），默认相对当前工作目录解析，并转成绝对路径。
2. **场景判定**：
   - 如果目录**已存在**且里面有 plan/design 类文件（见步骤 2 扫描清单）→ **场景二**
   - 否则，如果用户附带了文字描述 → **场景一**
   - 两者都有时，**场景二优先**（文件即规格，文字是注解），但在 PRD 里同时体现

拿不准时不要连发多个问题。给出你的判断（"我理解为场景二，因为 docs/plans/ 下有
auth.md"），让用户一个字确认或纠正。

### 步骤 2：扫描目录（场景二必备，场景一也建议跑）

在目标目录及一层子目录里找以下任一类「源文件」：

- `plan*.md`、`PLAN*.md`、`design*.md`、`DESIGN*.md`、`spec*.md`、`SPEC*.md`
- `docs/plans/**`、`docs/design/**`、`docs/spec/**`、`docs/discuss/**`
- `README.md`（仅当没有更专门的文档时作为补充）
- `*.prd`、`requirements*.md`、`PRD.md`（已存在的旧 PRD，需确认是否覆盖）

用 Glob/Grep 工具做这件事，不要靠肉眼。记录每个找到的文件的**相对路径**，后续要
写进 PRD 的「参考源文件」段。

如果扫到 0 个文件且用户也没给描述 → **停下**，告诉用户："目录 `X` 下没找到
plan/design 文件，也没收到描述。请补充描述，或先放一个 plan 文件进去。" 不要凭空
编造任务。

### 步骤 3：生成 PRD.md

#### PRD 格式模板

```
# PRD: <主题>

## 参考源文件

> 本 PRD 由以下文件推导生成。任务实现时以这些文件为准。

- `docs/plans/auth.md`
- `docs/design/login-flow.md`

## 任务列表

### [ ] Task 1：<动词开头的一句话描述>
- <子项 1>
- <子项 2>
- 单元测试覆盖

### [ ] Task 2：<描述>
- <子项>
- 单元测试覆盖
```

#### 场景一（根据描述生成）的规则

- 把用户的描述拆成 **3~8 个 Task**，每个 Task 是一个可独立实现、可独立提交的工作单元
- Task 标题用「动词 + 名词」：`实现用户登录`、`创建权限拦截器`、`修复并发计数 bug`
- 每个下列 2~5 个子项，写清楚要做什么（方法名、接口、字段、边界）
- 技术类 Task（Java 后端默认）一律加一条 `- 单元测试覆盖`
- Task 之间有依赖时按依赖顺序排列，但**不要**写依赖说明——循环脚本是顺序执行的
- 不要塞进非技术任务（如"开会讨论"），那是人的事

#### 场景二（根据 plan/design 生成）的规则

- **先通读所有源文件**，再动手写 Task。不要只读第一个文件就下结论
- 从源文件里提取"要做什么"，转成 Task 列表。源文件里的设计细节（数据结构、流程图、
  接口签名）作为子项写进对应 Task
- **必须在 PRD 里写「参考源文件」段**，列出每个引用的源文件相对路径。这是场景二的
  标志性产出，循环执行时 agent 会回看这些文件
- 如果源文件之间有矛盾（plan A 说用 Redis，design B 说用本地缓存），在 PRD 顶部用
  `> ⚠️ 注意：` 引用两处并说明你采用哪一种，让用户在下一轮纠正
- Task 粒度对齐源文件的自然分节：一个 plan 章节通常 = 一个 Task

#### 主题（标题第一行）怎么写

- 场景一：从用户描述里提炼，如「用户登录与权限校验模块」
- 场景二：用主源文件名或其 H1，如「支付网关接入」

### 步骤 4：生成 progress.txt

#### progress 格式模板

```
# Progress: <主题>
# 格式：[ ] = 待办, [x] = 已完成

已完成：
（尚无）

进行中：
（尚无）
```

初始化阶段**永远是空的**——「已完成」和「进行中」都写「（尚无）」。
不要预填任何 Task 状态，那是循环脚本干完活才更新的。

可选：如果目录里已经有源码文件（场景二常见），可以在标题段下面附一个**文件树
快照**，帮循环 agent 快速定位。格式见 `assets/progress-template.txt`。不确定就省略。

### 步骤 5：写盘前的安全检查

- 目标目录不存在 → 先 `mkdir -p <目录>`，再写文件
- 目标目录已存在 PRD.md / progress.txt → **不要静默覆盖**。先 Read 看内容，
  如果非空且有实质任务，停下问用户："`<目录>` 已有 PRD.md（N 个 Task），覆盖还是
  追加？" 覆盖时把旧文件备份为 `PRD.md.bak`
- 写文件用 UTF-8、LF 换行、文件末尾留一个空行

### 步骤 6：验证 + 汇报

写完后用 Grep 自检两件事（不通过就修）：

1. PRD 里每个 Task 都能被 `^### \[ \]` 命中
2. progress.txt 里同时有「已完成：」和「进行中：」

汇报格式（简洁，中文）：

```
✅ 已在 <目录>/ 初始化：

  PRD.md        — <N> 个 Task
                  场景：<一 / 二>
                  参考源文件：<列出，或"无">
  progress.txt  — 空白起步

下一步：
  ./ralph-once.sh <目录>      # 单步跑一个 Task
  ./afk-ralph.sh <目录> 10    # 全自动跑 10 轮
```

## 反模式（不要做）

- ❌ 把 Task 写成 `### Task 1`（漏了 `[ ]`）——脚本 grep 不到
- ❌ 在 progress.txt 里预填 `[x]` 或写"进行中：Task 1"——初始化就是空白
- ❌ 场景二里不列参考源文件——丢了场景二的核心价值
- ❌ 目录已有 PRD 时直接覆盖不备份
- ❌ 用英文写 Task 标题（违反全局中文约定）
- ❌ 一次初始化多个目录——一个调用只处理一个目录
- ❌ 在用户目录下多建一层 `test/simplejava/` 再写文件——`test/simplejava/`
  只是本仓库的格式样例，产出直接写到 `<目录>/PRD.md` 与 `<目录>/progress.txt`

## 参考

详细格式范例与扫描规则见同目录：

- `references/format-spec.md` — PRD / progress 的逐字段规范与正则
- `references/scan-rules.md` — 场景二的源文件扫描清单与优先级
- `assets/prd-template.md` — PRD 骨架（场景一 / 场景二两版）
- `assets/progress-template.txt` — progress 骨架（含可选文件树）
