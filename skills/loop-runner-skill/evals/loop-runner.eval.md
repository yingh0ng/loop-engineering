# Eval: loop-runner-skill

> 同时含机器可读 JSON 规格（下方 ```json 块，`scripts/run_evals.py` 消费）与
> 人类可读说明。JSON 为权威来源。

## 检查项说明

| ID | 含义 |
|----|------|
| B1 | show_progress 能解析 PRD，输出含已完成/未完成/总计数量 |
| B2 | 第一个未完成 Task 被 show_progress 正确识别为「下一个待办」 |
| B3 | PRD 完成态行精确匹配 `### [x] Task N：…`（描述保留） |
| B4 | PRD 未完成行精确匹配 `### [ ] Task N：…` |
| B5 | progress.txt 含「已完成：」「进行中：」两段 |
| B6 | validate_run 对合法产出报告通过 |

## 黄金样例

- **G1**：3 个 Task，1 个已完成，跑 1 轮 → 验证 show_progress 识别 + 单轮闭环
- **G2**：PRD 全 `[x]` → show_progress 报「全部完成」，不进入循环
- **G3**：PRD 格式错误（英文冒号）→ validate_run 报失败

详见 `evals/input-case-*.txt`。`pending-first-green`，首次 rollout 通过后固化。

## 规格（机器可读）

```json
{
  "skill": "loop-runner-skill",
  "criteria": [
    {
      "id": "B1",
      "text": "show_progress 输出含 已完成/未完成/总计 三个数字",
      "type": "command",
      "cmd": "python3 \"{skill_dir}/scripts/show_progress.py\" \"{case_dir}\" | grep -qE '已完成：.*未完成：.*总计：'"
    },
    {
      "id": "B2",
      "text": "show_progress 正确标出第一个未完成 Task 为下一个待办",
      "type": "command",
      "cmd": "python3 \"{skill_dir}/scripts/show_progress.py\" \"{case_dir}\" | grep -q '下一个待办'"
    },
    {
      "id": "B3",
      "text": "PRD 完成态行匹配 ### [x] Task N：…",
      "type": "command",
      "cmd": "grep -Eq '^### \\[x\\] Task [0-9]+：' \"{case_dir}/PRD.md\""
    },
    {
      "id": "B4",
      "text": "PRD 未完成行匹配 ### [ ] Task N：…",
      "type": "command",
      "cmd": "grep -Eq '^### \\[ \\] Task [0-9]+：' \"{case_dir}/PRD.md\""
    },
    {
      "id": "B5",
      "text": "progress.txt 含「已完成：」与「进行中：」两段",
      "type": "command",
      "cmd": "grep -q '^已完成：$' \"{case_dir}/progress.txt\" && grep -q '^进行中：$' \"{case_dir}/progress.txt\""
    },
    {
      "id": "B6",
      "text": "validate_run 对合法产出报告通过（退出码 0）",
      "type": "command",
      "cmd": "python3 \"{skill_dir}/scripts/validate_run.py\" \"{case_dir}\" >/dev/null 2>&1"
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

```bash
python3 scripts/run_evals.py --validate
python3 scripts/run_evals.py --rollout --promote
```
