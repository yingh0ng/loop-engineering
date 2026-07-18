#!/usr/bin/env python3
"""
scan_sources.py — 扫描目标目录下的 plan/design 类源文件。

供 loop-prd-init-skill 的场景二使用。输出按优先级排序的源文件相对路径列表，
以及一个简短的内容摘要（首屏非空行），帮助 agent 决定如何生成 Task。

用法：
    python3 scan_sources.py <目标目录>
    python3 scan_sources.py <目标目录> --summary   # 同时打印每个文件首屏摘要
    python3 scan_sources.py <目标目录> --json       # 机器可读输出

退出码：
    0  正常（可能扫到 0 个文件）
    1  目录不存在
    2  参数错误
"""
from __future__ import annotations

import argparse
import json
import sys
from dataclasses import asdict, dataclass
from pathlib import Path

# 优先级数字越小越优先。P0~P4，见 references/scan-rules.md
GLOB_PATTERNS: list[tuple[int, str]] = [
    (0, "PRD.md"),
    (1, "**/plan*.md"),
    (1, "**/PLAN*.md"),
    (1, "**/design*.md"),
    (1, "**/DESIGN*.md"),
    (1, "**/spec*.md"),
    (1, "**/SPEC*.md"),
    (1, "**/*.prd"),
    (2, "docs/plans/**/*.md"),
    (2, "docs/design/**/*.md"),
    (2, "docs/spec/**/*.md"),
    (2, "docs/discuss/**/*.md"),
    (3, "**/requirements*.md"),
    (4, "README.md"),
]

# 永远跳过的目录
SKIP_DIRS = {
    "node_modules",
    "target",
    "build",
    "dist",
    ".git",
    ".idea",
    ".vscode",
    "__pycache__",
    ".gradle",
    "out",
    "bin",
}


@dataclass
class SourceFile:
    path: str          # 相对目标目录的路径
    priority: int      # 0 最优先
    size: int          # 字节数
    first_lines: str   # 前若干非空行摘要（仅 --summary 时填充）


def _should_skip(path: Path, base: Path) -> bool:
    """路径任意一段命中 SKIP_DIRS 就跳过。"""
    try:
        rel = path.relative_to(base)
    except ValueError:
        return True
    return any(part in SKIP_DIRS for part in rel.parts)


def _read_first_lines(path: Path, max_lines: int = 5, max_chars: int = 200) -> str:
    """读取前若干非空行，拼成一段摘要。读不到返回空串。"""
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""
    collected: list[str] = []
    total = 0
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped:
            continue
        if total + len(stripped) > max_chars:
            break
        collected.append(stripped)
        total += len(stripped)
        if len(collected) >= max_lines:
            break
    return " / ".join(collected)


def scan(target: Path, with_summary: bool) -> list[SourceFile]:
    """扫描目标目录，返回按优先级、再按路径排序的源文件列表。"""
    if not target.exists() or not target.is_dir():
        raise FileNotFoundError(f"目标目录不存在或不是目录：{target}")

    found: dict[Path, int] = {}  # path -> best(最小) priority
    for priority, pattern in GLOB_PATTERNS:
        for hit in target.glob(pattern):
            if not hit.is_file():
                continue
            if _should_skip(hit, target):
                continue
            # 取相对 target 的路径，规范化去 ./ 前缀
            rel = hit.resolve().relative_to(target.resolve())
            key = target / rel
            prev = found.get(key)
            if prev is None or priority < prev:
                found[key] = priority

    results: list[SourceFile] = []
    for path, priority in found.items():
        try:
            size = path.stat().st_size
        except OSError:
            size = 0
        first_lines = _read_first_lines(path) if with_summary else ""
        rel_str = str(path.relative_to(target))
        results.append(
            SourceFile(
                path=rel_str,
                priority=priority,
                size=size,
                first_lines=first_lines,
            )
        )

    # 优先级升序，再按路径字典序
    results.sort(key=lambda s: (s.priority, s.path))
    return results


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        description="扫描目标目录下的 plan/design 源文件（场景二）"
    )
    parser.add_argument("target", help="目标目录（绝对或相对路径）")
    parser.add_argument(
        "--summary",
        action="store_true",
        help="同时打印每个文件的前几行摘要",
    )
    parser.add_argument(
        "--json",
        dest="as_json",
        action="store_true",
        help="输出 JSON（机器可读）",
    )
    args = parser.parse_args(argv)

    target = Path(args.target).expanduser().resolve()
    if not target.exists():
        print(f"错误：目录不存在：{target}", file=sys.stderr)
        return 1
    if not target.is_dir():
        print(f"错误：不是目录：{target}", file=sys.stderr)
        return 1

    try:
        results = scan(target, with_summary=args.summary)
    except FileNotFoundError as exc:
        print(f"错误：{exc}", file=sys.stderr)
        return 1

    if args.as_json:
        print(json.dumps([asdict(r) for r in results], ensure_ascii=False, indent=2))
        return 0

    if not results:
        print(f"在 {target} 下未找到 plan/design 类文件。")
        print("提示：请在 docs/plans/ 或 docs/design/ 放入规格文件，或改用场景一（文字描述）。")
        return 0

    priority_label = {0: "P0", 1: "P1", 2: "P2", 3: "P3", 4: "P4"}
    print(f"在 {target} 下找到 {len(results)} 个候选源文件：\n")
    for r in results:
        label = priority_label.get(r.priority, f"P{r.priority}")
        line = f"  [{label}] {r.path}  ({r.size} B)"
        if args.summary and r.first_lines:
            line += f"\n        → {r.first_lines}"
        print(line)

    # P0 提醒：已有 PRD.md
    p0 = [r for r in results if r.priority == 0]
    if p0:
        print("\n⚠️ 检测到已存在的 PRD.md，覆盖前请先备份并征得用户确认。")

    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
