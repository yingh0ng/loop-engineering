# Loop Engineering

基于 Addy Osmani 和 Matt Pocock的方法论方法论实现的自动化开发循环系统。

## 核心理念

> **不再手动逐轮提示 AI 代理，而是设计自主循环——由系统自己发现任务、调度执行、验证结果、持久化状态、安排下一次运行。**

### 循环的 5 个动作

| 动作 | 说明 |
|---|---|
| **Discovery（发现）** | 扫描 PRD.md 找到下一个未完成的任务 |
| **Handoff（移交）** | 在项目目录中隔离执行 |
| **Verification（验证）** | 运行 `mvn test` 确保测试通过 |
| **Persistence（持久化）** | 进度写入 `progress.txt`，状态穿越上下文窗口 |
| **Scheduling（调度）** | 自动进入下一轮或停等人工确认 |

## 脚本

### `ralph-once.sh` — 人机协同模式

每次只做一个 Task，完成后停住。你检查结果，再决定是否跑下一次。

```bash
./ralph-once.sh                     # 当前目录
./ralph-once.sh ~/code/qixi         # 指定项目
```

### `afk-ralph.sh` — 全自动模式（AFK）

自动循环执行，直到 PRD 全部完成或达到迭代上限。去冲杯咖啡，回来看提交。

```bash
./afk-ralph.sh                      # 当前目录，最多 10 轮
./afk-ralph.sh 5                    # 当前目录，最多 5 轮
./afk-ralph.sh ~/code/qixi          # 指定项目，10 轮
./afk-ralph.sh ~/code/qixi 20       # 指定项目，20 轮
```

## 快速开始

### 1. 初始化项目

```bash
mkdir -p test/simplejava
```

### 2. 创建 PRD.md

```markdown
# PRD: 项目需求文档

## 任务列表

### [ ] Task 1：实现用户登录功能
- 用户名密码登录
- JWT token 签发
- 单元测试覆盖

### [ ] Task 2：实现权限校验拦截器
- 从请求头解析 token
- 鉴权失败返回 401
- 单元测试覆盖
```

### 3. 创建 progress.txt

```markdown
# Progress: 进度追踪

已完成：
（尚无）

进行中：
（尚无）
```

### 4. 跑起来

```bash
# 先跑一步熟悉流程
./ralph-once.sh ~/code/your-project

# 检查结果没问题，全自动冲
./afk-ralph.sh ~/code/your-project 10
```

## 工作流

### 单步模式（ralph-once.sh）

```
启动 → 检查 PRD → 找到待办 Task → 实现 → 测试 → 提交 → 更新进度 → 停等
       ↑                                                          │
       └────────────────── 你检查结果，再跑一次 ──────────────────┘
```

### 全自动模式（afk-ralph.sh）

```
启动 → 循环[ Task1 → Task2 → Task3 → ... → 达到上限 | PRD完成 ]
                                              ↓
                                       输出完成信号 ∎
```

每次循环：
1. 读取 `test/simplejava/PRD.md`，理解需求
2. 读取 `test/simplejava/progress.txt`，了解进度
3. 找到第一个 `[ ]` 未完成的 Task
4. 实现功能 + 单元测试
5. 运行 `mvn test` 验证
6. 更新 `test/simplejava/progress.txt`
7. 标记 `test/simplejava/PRD.md` 中对应 Task 为 `[x]`
8. 提交到 git
9. 检测到 `<promise>COMPLETE</promise>` 信号则自动退出

## 项目结构

```
loop-engineering/
├── ralph-once.sh                 # 单步模式脚本
├── afk-ralph.sh                  # 全自动模式脚本
├── README.md
├── test/
│   └── simplejava/
│       ├── PRD.md                # 需求文档（待办列表）
│       └── progress.txt          # 进度追踪
├── src/
│   └── main/java/com/loop/
│       ├── StringUtils.java
│       ├── ConfigLoader.java
│       ├── ConfigLoadException.java
│       └── RequestCounter.java
├── pom.xml
└── .gitignore
```

## 在企业项目中使用

将 Loop Engineering 接入现有项目（如 qixi、qiqiao）：

```bash
# 1. 在项目根目录创建 PRD 目录
cd ~/code/qixi
mkdir -p test/simplejava

# 2. 编写 PRD.md，列出待实现的需求或待修复的 Bug
# 3. 运行循环
~/code/loop-engineering/afk-ralph.sh ~/code/qixi 10
```


### 典型场景

| 场景 | 做法 |
|---|---|
| **需求开发** | 把需求拆成 Task 写入 PRD.md，跑循环逐个实现 |
| **Bugfix** | 每个 Bug 写成一个 Task，包含复现步骤和期望结果 |
| **技术债务** | 列出重构项（提取公共方法、补充测试等） |
| **代码审查** | 把 Review 意见转成 Task，跑一步修一个 |
| **新人 onboarding** | PRD 就是开发任务清单，跑完即完成 |

## 设计原则

- **Human-in-the-loop**：`ralph-once.sh` 每步停等，你裁决结果
- **增量提交**：每次只做一个 Task，提交信息可追溯
- **Generator/Evaluator 分离**：脚本只管调度，Claude 执行，你作为独立 Evaluator 做裁决
- **状态持久化**：`progress.txt` 存到磁盘，跨越上下文窗口
- **零外部依赖**：只需 Claude Code + git，不需要 DevOps 工具链

## 参考

- [Loop Engineering - Addy Osmani](https://addyosmani.com/blog/loop-engineering/)
- [Getting Started With Ralph](https://x.com/mattpocockuk/status/2009276031622918474)
