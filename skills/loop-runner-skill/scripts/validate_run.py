#!/usr/bin/env python3
"""
validate_run.py — 校验 loop-runner 每轮提交后 PRD/progress 的格式完整性。

复刻 ralph-once.sh / afk-ralph.sh 的 grep 正则，确保 loop-runner 的修改
没破坏循环脚本的可识别性。建议每轮 git commit 前跑一次。

用法：
    python3 validate_run.py <目录>
    python3 validate_run.py <目录>/PRD.md            # 直接指 PRD

校验项：
    PRD.md：
      - 至少一个 Task 行（### [.] Task N：…）
      - 所有 Task 行格式合法（[ ] 或 [x]，中文全角冒号）
      - Task 编号无重复
    progress.txt（若存在）：
      - 含「已完成：」「进行中：」两段
      - 「已完成」段每条格式合法（- [x] Task N：…）

退出码：
    0  全部通过
    1  至少一项失败
    2  参数错误
"""
from __future__ import annotations

import argparse
import re
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path

# 合法 Task 行：### [ ] 或 ### [x]，Task + 数字 + 中文全角冒号 + 描述
# 注意：勾选符号只认小写 x；[X]（大写）、[y]、[] 都非法
TASK_VALID = re.compile(r"^### \[[ x]\] Task \d+：.+")
TASK_TODO = re.compile(r"^### \[ \] Task (\d+)：(.+)$")
TASK_DONE = re.compile(r"^### \[x\] Task (\d+)：(.+)$")
# 宽松识别"看起来像 Task 行"（含 [X]、[y] 等非法变体），用于报错定位
TASK_LIKE = re.compile(r"^### \[.\]\s*Task")
PROGRESS_ITEM = re.compile(r"^\s*-\s*\[x\]\s*Task\s*\d+：", re.IGNORECASE)


@dataclass
class Check:
    name: str
    passed: bool
    detail: str = ""


def _read_lines(path: Path) -> list[str]:
    if not path.is_file():
        return []
    return path.read_text(encoding="utf-8", errors="replace").splitlines()


def validate_prd(prd_path: Path) -> list[Check]:
    results: list[Check] = []
    if not prd_path.is_file():
        results.append(Check("PRD.md 存在", False, f"找不到 {prd_path}"))
        return results
    lines = _read_lines(prd_path)

    # 「至少一个 Task 行」以*合法* Task 行为准——[X]/[y] 等非法变体不算
    valid_tasks = [ln for ln in lines if TASK_VALID.match(ln)]
    results.append(Check("至少一个合法 Task 行", len(valid_tasks) >= 1,
                          f"找到 {len(valid_tasks)} 个合法"))

    # 格式合法性：看起来像 Task 但不合法的行（[X] 大写、缺空格、英文冒号等）
    bad = [ln for ln in lines
           if TASK_LIKE.match(ln) and not TASK_VALID.match(ln)]
    results.append(Check("Task 行格式合法（[ ] 或 [x] + 全角冒号）",
                          len(bad) == 0,
                          f"{len(bad)} 行不合法：" + " | ".join(bad[:3]) if bad else ""))

    # 编号无重复（只统计合法行）
    nums = []
    for ln in valid_tasks:
        m = TASK_TODO.match(ln) or TASK_DONE.match(ln)
        if m:
            nums.append(m.group(1))
    dupes = [n for n, c in Counter(nums).items() if c > 1]
    results.append(Check("Task 编号无重复", len(dupes) == 0,
                          f"重复编号：{dupes}" if dupes else ""))

    return results


def validate_progress(progress_path: Path) -> list[Check]:
    results: list[Check] = []
    if not progress_path.is_file():
        # progress 可选，缺失不报错（PRD 才是真相）
        return results
    lines = _read_lines(progress_path)

    has_done = any(ln.strip() == "已完成：" for ln in lines)
    results.append(Check("progress 含「已完成：」段", has_done, ""))

    has_doing = any(ln.strip() == "进行中：" for ln in lines)
    results.append(Check("progress 含「进行中：」段", has_doing, ""))

    # 「已完成」段的条目格式
    done_items: list[str] = []
    in_section = False
    for ln in lines:
        if ln.strip() == "已完成：":
            in_section = True
            continue
        if in_section:
            if ln.strip().endswith("：") and ln.strip() != "（尚无）":
                # 进入下一个段落标题
                break
            if ln.strip() == "（尚无）":
                continue
            if ln.strip().startswith("- "):
                done_items.append(ln)
    bad_items = [it for it in done_items if not PROGRESS_ITEM.match(it)]
    results.append(Check("「已完成」条目格式合法（- [x] Task N：…）",
                          len(bad_items) == 0,
                          f"{len(bad_items)} 条不合法：" + " | ".join(bad_items[:3]) if bad_items else ""))

    return results


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="校验 loop-runner 产出的格式完整性")
    parser.add_argument("target", help="目标目录或 PRD.md 路径")
    args = parser.parse_args(argv)

    p = Path(args.target).expanduser().resolve()
    if p.is_dir():
        prd_path = p / "PRD.md"
        progress_path = p / "progress.txt"
    else:
        prd_path = p
        progress_path = p.parent / "progress.txt"

    all_checks = [
        ("PRD.md", validate_prd(prd_path)),
        ("progress.txt", validate_progress(progress_path)),
    ]

    failed = 0
    for label, checks in all_checks:
        if not checks:
            continue
        print(f"\n=== {label} ===")
        for c in checks:
            mark = "✅" if c.passed else "❌"
            line = f"  {mark} {c.name}"
            if c.detail:
                line += f"  — {c.detail}"
            print(line)
            if not c.passed:
                failed += 1

    print()
    if failed == 0:
        print("✅ 全部通过，循环脚本可识别。")
        return 0
    print(f"❌ {failed} 项失败，请修正后再提交。", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
