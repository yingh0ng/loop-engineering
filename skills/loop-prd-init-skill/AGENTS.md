# AGENTS.md — loop-prd-init-skill

> 本文件遵循 AAIF（Agent Instruction Interchange Format）。完整技能定义见同目录
> `SKILL.md`。本文件面向优先读取 AGENTS.md 的工具（Codex CLI、Augment、Continue.dev、
> Zed 等）。

## 用途

为 loop-engineering（循环工程）项目在用户指定目录下初始化 `PRD.md` 与 `progress.txt`，
使 `ralph-once.sh` / `afk-ralph.sh` 循环脚本可立即运行。产出格式严格对齐
`test/simplejava/` 的既有约定（**格式样例，不是输出路径**）。

> 输出路径：直接写到用户给的 `<目录>/PRD.md` 与 `<目录>/progress.txt`。
> 不要在用户目录下多建 `test/simplejava/`——`ralph-once.sh` 里写死的是
> `$TARGET_DIR/PRD.md`。

## 激活触发

- 用户输入 `/loop-prd-init-skill`
- 自然语言："初始化 PRD"、"生成 PRD"、"loop prd init"、"循环工程初始化"、
  "给 <目录> 生成 PRD 和 progress"

## 两种场景

| 场景 | 输入 | 做法 |
|------|------|------|
| 场景一 | 目录 + 文字描述 | 把描述拆成 3~8 个 Task 写入 PRD |
| 场景二 | 目录（内有 plan/design 文件） | 通读源文件 → 提取 Task → PRD 里列「参考源文件」 |

两者同时出现时，**场景二优先**（文件即规格）。

## 硬约束

- PRD 中 Task 行必须是 `### [ ] Task N：<中文描述>`（`[ ]` 中间一个空格）
- progress.txt 必须含「已完成：」和「进行中：」两段，初始化时都写「（尚无）」
- 默认写入 `<目录>/PRD.md` 与 `<目录>/progress.txt`（**不**加 `test/simplejava/` 子目录）
- 已存在 PRD 时先确认，覆盖前备份为 `*.bak`
- 全程简体中文

## 使用示例

```
/loop-prd-init-skill test/myapi 实现用户登录与权限校验
/loop-prd-init-skill ~/code/qixi
```

完整工作流、格式模板、扫描规则见 `SKILL.md` 与 `references/`。
