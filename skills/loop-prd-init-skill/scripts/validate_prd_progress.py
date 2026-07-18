#!/usr/bin/env python3
"""
validate_prd_progress.py — 校验 loop-engineering 的 PRD.md / progress.txt 格式。

复刻 ralph-once.sh / afk-ralph.sh 里的 grep 正则，确保初始化产出能被循环脚本
正确识别。非零退出码表示校验失败。

用法：
    python3 validate_prd_progress.py <目录>
    python3 validate_prd_progress.py --prd <PRD.md> --progress <progress.txt>

校验项（PRD.md）：
    - 文件存在且非空
    - 首行匹配 `^# PRD: .+`
    - 至少一个 Task 行匹配 `^### \\[ \\] Task \\d+：`
    - （场景二）「参考源文件」段下至少一条 `- \\`...\\`` 引用
    - 所有 Task 行的勾选框都是 `[ ]`（初始化不应有 `[x]`）

校验项（progress.txt）：
    - 文件存在且非空
    - 首行匹配 `^# Progress: .+`
    - 含「已完成：」段落标题（独占一行）
    - 含「进行中：」段落标题（独占一行）
    - 不含任何 `[x]`（初始化应为空白）

退出码：
    0  全部通过
    1  至少一项失败（详情打印到 stderr）
    2  参数错误
"""
from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass
from pathlib import Path

PRD_HEADER = re.compile(r"^# PRD: .+")
PROGRESS_HEADER = re.compile(r"^# Progress: .+")
TASK_TODO = re.compile(r"^### \[ \] Task \d+：")
TASK_ANY = re.compile(r"^### \[.\] Task \d+：")
TASK_DONE = re.compile(r"^### \[x\] Task \d+：", re.IGNORECASE)
REF_LINE = re.compile(r"^- `[^`]+`")
# 已完成 Task 条目：行首 `- [x]`（列表项勾选）。注意只匹配真正的条目，
# 不误伤注释行 `# 格式：[ ] = 待办, [x] = 已完成`（那是格式说明，合法）。
PROGRESS_DONE_ITEM = re.compile(r"^\s*-\s*\[x\]", re.IGNORECASE)


@dataclass
class CheckResult:
    name: str
    passed: bool
    detail: str = ""


def _read_lines(path: Path) -> list[str]:
    text = path.read_text(encoding="utf-8", errors="replace")
    return text.splitlines()


def validate_prd(path: Path) -> list[CheckResult]:
    results: list[CheckResult] = []
    if not path.exists():
        results.append(CheckResult("PRD.md 存在", False, f"找不到 {path}"))
        return results
    lines = _read_lines(path)
    results.append(CheckResult("PRD.md 存在且非空", bool(lines), ""))

    # 首行
    head_ok = bool(lines) and bool(PRD_HEADER.match(lines[0]))
    results.append(CheckResult("首行 `# PRD: <主题>`", head_ok,
                                f"实际首行：{lines[0]!r}" if lines else "文件为空"))

    # 至少一个 [ ] Task
    todo_tasks = [ln for ln in lines if TASK_TODO.match(ln)]
    results.append(CheckResult("至少一个 `### [ ] Task N：`",
                                len(todo_tasks) >= 1,
                                f"命中 {len(todo_tasks)} 个"))

    # 所有 Task 行的勾选框都是 [ ]（初始化不应有 [x]）
    done_tasks = [ln for ln in lines if TASK_DONE.match(ln)]
    results.append(CheckResult("无已勾选的 `[x]` Task",
                                len(done_tasks) == 0,
                                f"发现 {len(done_tasks)} 个已勾选：" + " | ".join(done_tasks[:3])))

    # 场景二：参考源文件段（仅当存在该段标题时强校验引用非空）
    has_ref_section = any(ln.strip() == "## 参考源文件" for ln in lines)
    if has_ref_section:
        # 找到「## 参考源文件」之后、下一个 ## 之前的范围
        ref_lines: list[str] = []
        in_section = False
        for ln in lines:
            if ln.strip() == "## 参考源文件":
                in_section = True
                continue
            if in_section:
                if ln.startswith("## "):
                    break
                ref_lines.append(ln)
        refs = [ln for ln in ref_lines if REF_LINE.match(ln)]
        results.append(CheckResult("参考源文件段至少一条引用",
                                    len(refs) >= 1,
                                    f"引用 {len(refs)} 条"))

    return results


def validate_progress(path: Path) -> list[CheckResult]:
    results: list[CheckResult] = []
    if not path.exists():
        results.append(CheckResult("progress.txt 存在", False, f"找不到 {path}"))
        return results
    lines = _read_lines(path)
    results.append(CheckResult("progress.txt 存在且非空", bool(lines), ""))

    head_ok = bool(lines) and bool(PROGRESS_HEADER.match(lines[0]))
    results.append(CheckResult("首行 `# Progress: <主题>`", head_ok,
                                f"实际首行：{lines[0]!r}" if lines else "文件为空"))

    has_done = any(ln.strip() == "已完成：" for ln in lines)
    results.append(CheckResult("含「已完成：」段落", has_done, ""))

    has_doing = any(ln.strip() == "进行中：" for ln in lines)
    results.append(CheckResult("含「进行中：」段落", has_doing, ""))

    # 不应预填已完成的 Task 条目（`- [x] ...`）。
    # 注意：注释行 `# 格式：... [x] = 已完成` 是合法格式说明，不算违规。
    done_items = [ln for ln in lines if PROGRESS_DONE_ITEM.match(ln)]
    results.append(CheckResult("无预填的 `- [x]` 已完成条目",
                                len(done_items) == 0,
                                f"发现 {len(done_items)} 条：" + " | ".join(done_items[:3])))

    return results


def _resolve_paths(args: argparse.Namespace) -> tuple[Path, Path]:
    """产出固定在 <目录>/PRD.md 与 <目录>/progress.txt（与 ralph-once.sh 一致）。"""
    if args.prd and args.progress:
        return Path(args.prd).expanduser().resolve(), Path(args.progress).expanduser().resolve()
    target = Path(args.target).expanduser().resolve()
    return target / "PRD.md", target / "progress.txt"


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="校验 PRD.md / progress.txt 格式")
    parser.add_argument("target", nargs="?", help="目标目录（产出在其下的 PRD.md / progress.txt）")
    parser.add_argument("--prd", help="直接指定 PRD.md 路径")
    parser.add_argument("--progress", help="直接指定 progress.txt 路径")
    args = parser.parse_args(argv)

    if not args.target and not (args.prd and args.progress):
        parser.error("请提供目标目录，或同时提供 --prd 与 --progress")

    prd_path, progress_path = _resolve_paths(args)

    all_results = [
        ("PRD.md", validate_prd(prd_path)),
        ("progress.txt", validate_progress(progress_path)),
    ]

    failed = 0
    for label, results in all_results:
        print(f"\n=== {label} ({prd_path if label == 'PRD.md' else progress_path}) ===")
        for r in results:
            mark = "✅" if r.passed else "❌"
            line = f"  {mark} {r.name}"
            if r.detail:
                line += f"  — {r.detail}"
            print(line)
            if not r.passed:
                failed += 1

    print()
    if failed == 0:
        print("✅ 全部校验通过，循环脚本可识别。")
        return 0
    print(f"❌ {failed} 项校验失败，请按上述提示修正后重试。", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
