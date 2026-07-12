#!/bin/bash
# ============================================================
# afk-ralph.sh — 循环工程·全自动模式

#
# 与 ralph-once.sh 的区别：
#   - 自动循环多次，直到 PRD 完成或达到迭代上限
#   - 使用 -p（print mode）非交互模式，输出到 stdout
#   - 解析 Claude 输出中的 <promise>COMPLETE</promise> 完成信号
#   - 一次性跑完指定轮次，适合 AFK 场景
#
# 用法：
#   ./afk-ralph.sh [目录] [迭代次数]
#   默认在当前目录运行，最多 10 轮
#   示例：
#     ./afk-ralph.sh                          # 当前目录，10 轮
#     ./afk-ralph.sh 5                        # 当前目录，5 轮
#     ./afk-ralph.sh ~/code/qixi              # 指定项目，10 轮
#     ./afk-ralph.sh ~/code/qixi 20           # 指定项目，20 轮
#     ./afk-ralph.sh . 5                      # 当前目录，5 轮
# ============================================================
set -euo pipefail

# ---- 解析参数 ----
# 第一个参数：目标目录（纯数字 = 向后兼容，当做迭代次数）
if [ $# -ge 1 ]; then
    if [[ "$1" =~ ^[0-9]+$ ]]; then
        TARGET_DIR="."
        MAX_ITERATIONS="$1"
    else
        TARGET_DIR="$1"
        MAX_ITERATIONS="${2:-10}"
    fi
else
    TARGET_DIR="."
    MAX_ITERATIONS=10
fi

# 切换到目标目录
cd "$TARGET_DIR"
TARGET_DIR="$(pwd)"

# ---- 配置 ----
PRD="$TARGET_DIR/test/simplejava/PRD.md"
PROGRESS="$TARGET_DIR/test/simplejava/progress.txt"
CLAUDE_BIN="claude"

# ---- 颜色输出 ----
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ---- 前置检查 ----
if ! command -v "$CLAUDE_BIN" &> /dev/null; then
    echo -e "${RED}❌ 错误：找不到 claude 命令${NC}"
    echo "   请确保 Claude Code 已安装并在 PATH 中"
    exit 1
fi

if [ ! -f "$PRD" ]; then
    echo -e "${RED}❌ 错误：找不到 $PRD${NC}"
    exit 1
fi

if [ ! -f "$PROGRESS" ]; then
    echo -e "${RED}❌ 错误：找不到 $PROGRESS${NC}"
    exit 1
fi

if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo -e "${RED}❌ 错误：当前目录不是 git 仓库${NC}"
    exit 1
fi

# ---- 检查是否有待办任务 ----
remaining_tasks() {
    grep -c "^### \[ \]" "$PRD" 2>/dev/null || echo "0"
}

# ---- 打印当前状态 ----
print_status() {
    echo ""
    echo -e "${BLUE}╔══════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║    🔄  AFK Ralph 循环工程                ║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "  项目：${TARGET_DIR}"
    echo -e "  PRD：${PRD}"
    echo -e "${YELLOW}  剩余待办：$(remaining_tasks) 个 Task${NC}"
    echo -e "${YELLOW}  最大迭代：${MAX_ITERATIONS} 轮${NC}"
    echo ""

    if [ "$(remaining_tasks)" -eq 0 ]; then
        echo -e "${GREEN}  ✅ 所有 Task 已完成！${NC}"
        echo "  本次不会执行任何操作。"
        echo ""
        exit 0
    fi
}

# ---- 执行循环 ----
print_status

echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${YELLOW}  开始执行 ${MAX_ITERATIONS} 轮自动循环${NC}"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

for ((i=1; i<=MAX_ITERATIONS; i++)); do
    echo -e "${BLUE}[${i}/${MAX_ITERATIONS}] 启动 Claude……${NC}"

    # 执行一次 Claude 循环（print mode）
    result=$("$CLAUDE_BIN" --permission-mode acceptEdits -p "@PRD.md @progress.txt

1. 读取 @test/simplejava/PRD.md，理解所有任务需求。
2. 读取 @test/simplejava/progress.txt，了解当前完成进度。
3. 找到 test/simplejava/PRD.md 中第一个标记为 [ ] 未完成的 Task。
4. 实现该 Task 中描述的所有功能。
5. 确保有完整的单元测试覆盖。
6. 运行 mvn test 确保所有测试通过。
7. 更新 progress.txt，记录本次完成的工作。
8. 把 test/simplejava/PRD.md 中对应的 [ ] 改为 [x]。
9. 提交改动到 git（使用「Task N：任务描述」格式）。

⚠️ 重要纪律：
- 只做一个 Task！不要一次性做多个
- 如果一个 Task 包含多个子项，全部实现
- 确保测试通过后再提交
- 如果所有 Task 都已完成，请在输出中包含 <promise>COMPLETE</promise>")

    echo -e "${GREEN}[${i}/${MAX_ITERATIONS}] 输出结果：${NC}"
    echo "$result" | head -80
    echo ""
    echo -e "${GREEN}[${i}/${MAX_ITERATIONS}] ─────────────────────────${NC}"

    # 检查完成信号
    if echo "$result" | grep -q "<promise>COMPLETE</promise>"; then
        echo ""
        echo -e "${GREEN}╔══════════════════════════════════════════╗${NC}"
        echo -e "${GREEN}║   🎉  PRD 全部完成！                     ║${NC}"
        echo -e "${GREEN}║   共执行 ${i} 轮                          ║${NC}"
        echo -e "${GREEN}╚══════════════════════════════════════════╝${NC}"
        echo ""

        # 显示最终提交历史
        echo -e "${BLUE}📜 所有提交记录：${NC}"
        if [ "$i" -gt 0 ]; then
            git log --oneline -"$(( i + 1 ))${MAX_ITERATIONS}" 2>/dev/null || true
        fi
        echo ""
        exit 0
    fi

    # 检查是否所有 Task 已完成（防御性检查）
    if [ "$(remaining_tasks)" -eq 0 ]; then
        echo -e "${GREEN}✅ 所有 Task 已完成（PRD 中无剩余待办）${NC}"
        echo ""
        git log --oneline -5 2>/dev/null || true
        echo ""
        exit 0
    fi

    echo -e "${YELLOW}[${i}/${MAX_ITERATIONS}] 还有 $(remaining_tasks) 个 Task 待完成，继续下一轮……${NC}"
    echo ""
done

# ---- 达到迭代上限 ----
echo ""
echo -e "${YELLOW}╔══════════════════════════════════════════╗${NC}"
echo -e "${YELLOW}║   ⏸  达到迭代上限（${MAX_ITERATIONS} 轮）     ║${NC}"
echo -e "${YELLOW}║   还剩 $(remaining_tasks) 个 Task 未完成         ║${NC}"
echo -e "${YELLOW}╚══════════════════════════════════════════╝${NC}"
echo ""
echo -e "  继续执行：${BLUE}./afk-ralph.sh ${MAX_ITERATIONS}${NC}"
echo -e "  单步调试：${BLUE}./ralph-once.sh${NC}"
echo ""

exit 0
