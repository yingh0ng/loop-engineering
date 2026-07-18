# AGENTS.md — loop-runner-skill

> 遵循 AAIF（Agent Instruction Interchange Format）。完整定义见同目录 `SKILL.md`。
> 本文件面向优先读 AGENTS.md 的工具（Codex CLI、Augment、Continue.dev、Zed 等）。

## 用途

循环工程执行器。读取指定目录的 `PRD.md` 与 `progress.txt`，从第一个未完成 Task
（`### [ ] Task N：…`）开始逐个实现，每完成一个就在 PRD 里把 `[ ]` 改成 `[x]`、
更新 progress、git 提交，循环到全部完成或达到轮次上限（默认 10）。

与 `afk-ralph.sh` 的区别：脚本是**外部 shell driver** 反复调用 CLI；本 skill 是
**对话内 agent 自驱**——用户在 IDE 说一句话，当前 agent 自己跑循环。

## 激活触发

- `/loop-runner-skill <目录> [轮次]`
- 自然语言："跑 X 的 PRD"、"继续 X 的任务"、"把 X 的 PRD 做完"

## 硬约束

- Task 行精确格式 `### [ ] Task N：<中文描述>`；完成只改 `[ ]`→`[x]`，描述不动
- progress.txt 保留「已完成：」「进行中：」两段
- 默认读 `<目录>/PRD.md` 与 `<目录>/progress.txt`
- 测试 / 构建以 PRD 为准，不强加单元测试、不默认 mvn
- 代码仓库由 agent 读 PRD 自动识别；找不到就停下，**不 git init**
- 一轮一个 Task；测试不过不勾 `[x]`，停下报告
- 全程简体中文

## 使用示例

```
/loop-runner-skill test/myapi          # 默认 10 轮
/loop-runner-skill ~/code/qixi 5       # 5 轮
```

完整工作流、循环协议、格式正则见 `SKILL.md` 与 `references/`。
