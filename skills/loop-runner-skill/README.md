# loop-runner-skill

循环工程（Loop Engineering）的**执行器** skill。

读取指定目录的 `PRD.md` 与 `progress.txt`，从第一个未完成 Task 开始逐个实现，
每完成一个就在 PRD 里把 `[ ]` 改成 `[x]`、更新 progress、git 提交，循环到全部
完成或达到轮次上限（默认 10）。

## 与 afk-ralph.sh 的区别

| | `afk-ralph.sh` | 本 skill |
|---|---|---|
| 形态 | 外部 shell driver 反复调用 CLI | 对话内 agent 自驱 |
| 触发 | 终端 `./afk-ralph.sh` | IDE 对话 `/loop-runner-skill` |
| 循环主体 | shell 循环 + 每轮起一个 CLI 进程 | 当前 agent 自己在一个对话里跑完 |

两者**格式完全兼容**——PRD 的 `### [ ] Task N：` / `### [x] Task N：` 和
progress 的「已完成：/ 进行中：」两边都认，可以混用。

## 安装

### Claude Code

```bash
git clone <repo-url> ~/.claude/skills/loop-runner-skill
```

### VS Code Copilot（项目级）

```bash
git clone <repo-url> .github/skills/loop-runner-skill
```

### 其它平台 / 自动检测

```bash
./install.sh              # 自动检测
./install.sh --all        # 装到所有检测到的平台
```

## 使用

开新会话，输入：

```
/loop-runner-skill test/myapi          # 默认 10 轮
/loop-runner-skill ~/code/qixi 5       # 5 轮
/loop-runner-skill . 20                # 当前目录，20 轮
```

也支持自然语言："跑 test/myapi 的 PRD"、"继续 ~/code/qixi 的任务"。

## 行为要点

- **从第一个未完成 Task 开始**：每轮 `grep "^### \[ \]"` 取第一个，做完勾选下一个自动顶上
- **测试 / 构建以 PRD 为准**：不强加单元测试、不默认 mvn test，按 PRD 实际要求来
- **代码仓库自动识别**：PRD 所在目录不一定是仓库，agent 读 PRD 判断真正仓库在哪；
  找不到就停下，**不 git init**
- **原子提交**：一轮 = 实现 + 验收 + 勾选 + 更新 progress + git commit，任一失败停下报告
- **轮次语义**：轮次是上限，不是必须跑满；3 个 Task 设 10 轮，跑 3 轮就结束

## 辅助脚本

```bash
python3 scripts/show_progress.py <目录>      # 只看进度，不改文件
python3 scripts/validate_run.py <目录>       # 校验格式完整性
python3 scripts/run_pipeline.py <目录>       # 展示进度 + 校验
```

## 目录结构

```
loop-runner-skill/
├── SKILL.md                          # 技能定义（触发 + 工作流）
├── AGENTS.md                         # AAIF 格式，供 Codex/Augment/Continue 等
├── scripts/
│   ├── show_progress.py              # 只读展示进度
│   ├── validate_run.py               # 校验格式
│   ├── run_pipeline.py               # 编排入口
│   └── run_evals.py                  # 回归测试运行器
├── references/
│   ├── loop-protocol.md              # 循环状态机、终止条件、边界
│   └── prd-progress-format.md        # PRD/progress 精确格式与 grep 正则
├── assets/
│   └── progress-update-example.md    # progress 更新前后对照
├── evals/
│   └── loop-runner.eval.md           # 6 项检查 + 3 个黄金样例
├── install.sh
└── README.md
```

## 许可证

MIT
