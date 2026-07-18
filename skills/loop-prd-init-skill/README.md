# loop-prd-init-skill

循环工程（Loop Engineering）项目的 **PRD / progress 初始化器**。

在用户指定目录下（直接写到该目录）按 `test/simplejava/` 的格式约定生成 `PRD.md`
与 `progress.txt`，让 `ralph-once.sh` / `afk-ralph.sh` 循环脚本可以直接跑起来。

> **路径说明**：`test/simplejava/` 只是本仓库的**格式样例**，不是输出路径。
> 产出直接写到用户给的 `<目录>/PRD.md` 与 `<目录>/progress.txt`，这与
> `ralph-once.sh` 里 `PRD="$TARGET_DIR/PRD.md"` 的写死路径一致。

## 两种场景

| 场景 | 输入 | 做法 |
|------|------|------|
| **场景一** | 目录 + 文字描述 | 把描述拆成 3~8 个 Task 写入 PRD |
| **场景二** | 目录（内有 plan/design 文件） | 通读源文件 → 提取 Task → PRD 里列「参考源文件」 |

两者同时出现时，**场景二优先**（文件即规格，文字是注解）。

## 安装

### Claude Code

```bash
git clone <repo-url> ~/.claude/skills/loop-prd-init-skill
```

### VS Code Copilot（项目级）

```bash
git clone <repo-url> .github/skills/loop-prd-init-skill
```

### Cursor（项目级，无全局路径）

```bash
git clone <repo-url> .cursor/skills/loop-prd-init-skill
```

### 其它平台 / 自动检测

```bash
./install.sh              # 自动检测当前平台
./install.sh --all        # 装到所有检测到的平台
./install.sh --platform gemini
```

## 使用

打开新会话，输入：

```
/loop-prd-init-skill test/myapi 实现用户登录与权限校验模块
/loop-prd-init-skill ~/code/qixi
```

也支持自然语言触发：

```
帮我在 test/cache 目录初始化 PRD 和 progress
给 test/qiqiao 生成 PRD，描述见 docs/plans/auth.md
```

## 产出

在 `<目录>/` 下生成：

- `PRD.md` — 任务列表（`### [ ] Task N：<中文描述>`）
- `progress.txt` — 空白起步（已完成 / 进行中两段均写「（尚无）」）

格式严格对齐循环脚本里的 grep 正则（`^### \[.\]`、`^### \[ \]`）。

## 目录结构

```
loop-prd-init-skill/
├── SKILL.md                          # 技能定义（触发 + 工作流）
├── AGENTS.md                         # AAIF 格式，供 Codex/Augment/Continue 等读取
├── scripts/
│   ├── scan_sources.py               # 场景二：扫描 plan/design 源文件
│   ├── validate_prd_progress.py      # 校验产出格式能被循环脚本识别
│   └── run_evals.py                  # 回归测试运行器
├── references/
│   ├── format-spec.md                # PRD / progress 逐字段规范
│   └── scan-rules.md                 # 场景二源文件扫描清单与优先级
├── assets/
│   ├── prd-template.md               # PRD 骨架（场景一 / 场景二两版）
│   └── progress-template.txt         # progress 骨架
├── evals/
│   └── loop-prd-init.eval.md         # 二进制检查 + 黄金样例
├── install.sh                        # 跨平台安装器
└── README.md
```

## 验证产出

初始化后用校验脚本自检（也可由 skill 在写盘后自动跑）：

```bash
python3 scripts/validate_prd_progress.py <目标目录>
```

通过即表示循环脚本能正确识别。

## 许可证

MIT
