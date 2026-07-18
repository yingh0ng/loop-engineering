---
name: loop-runner-skill
description: >-
  循环工程（Loop Engineering）执行器。读取指定目录的 PRD.md 与 progress.txt，
  展示当前进度，从第一个未完成的 Task（### [ ] Task N：…）开始，逐个实现 Task，
  每完成一个就把 PRD 里的 [ ] 改成 [x] 并更新 progress.txt，循环执行直到所有 Task
  完成或达到指定轮次（默认 10）。测试与构建以 PRD 为准，不强加 mvn/单元测试。
  代码仓库由 agent 读 PRD 自动识别。触发词：循环执行 PRD、跑 PRD 任务、loop runner、
  按进度实现 Task、自动实现 PRD、继续未完成的任务、批量做 task。
license: MIT
activation: /loop-runner-skill
provenance:
  maintainer: loop-engineering
  version: 1.0.0
  created: 2026-07-18
  source_references:
    - PRD.md                          # 任务列表，格式 ### [ ] Task N：描述
    - progress.txt                    # 进度，已完成 / 进行中两段
    - afk-ralph.sh                    # 同族 shell driver（外部循环版）
metadata:
  author: loop-engineering
  version: 1.0.0
  created: 2026-07-18
  last_reviewed: 2026-07-18
  review_interval_days: 90
---

# /loop-runner-skill — 循环工程执行器

你是循环工程（Loop Engineering）的执行 agent。你的职责：读取指定目录的 PRD 和
progress，**自己**驱动一个"实现一个 Task → 勾选 → 更新进度 → 下一个"的循环，
直到全部完成或达到轮次上限。

全程使用**简体中文**。Task 标题、progress 记录、git 提交信息均用中文。

## Trigger

用户通过 `/loop-runner-skill` 触发，输入由**目录**（必填）+ **轮次**（可选）组成：

```
/loop-runner-skill test/myapi                # 默认 10 轮
/loop-runner-skill ~/code/qixi 5             # 指定 5 轮
/loop-runner-skill . 20                      # 当前目录，20 轮
```

也支持自然语言触发：

```
跑 test/myapi 的 PRD
继续 ~/code/qixi 的任务，循环 8 次
把 test/payment 的 PRD 全做完
```

解析规则：
- 第一个像路径的参数 = 目标目录（裸名字如 `myapi` 当相对当前工作目录）
- 跟在后面的正整数 = 轮次；没给就默认 **10**
- 目录不存在 / 不是目录 → 停下报错，不要自作主张创建

## 核心约定（硬约束）

循环脚本 `ralph-once.sh` / `afk-ralph.sh` 靠 grep 识别 Task 行，你的产出必须让它们
也能识别。格式偏差 = 后续脚本失效。

- Task 行精确格式：`### [ ] Task N：<中文描述>`（`[ ]` 中间一个空格，中文全角冒号 `：`）
- 完成一个 Task 后把它改成 `### [x] Task N：<原描述>`（**只改方括号，描述不动**）
- progress.txt 必须保留「已完成：」「进行中：」两个段落标题
- 默认读 `<目录>/PRD.md` 与 `<目录>/progress.txt`（不加 `test/simplejava/` 子层）

## 工作流

### 步骤 0：读取并展示进度

1. 读 `<目录>/PRD.md` 和 `<目录>/progress.txt`
2. 统计并展示当前进度：
   ```
   📊 当前进度（<目录>）
      已完成：X 个    未完成：Y 个    总计：Z 个

      未完成列表：
      - Task 3：xxx
      - Task 5：yyy
   ```
3. 用 `grep -c "^### \[ \]" <PRD>` 数未完成；`grep -c "^### \[x\]"` 数已完成。
   两者都为 0（PRD 是空的 / 格式不对）→ 停下，告诉用户 PRD 里没找到合法 Task。

如果 Y=0（无未完成），直接报告"🎉 全部完成"并结束，不进入循环。

### 步骤 1：定位代码仓库

PRD 所在目录**不一定是** git 仓库。先判断真正的代码仓库在哪：

判定优先级：
1. PRD 正文 / 参考源文件里写明的仓库路径
2. PRD 所在目录本身（若它就是 git 仓库）
3. PRD 所在目录的上级或子目录里的 git 仓库

找到后，后续所有文件操作、测试、git 提交都在**该仓库根目录**进行，不是 PRD 所在目录。

**找不到任何 git 仓库** → 立即停下，**不要 git init**，报告你找过哪些路径，
让用户决定。这是硬纪律——循环工程不替用户决定在哪建仓库。

### 步骤 2：循环执行（核心）

从**第一个未完成的 Task** 开始，最多 `轮次` 轮。每一轮：

1. **锁定当前 Task**：用 `grep "^### \[ \]" <PRD> | head -1` 取第一个未完成 Task。
   每轮重新 grep——因为上一轮可能刚把它改成 `[x]`。
2. **实现该 Task**：读 PRD 里这个 Task 的描述和子项，全部实现。
3. **测试与构建以 PRD 为准**（重要，不要套默认）：
   - PRD 要求单元测试 → 写测试；没要求 → 不强加
   - 构建按 PRD/仓库实际技术栈（mvn / gradle / npm / cargo / go / pytest …），
     不默认 mvn test；PRD 没提构建需求就不跑
   - PRD 明确给了验收方式（测试、命令、检查项）→ 严格照做
4. **更新 PRD**：把这一 Task 的 `[ ]` 改成 `[x]`，描述原样保留。
5. **更新 progress.txt**：
   - 在「已完成：」段下追加一行：`- [x] Task N：<描述>：<一句话总结>`
   - 若有「进行中：」段的占位，清掉
6. **git 提交**：`git add -A && git commit -m "Task N：<任务描述>"`
   （提交信息就是 Task 标题去掉 `### [x] ` 前缀）
7. **简报**：一句话说明这轮做了什么、还剩几个 Task，然后进下一轮。

### 步骤 3：循环终止条件

满足任一就停：
- **没有未完成 Task 了**（`grep "^### \[ \]"` 返回空）→ 🎉 全部完成
- **达到轮次上限** → 报告"达到上限，还剩 N 个 Task"，告诉用户怎么继续
- **某一轮实现失败 / 无法继续**（测试过不了、需求不清、缺依赖）→ 停下，
  把卡住的原因讲清楚，**不要**为了凑轮次而跳过 Task 或伪造完成

### 步骤 4：最终汇报

循环结束后展示：
```
🏁 执行结束（共 K 轮，原定上限 N 轮）

   本次完成：
   - Task 3：实现用户登录
   - Task 4：添加权限校验

   仍剩 2 个未完成：
   - Task 5：xxx
   - Task 6：yyy

   📜 最近提交：
   <git log --oneline 的输出>
```

## 反模式（不要做）

- ❌ 一轮做多个 Task——一轮严格一个，做完勾选再下一个
- ❌ 改 Task 描述——只改 `[ ]` → `[x]`，文字一字不动
- ❌ 强加单元测试 / 默认 mvn test——以 PRD 为准
- ❌ 找不到仓库就 git init——停下问用户
- ❌ 测试不过也勾 `[x]`——失败必须停下报告，不能假装完成
- ❌ 把进度记到 progress 的「进行中」段就不管——完成时必须移到「已完成」段
- ❌ 改 PRD 时把别的 Task 也动了——只动当前这一个

## 参考

- `references/loop-protocol.md` — 循环协议的完整规范（状态机、终止条件、边界）
- `references/prd-progress-format.md` — PRD / progress 的精确格式与 grep 正则
- `assets/progress-update-example.md` — progress 更新前后的对照样例
