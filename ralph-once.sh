#!/bin/bash
# ============================================================
# ralph-once.sh — 循環工程·一步腳本
#
# 概念來源：Addy Osmani "Loop Engineering"
# https://addyosmani.com/blog/loop-engineering/
#
# 用法：
#   ./ralph-once.sh
#   ./ralph-once.sh /path/to/project
#
# 效果：
#   1. 讀取 PRD.md 了解要做什麼
#   2. 讀取 progress.txt 知道做到哪了
#   3. 找出下一個未完成的任務，實現它
#   4. 提交改動
#   5. 更新 progress.txt
#   → 只做一件事，做完就停
# ============================================================
set -euo pipefail

# ---- 配置 ----
LOOP_DIR="$(cd "$(dirname "$0")" && pwd)"
PRD="$LOOP_DIR/PRD.md"
PROGRESS="$LOOP_DIR/progress.txt"

# ---- 前置檢查 ----
if [ ! -f "$PRD" ]; then
    echo "❌ 錯誤：找不到 $PRD"
    echo "   請先創建 PRD.md 文件"
    exit 1
fi
if [ ! -f "$PROGRESS" ]; then
    echo "❌ 錯誤：找不到 $PROGRESS"
    echo "   請先創建 progress.txt 文件"
    exit 1
fi

# ---- 循環步驟 ----
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║      🔄  Ralph 循環工程 · 一步          ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# 步驟1：檢查 git
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "❌ 錯誤：當前目錄不是 git 倉庫"
    echo "   請在 git 倉庫中運行：git init"
    exit 1
fi

# 顯示當前狀態
echo "📋 現有文件："
git status --short 2>/dev/null || echo "   （無改動）"
echo ""

echo "📖 任務列表（摘自 PRD.md）："
grep "^### \[.\]" "$PRD" 2>/dev/null || echo "   （無待辦任務）"
echo ""

# 步驟2：執行一次 Claude Code 循環
# --permission-mode acceptEdits 自動接受文件編輯，不阻塞循環
# @PRD.md @progress.txt 讓 Claude 了解需求和進度
# "ONLY DO ONE TASK AT A TIME" 防止一次做太多
echo "🚀 啟動 Claude Code 執行一步……"
echo ""

claude --permission-mode acceptEdits \
    "請依次執行以下步驟，只做一件事：

1. 讀取 @PRD.md，理解當前的需求列表。
2. 讀取 @progress.txt，了解已經完成了哪些工作。
3. 找到 PRD.md 中第一個標記為 [ ] 未完成的 Task。
4. 實現該 Task 中描述的功能。
5. 提交改動到 git（使用 'Task N：任務描述' 格式作為提交信息）。
6. 更新 progress.txt，記錄剛剛完成的工作。
7. 把 PRD.md 中對應的 [ ] 改為 [x]。

⚠️ 重要紀律：
- 只做一個 Task！不要一次性做多個 Task
- 如果一個 Task 包含多個子項（如 reverse、isPalindrome、countVowels），
  請全部實現，因為它們屬於同一個 Task
- 確保有單元測試
- 提交信息請遵循提交規範"

# 步驟3：完成後顯示摘要
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║       ✅  一步完成                       ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "📊 當前進度："
grep "^### \[.\]" "$PRD" 2>/dev/null || echo "   全部完成！"
echo ""
echo "📜 最近的提交："
git log --oneline -3 2>/dev/null || echo "   尚無提交"
echo ""
echo "💡 檢查完結果後，可以再次運行："
echo "   ./ralph-once.sh"
echo ""
