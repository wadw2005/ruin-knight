#!/usr/bin/env python3
"""场景日志 golden 基准比对（ruin-knight）。

用途
----
修 BUG 前后，用同一批场景的日志逐项比对「数值有没有被改坏」，把
「我觉得没改坏」换成机器判定。基线是 tests/golden/scene_metrics.json。

工作方式
--------
日志由 godot_run_headless 采集（见 docs/tools.md 的采集流程），每个场景一个
文件，放在 out/logs/<scene>.log，另加 out/logs/_manifest.json 记录退出码。

本脚本**不启动 Godot**（用 shell 启动 Godot 会被文件沙箱拦掉 user:// 写入，
见 docs/bugs.md 第 0 节），只解析已有日志：

    py -3.12 tools/compare_golden.py --write        # 用当前 out/logs 建基线
    py -3.12 tools/compare_golden.py               # 与基线比对
    py -3.12 tools/compare_golden.py --logs <dir> --baseline <file>

指标提取规则（自动，不写死清单）
------------------------------
1. 跳过噪声行：[perf] t= 逐秒采样、[debug] fps=、含 t_ms= 的行；
2. 跳过噪声键：fps / fps_min / fps_max / fps_avg / wall_avg / samples / t；
3. 每行的行标识 = 模块标签 + 行内第一个非数值 key=value（如 [test] name=S01、
   [anim] layer=player/body、[data] prop i=5），指标键 = 模块|标识|key；
4. 同一指标在日志里出现多次且取值不同 → 判为「变量」，只统计不比对；
5. 只比对数字（整数 / 小数 / 负号 / 科学计数法），其余值不参与。

退出码: 0 = 与基线一致; 1 = 有差异; 2 = 参数或环境错误（缺日志/缺基线）。
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

EXIT_OK = 0
EXIT_DIFF = 1
EXIT_ARGS = 2

DEFAULT_LOGS = Path("out/logs")
DEFAULT_BASELINE = Path("tests/golden/scene_metrics.json")

NOISE_LINE = re.compile(r"\[perf\] t=|\[debug\] fps=|t_ms=")
NOISE_KEYS = {"fps", "fps_min", "fps_max", "fps_avg", "wall_avg", "samples", "t"}
NUM = re.compile(r"^-?\d+(?:\.\d+)?(?:e[-+]?\d+)?$", re.IGNORECASE)
KV = re.compile(r"([A-Za-z_][\w]*)=(-?\d+(?:\.\d+)?)")
TAG = re.compile(r"^\s*\[([^\]]+)\]")
IDENT = re.compile(r"\b([A-Za-z_]\w*)=([^\s\]]+)")


def split_sections(text: str) -> tuple[str, str]:
    """把日志拆成 (stdout, stderr)；采集时用 ### 分隔。"""
    if "### stdout" not in text:
        return text, ""
    _, _, rest = text.partition("### stdout")
    out, _, err = rest.partition("### stderr")
    return out, err


def line_id(line: str) -> str:
    """行内第一个非数值 key=value 当作该行的稳定标识。"""
    tag = TAG.search(line)
    tag_s = tag.group(1) if tag else "?"
    for key, value in IDENT.findall(line):
        if key in NOISE_KEYS:
            continue
        if NUM.match(value):
            continue
        if key == "i":
            continue
        return f"{tag_s}|{key}={value}"
    return f"{tag_s}|-"


def parse_scene(text: str) -> tuple[dict[str, str], dict[str, list[str]]]:
    """返回 (稳定指标, 变量指标)。"""
    out, err = split_sections(text)
    seen: dict[str, set[str]] = {}
    for line in (out + "\n" + err).splitlines():
        if NOISE_LINE.search(line):
            continue
        lid = line_id(line)
        for key, value in KV.findall(line):
            if key in NOISE_KEYS:
                continue
            metric = f"{lid}|{key}"
            seen.setdefault(metric, set()).add(value)
    stable: dict[str, str] = {}
    variable: dict[str, list[str]] = {}
    for metric, values in seen.items():
        if len(values) == 1:
            stable[metric] = next(iter(values))
        else:
            variable[metric] = sorted(values)
    return stable, variable


def load_logs(logs: Path) -> tuple[dict[str, dict], list[str]]:
    """读日志目录下全部场景日志 + _manifest.json。"""
    problems: list[str] = []
    if not logs.is_dir():
        return {}, [f"日志目录不存在：{logs}"]
    manifest_path = logs / "_manifest.json"
    exits: dict[str, int] = {}
    if manifest_path.is_file():
        for item in json.loads(manifest_path.read_text(encoding="utf-8")):
            scene = str(item.get("scene", ""))
            if scene:
                exits[scene] = int(item.get("exit_code", 0))
    else:
        problems.append(f"缺少 {manifest_path}（退出码无从比对）")
    data: dict[str, dict] = {}
    for log in sorted(logs.glob("*.log")):
        scene = "scenes/" + log.stem.replace("__", "/") + ".tscn"
        stable, variable = parse_scene(log.read_text(encoding="utf-8", errors="replace"))
        data[scene] = {"exit_code": exits.get(scene, 0), "metrics": stable, "variable": variable}
    if not data:
        problems.append(f"{logs} 下没有 .log")
    return data, problems


def main() -> int:
    parser = argparse.ArgumentParser(description="场景日志 golden 基准比对")
    parser.add_argument("--logs", type=Path, default=DEFAULT_LOGS, help="日志目录（默认 out/logs）")
    parser.add_argument(
        "--baseline", type=Path, default=DEFAULT_BASELINE, help="基线文件（默认 tests/golden/scene_metrics.json）"
    )
    parser.add_argument("--write", action="store_true", help="用当前日志重建基线")
    parser.add_argument("--quiet", action="store_true", help="只打印结论")
    parser.add_argument("--json", action="store_true", help="输出 JSON 结果")
    args = parser.parse_args()

    data, problems = load_logs(args.logs)
    if problems and not data:
        for p in problems:
            print(f"[compare_golden] {p}", file=sys.stderr)
        return EXIT_ARGS

    if args.write:
        payload = {
            "note": "由 tools/compare_golden.py --write 生成；修 BUG 前后用它比对数值",
            "scenes": {scene: {"exit_code": info["exit_code"], "metrics": info["metrics"]} for scene, info in data.items()},
        }
        args.baseline.parent.mkdir(parents=True, exist_ok=True)
        args.baseline.write_text(json.dumps(payload, ensure_ascii=False, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        total = sum(len(info["metrics"]) for info in data.values())
        print(f"已写入基线 {args.baseline}：{len(data)} 个场景 / {total} 个稳定指标")
        return EXIT_OK

    if not args.baseline.is_file():
        print(f"[compare_golden] 基线不存在：{args.baseline}（先跑 --write）", file=sys.stderr)
        return EXIT_ARGS
    base = json.loads(args.baseline.read_text(encoding="utf-8"))["scenes"]

    diffs: list[str] = []
    new_metrics = 0
    checked = 0
    for scene, binfo in base.items():
        if scene not in data:
            diffs.append(f"{scene}: 缺日志（基线有、本次没有）")
            continue
        cur = data[scene]
        if cur["exit_code"] != binfo["exit_code"]:
            diffs.append(f"{scene}: exit_code {binfo['exit_code']} -> {cur['exit_code']}")
        for metric, want in binfo["metrics"].items():
            checked += 1
            if metric not in cur["metrics"]:
                diffs.append(f"{scene}: 指标消失 {metric}（基线 {want}）")
                continue
            got = cur["metrics"][metric]
            if got != want:
                diffs.append(f"{scene}: {metric} {want} -> {got}")
        for metric in cur["metrics"]:
            if metric not in binfo["metrics"]:
                new_metrics += 1
    for scene in data:
        if scene not in base:
            new_metrics += 1

    if args.json:
        print(json.dumps({"checked": checked, "diffs": diffs, "new_metrics": new_metrics}, ensure_ascii=False, indent=2))
    elif diffs:
        for d in diffs:
            print(f"[FAIL] {d}")
        print(f"FAIL: {len(diffs)} 处差异（比对 {checked} 个指标）")
    elif not args.quiet:
        print(f"PASS: {len(base)} 个场景 / {checked} 个指标与基线一致（新增指标 {new_metrics} 个，未纳入基线）")
    else:
        print(f"PASS: golden {checked}")
    return EXIT_DIFF if diffs else EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
