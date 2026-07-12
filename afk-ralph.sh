#!/bin/bash
# ============================================================
# afk-ralph.sh — 循環工程·全自動模式
#
# 概念來源：Addy Osmani "Loop Engineering"
# https://addyosmani.com/blog/loop-engineering/
#
# 與 ralph-once.sh 的區別：
#   - 自動循環多次，直到 PRD 完成或達到迭代上限
#   - 使用 -p（print mode）非交互模式，輸出到 stdout
#   - 解析 Claude 輸出中的 <promise>COMPLETE</promise> 完成信號
#   - 一次性跑完指定輪次，適合 AFK 場景
#
# 用法：
#   ./afk-ralph.sh [迭代次數]
#   默認迭代次數：10
#   示例：./afk-ralph.sh     # 最多跑 10 輪
#         ./afk-ralph.sh 5   # 最多跑 5 輪
#         ./afk-ralph.sh 20  # 最多跑 20 輪
# ============================================================
set -euo pipefail

# ---- 配置 ----
LOOP_DIR="$(cd "$(dirname "$0")" && pwd)"
PRD="$LOOP_DIR/PRD.md"
PROGRESS="$LOOP_DIR/progress.txt"
MAX_ITERATIONS="${1:-10}"
CLAUDE_BIN="claude"

# ---- 顏色輸出 ----
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ---- 前置檢查 ----
if ! command -v "$CLAUDE_BIN" &> /dev/null; then
    echo -e "${RED}❌ 錯誤：找不到 claude 命令${NC}"
    echo "   請確保 Claude Code 已安裝並在 PATH 中"
    exit 1
fi

if [ ! -f "$PRD" ]; then
    echo -e "${RED}❌ 錯誤：找不到 $PRD${NC}"
    exit 1
fi

if [ ! -f "$PROGRESS" ]; then
    echo -e "${RED}❌ 錯誤：找不到 $PROGRESS${NC}"
    exit 1
fi

if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo -e "${RED}❌ 錯誤：當前目錄不是 git 倉庫${NC}"
    exit 1
fi

# ---- 檢查是否有待辦任務 ----
remaining_tasks() {
    grep -c "^### \[ \]" "$PRD" 2>/dev/null || echo "0"
}

# ---- 打印當前狀態 ----
print_status() {
    echo ""
    echo -e "${BLUE}╔══════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║    🔄  AFK Ralph 循環工程                ║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  項目：${LOOP_DIR}"
    echo -e "${YELLOW}  剩餘待辦：$(remaining_tasks) 個 Task${NC}"
    echo -e "${YELLOW}  最大迭代：${MAX_ITERATIONS} 輪${NC}"
    echo ""

    if [ "$(remaining_tasks)" -eq 0 ]; then
        echo -e "${GREEN}  ✅ 所有 Task 已完成！${NC}"
        echo "  本次不會執行任何操作。"
        echo ""
        exit 0
    fi
}

# ---- 執行循環 ----
print_status

echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}  開始執行 ${MAX_ITERATIONS} 輪自動循環${NC}"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

for ((i=1; i<=MAX_ITERATIONS; i++)); do
    echo -e "${BLUE}[${i}/${MAX_ITERATIONS}] 啟動 Claude……${NC}"

    # 執行一次 Claude 循環（print mode）
    result=$("$CLAUDE_BIN" --permission-mode acceptEdits -p "@PRD.md @progress.txt

1. 讀取 @PRD.md，理解所有任務需求。
2. 讀取 @progress.txt，了解當前完成進度。
3. 找到 PRD.md 中第一個標記為 [ ] 未完成的 Task。
4. 實現該 Task 中描述的所有功能。
5. 確保有完整的單元測試覆蓋。
6. 運行 mvn test 確保所有測試通過。
7. 更新 progress.txt，記錄本次完成的工作。
8. 把 PRD.md 中對應的 [ ] 改為 [x]。
9. 提交改動到 git（使用「Task N：任務描述」格式）。

⚠️ 重要紀律：
- 只做一個 Task！不要一次性做多個
- 如果一個 Task 包含多個子項，全部實現
- 確保測試通過後再提交
- 如果所有 Task 都已完成，請在輸出中包含 <promise>COMPLETE</promise>")

    echo -e "${GREEN}[${i}/${MAX_ITERATIONS}] 輸出結果：${NC}"
    echo "$result" | head -80
    echo ""
    echo -e "${GREEN}[${i}/${MAX_ITERATIONS}] ─────────────────────────${NC}"

    # 檢查完成信號
    if echo "$result" | grep -q "<promise>COMPLETE</promise>"; then
        echo ""
        echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║   🎉  PRD 全部完成！                     ║${NC}"
        echo -e "${GREEN}║   共執行 ${i} 輪                          ║${NC}"
        echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
        echo ""

        # 顯示最終提交歷史
        echo -e "${BLUE}📜 所有提交記錄：${NC}"
        if [ "$i" -gt 0 ]; then
            git log --oneline -"$(( i + 1 ))${MAX_ITERATIONS}" 2>/dev/null || true
        fi
        echo ""
        exit 0
    fi

    # 檢查是否所有 Task 已完成（防禦性檢查）
    if [ "$(remaining_tasks)" -eq 0 ]; then
        echo -e "${GREEN}✅ 所有 Task 已完成（PRD 中無剩餘待辦）${NC}"
        echo ""
        git log --oneline -5 2>/dev/null || true
        echo ""
        exit 0
    fi

    echo -e "${YELLOW}[${i}/${MAX_ITERATIONS}] 還有 $(remaining_tasks) 個 Task 待完成，繼續下一輪……${NC}"
    echo ""
done

# ---- 達到迭代上限 ----
echo ""
echo -e "${YELLOW}╔══════════════════════════════════════════╗${NC}"
echo -e "${YELLOW}║   ⏸  達到迭代上限（${MAX_ITERATIONS} 輪）     ║${NC}"
echo -e "${YELLOW}║   還剩 $(remaining_tasks) 個 Task 未完成         ║${NC}"
echo -e "${YELLOW}╚══════════════════════════════════════════╝${NC}"
echo ""
echo -e "  繼續執行：${BLUE}./afk-ralph.sh ${MAX_ITERATIONS}${NC}"
echo -e "  單步調試：${BLUE}./ralph-once.sh${NC}"
echo ""

exit 0
