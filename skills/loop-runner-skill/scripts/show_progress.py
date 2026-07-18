#!/usr/bin/env python3
"""
show_progress.py — 读取 PRD.md / progress.txt，展示当前循环进度。

供 loop-runner-skill 在步骤 0（读取并展示进度）使用，也供用户单独查询。
不修改任何文件——纯只读。

用法：
    python3 show_progress.py <目录>
    python3 show_progress.py <目录>/PRD.md            # 直接指 PRD
    python3 show_progress.py <目录> --json             # 机器可读

输出：
    - 已完成 / 未完成 / 总计 数量
    - 下一个待办 Task（第一个 [ ]）
    - 未完成列表

退出码：
    0  正常（即使 0 个 Task 也是 0）
    1  目录/文件不存在
    2  参数错误
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import asdict, dataclass
from pathlib import Path

TASK_ANY = re.compile(r"^### \[.\] Task (\d+)：(.+)$")
TASK_TODO = re.compile(r"^### \[ \] Task (\d+)：(.+)$")
# 完成态只认小写 [x]；[X]（大写）属非法，不当作已完成
TASK_DONE = re.compile(r"^### \[x\] Task (\d+)：(.+)$")
# 看起来像 Task 但不合法（[X] 大写、缺空格、英文冒号等）——单独提示
TASK_LIKE = re.compile(r"^### \[.\]\s*Task")


@dataclass
class Task:
    num: int
    title: str
    done: bool


@dataclass
class Progress:
    total: int
    done: int
    todo: int
    tasks: list[Task]
    next_todo: Task | None
    malformed: list[str]  # 看起来像 Task 但格式不合法的行


def parse_prd(prd_path: Path) -> Progress:
    """从 PRD.md 解析任务列表。只统计格式合法的 Task；非法行单独收集。"""
    lines = prd_path.read_text(encoding="utf-8", errors="replace").splitlines()
    tasks: list[Task] = []
    malformed: list[str] = []
    for ln in lines:
        # 合法的 todo / done 行才计入 tasks
        m_todo = TASK_TODO.match(ln)
        m_done = TASK_DONE.match(ln)
        if m_todo or m_done:
            m = m_todo or m_done
            tasks.append(Task(num=int(m.group(1)), title=m.group(2).strip(),
                              done=bool(m_done)))
        elif TASK_LIKE.match(ln):
            # 看起来像 Task 但格式不对（[X] 大写、缺空格、英文冒号等）
            malformed.append(ln)

    done_tasks = [t for t in tasks if t.done]
    todo_tasks = [t for t in tasks if not t.done]
    # 「下一个」= 文档顺序里第一个未完成
    next_todo = todo_tasks[0] if todo_tasks else None
    return Progress(
        total=len(tasks),
        done=len(done_tasks),
        todo=len(todo_tasks),
        tasks=tasks,
        next_todo=next_todo,
        malformed=malformed,
    )


def _resolve_prd(arg: str) -> Path:
    p = Path(arg).expanduser().resolve()
    if p.is_file():
        return p
    if p.is_dir():
        return p / "PRD.md"
    raise FileNotFoundError(f"找不到 PRD：{p}（既不是文件也不是目录）")


def _color(code: str, s: str) -> str:
    if not sys.stdout.isatty():
        return s
    return f"\033[{code}m{s}\033[0m"


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="展示 PRD / progress 当前进度")
    parser.add_argument("target", help="目标目录，或直接指 PRD.md 路径")
    parser.add_argument("--json", dest="as_json", action="store_true", help="输出 JSON")
    args = parser.parse_args(argv)

    try:
        prd_path = _resolve_prd(args.target)
    except FileNotFoundError as exc:
        print(f"错误：{exc}", file=sys.stderr)
        return 1
    if not prd_path.is_file():
        print(f"错误：找不到 {prd_path}", file=sys.stderr)
        return 1

    progress = parse_prd(prd_path)

    if args.as_json:
        print(json.dumps(asdict(progress), ensure_ascii=False, indent=2))
        return 0

    # 人类可读输出
    print()
    print(f"📊 当前进度（{prd_path.parent}）")
    print(f"   来源：{prd_path}")
    print(
        f"   已完成：{_color('32', str(progress.done))}    "
        f"未完成：{_color('33', str(progress.todo))}    "
        f"总计：{progress.total}"
    )
    print()

    if progress.malformed:
        print(_color("31", f"⚠️  发现 {len(progress.malformed)} 行像 Task 但格式不合法（将被忽略）："))
        for ln in progress.malformed[:5]:
            print(f"     {ln}")
        print()

    if progress.total == 0:
        print(_color("31", "⚠️  PRD 里没找到合法 Task（格式应为 ### [ ] Task N：描述）"))
        if progress.malformed:
            print(_color("31", f"   但发现 {len(progress.malformed)} 行看起来像 Task 却格式不对："))
            for ln in progress.malformed[:5]:
                print(f"     {ln}")
        print()
        return 0

    if progress.next_todo is None:
        print(_color("32", "🎉 全部完成！没有未完成 Task。"))
        print()
        return 0

    print(f"👉 下一个待办：{_color('33', f'Task {progress.next_todo.num}：{progress.next_todo.title}')}")
    print()

    todo_tasks = [t for t in progress.tasks if not t.done]
    if len(todo_tasks) > 1:
        print("未完成列表：")
        for t in todo_tasks:
            print(f"  - Task {t.num}：{t.title}")
        print()

    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
