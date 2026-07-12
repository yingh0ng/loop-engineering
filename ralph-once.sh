#!/bin/bash
# ============================================================
# ralph-once.sh — 循环工程·一步脚本
#
# 概念来源：Addy Osmani "Loop Engineering"
# https://addyosmani.com/blog/loop-engineering/
#
# 用法：
#   ./ralph-once.sh [目录]
#   默认在当前目录运行
#   示例：
#     ./ralph-once.sh                    # 当前目录
#     ./ralph-once.sh ~/code/qixi        # 指定项目
#     ./ralph-once.sh ~/code/qiqiao      # 指定项目
#
# 效果：
#   1. 读取 PRD.md 了解要做什么
#   2. 读取 progress.txt 知道做到哪了
#   3. 找出下一个未完成的任务，实现它
#   4. 提交改动
#   5. 更新 progress.txt
#   → 只做一件事，做完就停
# ============================================================
set -euo pipefail

# ---- 解析参数 ----
TARGET_DIR="${1:-.}"
cd "$TARGET_DIR"
TARGET_DIR="$(pwd)"

# ---- 配置 ----
PRD="$TARGET_DIR/test/simplejava/PRD.md"
PROGRESS="$TARGET_DIR/test/simplejava/progress.txt"

# ---- 前置检查 ----
if [ ! -f "$PRD" ]; then
    echo "❌ 错误：找不到 $PRD"
    echo "   请先创建 PRD.md 文件"
    exit 1
fi
if [ ! -f "$PROGRESS" ]; then
    echo "❌ 错误：找不到 $PROGRESS"
    echo "   请先创建 progress.txt 文件"
    exit 1
fi

# ---- 循环步骤 ----
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║      🔄  Ralph 循环工程 · 一步          ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# 步骤1：检查 git
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "❌ 错误：当前目录不是 git 仓库"
    echo "   请在 git 仓库中运行：git init"
    exit 1
fi

# 显示当前状态
echo "📋 现有文件："
git status --short 2>/dev/null || echo "   （无改动）"
echo ""

echo "📖 任务列表（摘自 test/simplejava/PRD.md）："
grep "^### \[.\]" "$PRD" 2>/dev/null || echo "   （无待办任务）"
echo ""

# 步骤2：执行一次 Claude Code 循环
# --permission-mode acceptEdits 自动接受文件编辑，不阻塞循环
# @PRD.md @progress.txt 让 Claude 了解需求和进度
# "ONLY DO ONE TASK AT A TIME" 防止一次做太多
echo "🚀 启动 Claude Code 执行一步……"
echo ""

claude --permission-mode acceptEdits \
    "请依次执行以下步骤，只做一件事：

1. 读取 @test/simplejava/PRD.md，理解当前的需求列表。
2. 读取 @test/simplejava/progress.txt，了解已经完成了哪些工作。
3. 找到 test/simplejava/PRD.md 中第一个标记为 [ ] 未完成的 Task。
4. 实现该 Task 中描述的功能。
5. 提交改动到 git（使用 'Task N：任务描述' 格式作为提交信息）。
6. 更新 progress.txt，记录刚刚完成的工作。
7. 把 test/simplejava/PRD.md 中对应的 [ ] 改为 [x]。

⚠️ 重要纪律：
- 只做一个 Task！不要一次性做多个 Task
- 如果一个 Task 包含多个子项（如 reverse、isPalindrome、countVowels），
  请全部实现，因为它们属于同一个 Task
- 确保有单元测试
- 提交信息请遵循提交规范"

# 步骤3：完成后显示摘要
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║       ✅  一步完成                       ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "📊 当前进度："
grep "^### \[.\]" "$PRD" 2>/dev/null || echo "   全部完成！"
echo ""
echo "📜 最近的提交："
git log --oneline -3 2>/dev/null || echo "   尚无提交"
echo ""
echo "💡 检查完结果后，可以再次运行："
echo "   ./ralph-once.sh"
echo ""
