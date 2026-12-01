#!/usr/bin/env python3
"""tools/stamp_logs.py — 给 out/logs 全量补 stamp 清单（manifest v2）。

背景
----
compare_golden 比对前强制校验日志 provenance（33 §7.5 ②）：_manifest.json 必须是 v2
盖章格式（version=2 + collected_commit + collected_at + sha256 + scenes），
collected_commit 必须等于当前 HEAD，sha256 必须与全部 .log 内容一致。
五步采集顺序（docs/tools.md §2.4）里 stamp 是提交基线之后的最后一步：

    1. 跑场景采集日志（manifest v1 清单）
    2. compare_golden --write [--accept-*] 重建基线
    3. 基线单独提交（干净树）
    4. 本脚本盖章 out/logs → manifest v2
    5. compare_golden 校验清单

因此本脚本允许把 v1 清单升级成 v2（采集流程中途就是 v1）；v2 直接重盖（刷新
collected_at / sha256）。脏树（有 tracked 未提交改动）一律拒盖 exit 2——此时盖出的
collected_commit==HEAD 但源码已变，日志立即不可信（33 §7.5 ④）。

校验
----
盖前逐项硬校验：manifest 可解析、清单与 .log 双向覆盖、每条 .log 含 ### stdout /
### stderr 分隔。任一不过 exit 2。旧无 stamp 的日志（v1 清单）因此可被识别，并被
compare_golden 的 fail-closed 拒绝。

用法
----
    py -3.12 tools/stamp_logs.py                 # 默认 out/logs
    py -3.12 tools/stamp_logs.py --logs <dir>    # 指定日志目录

退出码: 0 = 已盖章; 2 = 参数/环境错误（脏树、清单不完整、manifest 损坏）。
"""
from __future__ import annotations

import argparse
import datetime
import json
import subprocess
import sys
from pathlib import Path

from compare_golden import (
    EXIT_ARGS,
    EXIT_OK,
    compute_logs_sha256,
    manifest_scenes,
    scene_from_log,
)

REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_LOGS = Path("out/logs")


def _git(root: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["git", *args], cwd=root, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )


def dirty_tracked_paths(root: Path) -> list[str]:
    """git status --porcelain -uall -z 里非「??」的条目（tracked 改动）；untracked 不算脏。"""
    proc = _git(root, "status", "--porcelain", "-uall", "-z")
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.strip() or "git status 失败")
    paths: list[str] = []
    for field in proc.stdout.split("\0"):
        if not field:
            continue
        status = field[:2]
        path = field[3:]
        if path and status.strip() and not status.startswith("??"):
            paths.append(path)
    return sorted(set(paths))


def main() -> int:
    parser = argparse.ArgumentParser(description="给 out/logs 全量补 stamp 清单（manifest v2）")
    parser.add_argument("--logs", type=Path, default=DEFAULT_LOGS, help="日志目录（默认 out/logs）")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="仓库根（默认脚本上两级）")
    args = parser.parse_args()

    logs = args.logs
    root = args.root
    if not logs.is_dir():
        print(f"[stamp_logs] 拒绝盖章：日志目录不存在：{logs}", file=sys.stderr)
        return EXIT_ARGS
    manifest_path = logs / "_manifest.json"
    if not manifest_path.is_file():
        print(f"[stamp_logs] 拒绝盖章：缺少 {manifest_path}", file=sys.stderr)
        return EXIT_ARGS
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        print(f"[stamp_logs] 拒绝盖章：{manifest_path} 不是合法 JSON：{exc}", file=sys.stderr)
        return EXIT_ARGS
    items = manifest_scenes(manifest)
    if not items:
        print(f"[stamp_logs] 拒绝盖章：{manifest_path} 缺 scenes 清单", file=sys.stderr)
        return EXIT_ARGS
    was_v2 = isinstance(manifest, dict) and manifest.get("version") == 2

    # 清单 ↔ .log 双向覆盖 + 每条 .log 分隔完整。
    listed: dict[str, dict] = {}
    problems: list[str] = []
    for item in items:
        scene = str(item.get("scene", ""))
        if scene:
            listed[scene] = item
    logs_by_scene = {scene_from_log(log): log for log in sorted(logs.glob("*.log"))}
    missing = sorted(set(listed) - set(logs_by_scene))
    if missing:
        problems.append(f"manifest 登记但缺日志：{missing[0]}（共 {len(missing)} 个）")
    unregistered = sorted(set(logs_by_scene) - set(listed))
    if unregistered:
        problems.append(f"有日志未登记到 manifest：{unregistered[0]}（共 {len(unregistered)} 个）")
    for scene, log in sorted(logs_by_scene.items()):
        text = log.read_text(encoding="utf-8", errors="replace")
        if "### stdout" not in text or "### stderr" not in text:
            problems.append(f"{log.name} 缺少 ### stdout / ### stderr 分隔")
    if problems:
        for problem in problems:
            print(f"[stamp_logs] 拒绝盖章：{problem}", file=sys.stderr)
        return EXIT_ARGS

    # 脏树拒盖：有任何 tracked 未提交改动，stamp 出的 collected_commit 立即失真。
    try:
        tracked_dirty = dirty_tracked_paths(root)
    except RuntimeError as exc:
        print(f"[stamp_logs] 拒绝盖章：{exc}", file=sys.stderr)
        return EXIT_ARGS
    if tracked_dirty:
        print(
            f"[stamp_logs] 拒绝盖章：工作树有未提交的 tracked 改动：{tracked_dirty[0]}"
            f"（共 {len(tracked_dirty)} 个）",
            file=sys.stderr,
        )
        print("[stamp_logs] 请先提交，再在干净树上盖章（docs/tools.md §2.4 五步顺序）", file=sys.stderr)
        return EXIT_ARGS

    head = _git(root, "rev-parse", "HEAD")
    if head.returncode != 0:
        print(f"[stamp_logs] 拒绝盖章：git rev-parse HEAD 失败：{head.stderr.strip()}", file=sys.stderr)
        return EXIT_ARGS
    collected_commit = head.stdout.strip()

    sha256 = compute_logs_sha256(logs)
    stamped = {
        "version": 2,
        "collected_commit": collected_commit,
        "collected_at": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
        "sha256": sha256,
        "scenes": [
            {
                "scene": scene,
                "exit_code": int(listed[scene].get("exit_code", 0)),
                "log": logs_by_scene[scene].name,
            }
            for scene in sorted(listed)
        ],
    }
    manifest_path.write_text(json.dumps(stamped, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    action = "重新盖章（v2）" if was_v2 else "v1 升级为 v2"
    print(
        f"[stamp_logs] {action} {manifest_path}：{len(stamped['scenes'])} 个场景；"
        f"collected_commit={collected_commit} collected_at={stamped['collected_at']} "
        f"sha256={sha256[:16]}…"
    )
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
