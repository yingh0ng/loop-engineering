# Eval: loop-prd-init-skill

> 本文件同时包含机器可读的 JSON 规格（下方 ```json 块，由 `scripts/run_evals.py`
> 消费）与人类可读的说明。JSON 是权威来源。

## 检查项说明

| ID | 含义 |
|----|------|
| B1 | PRD.md 存在且首行 `# PRD: <主题>` |
| B2 | 至少一个 `### [ ] Task N：`（循环脚本 grep 能命中） |
| B3 | progress.txt 含「已完成：」和「进行中：」两段 |
| B4 | progress.txt 初始化无 `[x]` |
| B5 | PRD 中无已勾选 `[x]` Task |
| B6 | Task 标题为中文（非 ASCII 字母开头） |
| B7 | 场景二：PRD 含「参考源文件」段且至少一条引用 |

## 黄金样例

- **G1**：场景一，纯文字描述（pending-first-green）
- **G2**：场景二，目录内有 plan 文件（pending-first-green）
- **G3**：已有 PRD.md，触发覆盖确认（pending-first-green）

每个样例的输入见 `evals/input-case-*.txt`。首次 rollout 通过后用
`--promote` 固化为基线。

## 规格（机器可读）

```json
{
  "skill": "loop-prd-init-skill",
  "criteria": [
    {
      "id": "B1",
      "text": "PRD.md 存在且首行为 `# PRD: <主题>`",
      "type": "command",
      "cmd": "test -f \"{output}/PRD.md\" && head -1 \"{output}/PRD.md\" | grep -q '^# PRD: .'"
    },
    {
      "id": "B2",
      "text": "至少一个 `### [ ] Task N：` 行",
      "type": "command",
      "cmd": "grep -Eq '^### \\[ \\] Task [0-9]+：' \"{output}/PRD.md\""
    },
    {
      "id": "B3",
      "text": "progress.txt 含「已完成：」与「进行中：」两段",
      "type": "command",
      "cmd": "grep -q '^已完成：$' \"{output}/progress.txt\" && grep -q '^进行中：$' \"{output}/progress.txt\""
    },
    {
      "id": "B4",
      "text": "progress.txt 初始化无预填的 `- [x]` 已完成条目（注释行不算）",
      "type": "command",
      "cmd": "! grep -Eq '^\\s*-\\s*\\[x\\]' \"{output}/progress.txt\""
    },
    {
      "id": "B5",
      "text": "PRD 中无已勾选 `[x]` Task",
      "type": "command",
      "cmd": "! grep -Eq '^### \\[x\\] Task [0-9]+：' \"{output}/PRD.md\""
    },
    {
      "id": "B6",
      "text": "Task 标题为中文（非 ASCII 字母开头）",
      "type": "command",
      "cmd": "! grep -Eq '^### \\[ \\] Task [0-9]+：[A-Za-z]' \"{output}/PRD.md\""
    }
  ],
  "golden": [
    {
      "id": "G1",
      "input": "input-case-1.txt",
      "expected": null,
      "expected_status": "pending-first-green"
    },
    {
      "id": "G2",
      "input": "input-case-2.txt",
      "expected": null,
      "expected_status": "pending-first-green"
    },
    {
      "id": "G3",
      "input": "input-case-3.txt",
      "expected": null,
      "expected_status": "pending-first-green"
    }
  ]
}
```

## Optimize Handoff

固化基线后跑：

```bash
python3 scripts/run_evals.py --validate
python3 scripts/run_evals.py --rollout --promote
```
