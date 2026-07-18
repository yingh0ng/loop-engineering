#!/usr/bin/env python3
"""
run_pipeline.py — loop-runner-skill 的单一编排入口。

把 skill 的两个脚本串成一条命令：

    1. show_progress.py  — 展示当前进度（步骤 0）
    2. validate_run.py   — 校验 PRD/progress 格式完整性（每轮或最终）

典型用法：
    python3 scripts/run_pipeline.py <目录>              # 展示进度 + 校验
    python3 scripts/run_pipeline.py <目录> --progress   # 只展示进度
    python3 scripts/run_pipeline.py <目录> --validate   # 只校验

退出码沿用 validate_run（失败时非零）；show_progress 永远 0。
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent


def _run(cmd: list[str]) -> int:
    print(f"\n$ {' '.join(cmd)}")
    return subprocess.call(cmd)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="loop-runner-skill 编排：show_progress → validate")
    parser.add_argument("target", help="目标目录或 PRD.md 路径")
    only = parser.add_mutually_exclusive_group()
    only.add_argument("--progress", action="store_true", help="只展示进度")
    only.add_argument("--validate", action="store_true", help="只校验格式")
    args = parser.parse_args(argv)

    rc = 0
    if not args.validate:
        rc = _run([sys.executable, str(SCRIPT_DIR / "show_progress.py"), args.target])
        # show_progress 0/1；1 表示文件缺失，属于硬错
        if rc != 0:
            return rc

    if not args.progress:
        rc = _run([sys.executable, str(SCRIPT_DIR / "validate_run.py"), args.target])
        if rc != 0:
            return rc

    print("\n✅ pipeline 完成。" if rc == 0 else "\n❌ pipeline 失败，见上方详情。")
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
