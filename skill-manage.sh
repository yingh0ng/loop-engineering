#!/bin/bash
# ============================================================
# skill-manage.sh — 本仓库所有 skill 的安装与更新
#
# 自动管理 skills/ 目录下的每一个 skill（目前含 loop-prd-init-skill、
# loop-runner-skill）。
#
# 用法：
#   ./skill-manage.sh install   # 仅在缺失时安装到两个目标目录
#   ./skill-manage.sh update    # 强制用本工作区版本覆盖两个目标目录
#   ./skill-manage.sh status    # 只查看当前安装状态，不做改动
#   ./skill-manage.sh status <skill名>   # 只看指定 skill
#
# 目标目录（与 ralph-once.sh / afk-ralph.sh 可发现的路径一致）：
#   ~/.agents/skills/<skill>   （Universal / Codex / Gemini 等）
#   ~/.claude/skills/<skill>   （Claude Code）
#
# 源（本工作区）：
#   <仓库根>/skills/<skill>
# ============================================================
set -euo pipefail

# ---- 解析仓库根：以脚本所在目录为仓库根 ----
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="$SCRIPT_DIR/skills"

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

# ---- 列出 skills/ 下所有 skill 名（目录名）----
list_skills() {
    local filter="${1:-}"
    if [ -n "$filter" ]; then
        # 只看指定的那个
        if [ -d "$SKILLS_DIR/$filter" ]; then
            echo "$filter"
        fi
        return
    fi
    local d
    for d in "$SKILLS_DIR"/*/; do
        [ -d "$d" ] || continue
        [ -f "$d/SKILL.md" ] || continue
        basename "$d"
    done
}

# ---- 单个 skill 的安装动作（强制覆盖） ----
# 参数：$1 = skill 名，$2 = 目标父目录（如 ~/.agents/skills）
install_to() {
    local skill="$1"
    local parent="$2"
    local src="$SKILLS_DIR/$skill"
    local dest="$parent/$skill"

    if [ ! -d "$parent" ]; then
        mkdir -p "$parent"
        info "创建目录：$parent"
    fi

    # 先清掉旧目录（可能含 __pycache__ 等运行残留），再整体拷贝
    if [ -d "$dest" ]; then
        rm -rf "$dest"
    fi
    cp -R "$src" "$dest"

    # 清理运行期产生的 pycache（不应进安装目录）
    rm -rf "$dest/scripts/__pycache__" 2>/dev/null || true

    success "已安装 → $dest"
}

# ---- install：仅在缺失时装 ----
do_install() {
    local skills filter="${1:-}"
    skills=$(list_skills "$filter")
    if [ -z "$skills" ]; then
        error "没找到可处理的 skill（在 $SKILLS_DIR 下）"
        [ -n "$filter" ] && error "指定的 skill「$filter」不存在"
        return 1
    fi
    info "install：仅在缺失时安装（已存在则跳过，用 update 强制覆盖）"
    local installed=0 skipped=0
    for skill in $skills; do
        for parent in "${TARGETS[@]}"; do
            local dest="$parent/$skill"
            if [ -d "$dest" ]; then
                warn "已存在，跳过：$dest"
                skipped=$((skipped + 1))
            else
                install_to "$skill" "$parent"
                installed=$((installed + 1))
            fi
        done
    done
    echo ""
    info "本次新装 $installed 个，跳过 $skipped 个。"
    if [ "$skipped" -gt 0 ]; then
        echo -e "${YELLOW}如需强制覆盖，请运行：${NC}./skill-manage.sh update${filter:+ $filter}"
    fi
}

# ---- update：用工作区版本覆盖 ----
do_update() {
    local skills filter="${1:-}"
    skills=$(list_skills "$filter")
    if [ -z "$skills" ]; then
        error "没找到可处理的 skill"
        return 1
    fi
    info "update：用本工作区版本覆盖目标目录"
    local count=0
    for skill in $skills; do
        # 顺便提示源有没有未清理的 pycache
        if [ -d "$SKILLS_DIR/$skill/scripts/__pycache__" ]; then
            warn "$skill 源目录含 __pycache__，安装时会自动剔除。"
        fi
        for parent in "${TARGETS[@]}"; do
            install_to "$skill" "$parent"
            count=$((count + 1))
        done
    done
    echo ""
    success "更新完成（共 $count 个 skill 目录）。"
}

# ---- status：只读查看 ----
do_status() {
    local skills filter="${1:-}"
    skills=$(list_skills "$filter")
    if [ -z "$skills" ]; then
        error "没找到可处理的 skill"
        return 1
    fi
    for skill in $skills; do
        local src="$SKILLS_DIR/$skill"
        echo ""
        info "skill：$skill"
        if [ -d "$src" ]; then
            success "  源存在：$src"
        else
            error "  源不存在：$src"
            continue
        fi
        for parent in "${TARGETS[@]}"; do
            local dest="$parent/$skill"
            if [ -d "$dest" ]; then
                local ver
                ver=$(grep -m1 'version:' "$dest/SKILL.md" 2>/dev/null | sed 's/^[[:space:]]*//' || true)
                printf "  ${GREEN}[已安装]${NC} %s  %s\n" "$dest" "${ver:+($ver)}"
            else
                printf "  ${YELLOW}[未安装]${NC} %s\n" "$dest"
            fi
        done
    done
}

# ---- 用法 ----
usage() {
    cat <<EOF
用法：./skill-manage.sh <命令> [skill名]

命令：
  install [name]   仅在目标目录缺失时安装（已存在则跳过）；不指定 name 则处理全部
  update  [name]   用本工作区版本强制覆盖目标目录；不指定 name 则处理全部
  status  [name]   查看安装状态；不指定 name 则查看全部

目标目录：
  ~/.agents/skills/<skill>
  ~/.claude/skills/<skill>

源（本工作区）：
  $SKILLS_DIR/<skill>
EOF
}

# ---- 入口 ----
ACTION="${1:-}"
SKILL_FILTER="${2:-}"

case "$ACTION" in
    install) do_install "$SKILL_FILTER" ;;
    update)  do_update "$SKILL_FILTER" ;;
    status)  do_status "$SKILL_FILTER" ;;
    ""|-h|--help|help) usage ;;
    *)
        error "未知命令：$ACTION"
        echo ""
        usage
        exit 2
        ;;
esac
