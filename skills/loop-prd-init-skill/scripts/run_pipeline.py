#!/usr/bin/env python3
"""
run_pipeline.py — loop-prd-init-skill 的单一编排入口。

把 skill 的两个脚本步骤串成一条命令，让 agent 不必从散文里拼顺序：

    1. scan_sources.py   — 扫描目标目录下的 plan/design 源文件（场景二）
    2. validate_prd_progress.py — 校验初始化产出的 PRD.md / progress.txt

典型用法：
    # 生成前：先看目录里有什么源文件
    python3 scripts/run_pipeline.py <目标目录> --scan-only

    # 生成后：校验产出
    python3 scripts/run_pipeline.py <目标目录> --validate-only

    # 两步都跑（scan 看一眼，validate 校验已有产出）
    python3 scripts/run_pipeline.py <目标目录>

退出码沿用各子步骤：scan 永远返回 0（0 个文件也算正常）；
validate 失败时本脚本以非零退出。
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
    parser = argparse.ArgumentParser(
        description="loop-prd-init-skill 编排入口：scan → validate"
    )
    parser.add_argument("target", help="目标目录")
    scan_only = parser.add_mutually_exclusive_group()
    scan_only.add_argument("--scan-only", action="store_true",
                           help="只跑源文件扫描，不校验产出")
    scan_only.add_argument("--validate-only", action="store_true",
                           help="只校验产出，不扫描源文件")
    args = parser.parse_args(argv)

    target = args.target
    rc = 0

    if not args.validate_only:
        rc = _run([sys.executable, str(SCRIPT_DIR / "scan_sources.py"), target, "--summary"])
        # scan 返回 0/1；1 表示目录不存在，属于硬错
        if rc != 0:
            return rc

    if not args.scan_only:
        rc = _run([sys.executable, str(SCRIPT_DIR / "validate_prd_progress.py"), target])
        if rc != 0:
            return rc

    print("\n✅ pipeline 完成。" if rc == 0 else "\n❌ pipeline 失败，见上方详情。")
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
