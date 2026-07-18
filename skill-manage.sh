#!/bin/bash
# ============================================================
# skill-manage.sh — loop-prd-init-skill 安装与更新
#
# 用法：
#   ./skill-manage.sh install   # 仅在缺失时安装到两个目标目录
#   ./skill-manage.sh update    # 强制用本工作区版本覆盖两个目标目录
#   ./skill-manage.sh status    # 只查看当前安装状态，不做改动
#
# 目标目录（与 ralph-once.sh / afk-ralph.sh 可发现的路径一致）：
#   ~/.agents/skills/loop-prd-init-skill   （Universal / Codex / Gemini 等）
#   ~/.claude/skills/loop-prd-init-skill   （Claude Code）
#
# 源（本工作区）：
#   <仓库根>/skills/loop-prd-init-skill
# ============================================================
set -euo pipefail

SKILL_NAME="loop-prd-init-skill"

# ---- 解析仓库根：以脚本所在目录为仓库根 ----
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$SCRIPT_DIR/skills/$SKILL_NAME"

# ---- 目标目录 ----
TARGETS=(
    "$HOME/.agents/skills"
    "$HOME/.claude/skills"
)

# ---- 颜色 ----
if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    BLUE='\033[0;34m'
    NC='\033[0m'
else
    RED=''; GREEN=''; YELLOW=''; BLUE=''; NC=''
fi

info()    { printf "${BLUE}[INFO]${NC} %s\n" "$1"; }
success() { printf "${GREEN}[OK]${NC}   %s\n" "$1"; }
warn()    { printf "${YELLOW}[WARN]${NC} %s\n" "$1"; }
error()   { printf "${RED}[ERR]${NC}  %s\n" "$1" >&2; }

# ---- 前置检查：源必须存在 ----
check_source() {
    if [ ! -d "$SRC" ]; then
        error "找不到源 skill：$SRC"
        error "请确认脚本位于 loop-engineering 仓库根目录下。"
        exit 1
    fi
    if [ ! -f "$SRC/SKILL.md" ]; then
        error "源 skill 缺少 SKILL.md：$SRC/SKILL.md"
        exit 1
    fi
}

# ---- 单个目录的安装动作（强制覆盖） ----
# 参数：$1 = 目标父目录（如 ~/.agents/skills）
install_to() {
    local parent="$1"
    local dest="$parent/$SKILL_NAME"

    if [ ! -d "$parent" ]; then
        mkdir -p "$parent"
        info "创建目录：$parent"
    fi

    # 先清掉旧目录（可能含 __pycache__ 等运行残留），再整体拷贝
    if [ -d "$dest" ]; then
        rm -rf "$dest"
    fi
    cp -R "$SRC" "$dest"

    # 清理运行期产生的 pycache（不应进安装目录）
    rm -rf "$dest/scripts/__pycache__" 2>/dev/null || true

    success "已安装 → $dest"
}

# ---- install：仅在缺失时装 ----
do_install() {
    info "install：仅在缺失时安装（已存在则跳过，用 update 强制覆盖）"
    local installed=0
    local skipped=0
    for parent in "${TARGETS[@]}"; do
        local dest="$parent/$SKILL_NAME"
        if [ -d "$dest" ]; then
            warn "已存在，跳过：$dest"
            skipped=$((skipped + 1))
        else
            install_to "$parent"
            installed=$((installed + 1))
        fi
    done
    echo ""
    info "本次新装 $installed 个，跳过 $skipped 个。"
    if [ "$skipped" -gt 0 ]; then
        echo -e "${YELLOW}如需强制覆盖，请运行：${NC}./skill-manage.sh update"
    fi
}

# ---- update：用工作区版本覆盖 ----
do_update() {
    info "update：用本工作区版本覆盖目标目录"
    # 顺便确认源有没有未清理的 pycache，提示一下（不阻塞）
    if [ -d "$SRC/scripts/__pycache__" ]; then
        warn "源目录含 __pycache__，安装时会自动剔除。"
    fi
    for parent in "${TARGETS[@]}"; do
        install_to "$parent"
    done
    echo ""
    success "更新完成（共 ${#TARGETS[@]} 个目录）。"
}

# ---- status：只读查看 ----
do_status() {
    info "源：$SRC"
    if [ -d "$SRC" ]; then
        success "源 skill 存在"
    else
        error "源 skill 不存在"
        return 1
    fi
    echo ""
    info "目标目录状态："
    for parent in "${TARGETS[@]}"; do
        local dest="$parent/$SKILL_NAME"
        if [ -d "$dest" ]; then
            # 取已安装 SKILL.md 的版本行（若有）
            local ver
            ver=$(grep -m1 'version:' "$dest/SKILL.md" 2>/dev/null | sed 's/^[[:space:]]*//' || true)
            printf "  ${GREEN}[已安装]${NC} %s  %s\n" "$dest" "${ver:+($ver)}"
        else
            printf "  ${YELLOW}[未安装]${NC} %s\n" "$dest"
        fi
    done
}

# ---- 用法 ----
usage() {
    cat <<EOF
用法：./skill-manage.sh <命令>

命令：
  install   仅在目标目录缺失时安装（已存在则跳过）
  update    用本工作区版本强制覆盖目标目录
  status    查看源与目标的安装状态（不做改动）

目标目录：
  ~/.agents/skills/$SKILL_NAME
  ~/.claude/skills/$SKILL_NAME

源（本工作区）：
  $SRC
EOF
}

# ---- 入口 ----
ACTION="${1:-}"
check_source

case "$ACTION" in
    install) do_install ;;
    update)  do_update ;;
    status)  do_status ;;
    ""|-h|--help|help) usage ;;
    *)
        error "未知命令：$ACTION"
        echo ""
        usage
        exit 2
        ;;
esac
