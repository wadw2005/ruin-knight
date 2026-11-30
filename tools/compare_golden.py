#!/usr/bin/env python3
"""场景日志 golden 基准比对（ruin-knight）。

用途
----
修 BUG 前后，用同一批场景的日志逐项比对「数值有没有被改坏」，把
「我觉得没改坏」换成机器判定。基线是 tests/golden/scene_metrics.json。

工作方式
--------
日志由 godot_* 工具采集（见 docs/tools.md 的采集流程），每个场景一个
文件，放在 out/logs/<scene>.log，另加 out/logs/_manifest.json 记录退出码。

本脚本**不启动 Godot**（用 shell 启动 Godot 会被文件沙箱拦掉 user:// 写入，
见 docs/bugs.md 第 0 节），只解析已有日志：

    py -3.12 tools/compare_golden.py --write        # 用当前 out/logs 建基线
    py -3.12 tools/compare_golden.py --write --accept-disappeared "<scene>|<key>=<cause>"
    py -3.12 tools/compare_golden.py               # 与基线比对
    py -3.12 tools/compare_golden.py --logs <dir> --baseline <file>
    py -3.12 tools/compare_golden.py --self-test   # 故障注入自检

基线绑定源版本（docs/fix_strategy.md §4 / §7.1.4）
------------------------------------------------
--write 在基线顶层写 captured_commit / captured_dirty / captured_at；采集时
有「会影响场景日志」的未提交改动则拒绝写入并退出 2。受监视路径 = 可能改变
日志内容的来源：scripts/ scenes/ data/ tests/ autoload/ assets/、project.godot，
以及 tools/ 下的 .gd（有场景 preload：graybox_dump / level_data_check /
build_sprite_frames_runner / sprite_frames_builder）。不计入的两类：docs/ 与
tests/golden/（只改文档或基线不会改日志，且基线自身入库必然让工作区变脏）、
tools/ 下的 .py（Python 门禁，Godot 不加载；把它算进来会让「动一次门禁就得
全量重采 19 场景」，实际后果是有人用 --allow-stale 糊过去，反而丢掉这道判据）。
比对时若字段缺失、commit 不可解析 / 非 HEAD 祖先、captured_commit..HEAD
含受监视路径改动，或当前工作树有受监视路径未提交改动，打一行 [stale] 并退出 2
（fail-closed，BUG-114 补工作树）；--allow-stale 仅供排查历史差异，其输出不得
作为签收证据。

指标提取规则（自动，不写死清单）
------------------------------
1. 跳过噪声行：[perf] t= 逐秒采样、[debug] fps=、含 t_ms= 的行；
2. 跳过噪声键：fps / fps_min / fps_max / fps_avg / wall_avg / samples / t；
3. 每行的行标识 = 模块标签 + 行内第一个非数值 key=value（如 [test] name=S01、
   [anim] layer=player/body、[data] prop i=5），指标键 = 模块|标识|key；
4. 同一指标在日志里出现多次且取值不同 → 判为「变量」，只统计不比对；
5. 只比对数字（整数 / 小数 / 负号 / 科学计数法），其余值不参与。
6. 整行找不到字符串判别键时行标识退化为 `模块|-`（如 [player] apex frames=21）：
   这类行产出的指标键必须登记到 ALLOWED_UNTAGGED，否则 exit 2；同模块两行共用标识
   又共用 key 时指标会降级为「变量」——`--write` 时旧基线里的稳定指标因此消失，
   必须逐条用 --accept-disappeared <scene>|<key>=<cause> 注明成因，否则 exit 2（BUG-106）。
   同一指标键在多个场景消失时必须逐场景写；旧写法 <key>=<cause> 只在单场景消失时
   仍可用，跨场景共用一条成因会被判无效（BUG-110）。

退出码: 0 = 与基线一致; 1 = 有差异; 2 = 参数或环境错误（缺日志/缺基线/基线过期/
未登记的 untagged 指标/消失指标未注明成因）。
"""
from __future__ import annotations

import argparse
import datetime
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

EXIT_OK = 0
EXIT_DIFF = 1
EXIT_ARGS = 2

DEFAULT_LOGS = Path("out/logs")
DEFAULT_BASELINE = Path("tests/golden/scene_metrics.json")
REPO_ROOT = Path(__file__).resolve().parents[1]

# docs/fix_strategy.md §4 第 4 条：受监视路径 = 改动它就可能改变场景日志的来源。
# docs/、tests/golden/、tests/gut/ 永不改变日志：前两者是文档与基线本身，tests/gut/ 是 GUT
# 用例（不被场景 preload、只跑单元测试；不算它会让每加一个用例都得全量重采 19 场景）。
# tools/ 下只有 .gd 会被场景 preload；tests/ 其余文件仍受监视（测试脚本本身可能 print 指标）。
WATCHED_PREFIXES = ("scripts/", "scenes/", "data/", "tests/", "autoload/", "assets/")
UNWATCHED_PREFIXES = ("tests/golden/", "docs/", "tests/gut/")
WATCHED_FILES = ("project.godot",)
# Godot 从不加载的扩展名：这类文件改动不可能改变场景日志（assets/ 下的 README.md、目录占位 .gitkeep、
# 手工 .txt、门禁 .py）。漏掉这一条会让一次纯文档改动把整批逼进重采。
# 注意 .uid 不在此列：它是引擎的 UID 旁文件，场景/资源里确有 uid:// 引用（scenes/ 与 data/ 各有多处），
# 单独改一个 .uid 可能改变资源解析结果，故按受监视处理（2026-11-28 用户指出并更正）。
UNWATCHED_SUFFIXES = (".md", ".txt", ".py", ".gitkeep")

NOISE_LINE = re.compile(r"\[perf\] t=|\[debug\] fps=|t_ms=")
NOISE_KEYS = {"fps", "fps_min", "fps_max", "fps_avg", "wall_avg", "samples", "t"}
NUM = re.compile(r"^-?\d+(?:\.\d+)?(?:e[-+]?\d+)?$", re.IGNORECASE)
KV = re.compile(r"([A-Za-z_][\w]*)=(-?\d+(?:\.\d+)?)")
TAG = re.compile(r"^\s*\[([^\]]+)\]")
IDENT = re.compile(r"\b([A-Za-z_]\w*)=([^\s\]]+)")

# BUG-106：整行没有字符串判别键时 line_id 只能退化成 `模块|-`，同模块两行会共用标识。
# 这类行产出的指标键必须在这里显式登记（稳定/变量都查）。若两行共用标识又共用 key，
# parse_scene 会把指标降级为「变量」；--write 发现旧基线里的稳定指标因此消失即 exit 2，
# 必须逐条 --accept-disappeared 注明成因（这是防止断言静默丢失的最后一道闸）。
ALLOWED_UNTAGGED = frozenset({
    "anim|-|fails",
    "anim|-|scene_guards",
    "data|-|count",
    "data|-|failed",
    "level|-|respawns",
    "level|-|x",
    "player|-|apex",
    "player|-|dx",
    "player|-|elapsed",
    "player|-|frames",
    "player|-|height",
    "player|-|offset",
    "player|-|slide",
    "player|-|speed",
    "player|-|vy",
    "test|-|dx",
    "test|-|fails",
    "test|-|x",
    "test|-|y",
    "verify|-|fails",
})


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


def is_untagged_metric(metric: str) -> bool:
    """该指标是否来自无字符串判别键的行（行标识为 `模块|-`）。"""
    parts = metric.split("|")
    return len(parts) >= 3 and parts[1] == "-"


def untagged_problems(
    data: dict[str, dict],
    allowed: frozenset[str] | None = None,
) -> list[str]:
    """BUG-106：未登记到 allowlist 的 untagged 指标（稳定或变量都算）。"""
    allow = ALLOWED_UNTAGGED if allowed is None else allowed
    unregistered: dict[str, set[str]] = {}
    for scene, info in data.items():
        for bucket in (info.get("metrics", {}), info.get("variable", {})):
            for metric in bucket:
                if is_untagged_metric(metric) and metric not in allow:
                    unregistered.setdefault(metric, set()).add(scene)
    return [
        f"无字符串键的行未登记 allowlist：{metric}（{len(scenes)} 个场景；"
        "登记到 ALLOWED_UNTAGGED 或给该行加判别键）"
        for metric, scenes in sorted(unregistered.items())
    ]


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


def scene_from_log(log: Path) -> str:
    return "scenes/" + log.stem.replace("__", "/") + ".tscn"


def load_logs(logs: Path) -> tuple[dict[str, dict], list[str]]:
    """读日志目录下全部场景日志 + _manifest.json。"""
    problems: list[str] = []
    if not logs.is_dir():
        return {}, [f"日志目录不存在：{logs}"]
    manifest_path = logs / "_manifest.json"
    exits: dict[str, int] = {}
    if manifest_path.is_file():
        try:
            manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            return {}, [f"{manifest_path} 不是合法 JSON：{exc}"]
        for item in manifest:
            scene = str(item.get("scene", ""))
            if scene:
                exits[scene] = int(item.get("exit_code", 0))
    else:
        problems.append(f"缺少 {manifest_path}（退出码无从比对）")
    data: dict[str, dict] = {}
    for log in sorted(logs.glob("*.log")):
        scene = scene_from_log(log)
        stable, variable = parse_scene(log.read_text(encoding="utf-8", errors="replace"))
        data[scene] = {"exit_code": exits.get(scene, 0), "metrics": stable, "variable": variable}
    if not data:
        problems.append(f"{logs} 下没有 .log")
    problems.extend(untagged_problems(data))
    return data, problems


def validate_complete(logs: Path) -> list[str]:
    """--write 前置：manifest 覆盖全部日志、每条日志含两个分隔符。"""
    problems: list[str] = []
    manifest_path = logs / "_manifest.json"
    if not manifest_path.is_file():
        return [f"缺少 {manifest_path}"]
    try:
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        return [f"{manifest_path} 不是合法 JSON：{exc}"]
    listed: set[str] = set()
    for item in manifest:
        scene = str(item.get("scene", ""))
        if scene:
            listed.add(scene)
    logs_by_scene = {scene_from_log(log): log for log in sorted(logs.glob("*.log"))}
    missing = sorted(listed - set(logs_by_scene))
    if missing:
        problems.append(f"manifest 登记但缺日志：{missing[0]}（共 {len(missing)} 个）")
    unregistered = sorted(set(logs_by_scene) - listed)
    if unregistered:
        problems.append(f"有日志未登记到 manifest：{unregistered[0]}（共 {len(unregistered)} 个）")
    for log in logs_by_scene.values():
        text = log.read_text(encoding="utf-8", errors="replace")
        if "### stdout" not in text or "### stderr" not in text:
            problems.append(f"{log.name} 缺少 ### stdout / ### stderr 分隔")
    return problems


def _git(root: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["git", *args],
        cwd=root,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def affects_output(path: str) -> bool:
    """该路径的改动是否可能改变场景日志（§4 受监视路径）。"""
    if path.startswith(UNWATCHED_PREFIXES):
        return False
    if path.endswith(UNWATCHED_SUFFIXES):
        return False
    if path.startswith("tools/"):
        return path.endswith(".gd")
    if path in WATCHED_FILES:
        return True
    return path.startswith(WATCHED_PREFIXES)


def dirty_paths(root: Path = REPO_ROOT) -> list[str]:
    """git status 的脏路径（含未跟踪文件；重命名取新路径）。"""
    proc = _git(root, "status", "--porcelain", "-uall", "-z")
    if proc.returncode != 0:
        raise RuntimeError(proc.stderr.strip() or "git status 失败")
    fields = proc.stdout.split("\0")
    paths: list[str] = []
    i = 0
    while i < len(fields):
        entry = fields[i]
        i += 1
        if not entry:
            continue
        status = entry[:2]
        path = entry[3:]
        if path:
            paths.append(path)
        if ("R" in status or "C" in status) and i < len(fields) and fields[i]:
            paths.append(fields[i])
            i += 1
    return sorted(set(paths))


def capture_metadata(
    root: Path = REPO_ROOT, ignore: Path | None = None
) -> tuple[dict | None, list[str]]:
    """采集元数据；来源路径脏则返回 (None, 原因)。

    ignore：`--write` 的目标基线自身。写完一次后基线是未跟踪文件，二次 `--write`
    若把它算进 captured_dirty，元数据就会永久留下「来源脏」假陈述（BUG-111）。
    """
    try:
        dirty = dirty_paths(root)
    except RuntimeError as exc:
        return None, [str(exc)]
    if ignore is not None:
        try:
            rel = ignore.resolve().relative_to(root.resolve()).as_posix()
        except ValueError:
            rel = ""
        if rel:
            dirty = [path for path in dirty if path != rel]
    illegal = [p for p in dirty if affects_output(p)]
    if illegal:
        return None, [f"受监视路径有未提交改动：{illegal[0]}（共 {len(illegal)} 个）"]
    head = _git(root, "rev-parse", "HEAD")
    if head.returncode != 0:
        return None, [f"git rev-parse HEAD 失败：{head.stderr.strip()}"]
    return {
        "captured_commit": head.stdout.strip(),
        "captured_dirty": dirty,
        "captured_at": datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
    }, []


def source_problems(payload: dict, root: Path = REPO_ROOT) -> list[str]:
    """按 §4 第 1/4 条检查基线是否绑定到当前源码。"""
    if not isinstance(payload, dict):
        return ["基线顶层不是对象"]
    problems: list[str] = []
    for key in ("captured_commit", "captured_dirty", "captured_at"):
        if key not in payload:
            problems.append(f"缺少 {key}")
    if problems:
        return problems
    commit = payload["captured_commit"]
    dirty = payload["captured_dirty"]
    captured_at = payload["captured_at"]
    if not isinstance(commit, str) or not commit.strip():
        problems.append("captured_commit 不是非空字符串")
    if not isinstance(captured_at, str) or not captured_at.strip():
        problems.append("captured_at 不是非空字符串")
    if not isinstance(dirty, list) or any(not isinstance(p, str) for p in dirty):
        problems.append("captured_dirty 不是字符串列表")
    else:
        illegal = [p for p in dirty if affects_output(p)]
        if illegal:
            problems.append(f"captured_dirty 含受监视路径：{illegal[0]}（共 {len(illegal)} 个）")
    if problems:
        return problems
    verify = _git(root, "rev-parse", "--verify", f"{commit}^{{commit}}")
    if verify.returncode != 0:
        return [f"captured_commit 无法解析：{commit}"]
    resolved = verify.stdout.strip()
    ancestor = _git(root, "merge-base", "--is-ancestor", resolved, "HEAD")
    if ancestor.returncode == 1:
        return [f"captured_commit {resolved} 不是 HEAD 的祖先"]
    if ancestor.returncode != 0:
        return [f"git merge-base 失败：{ancestor.stderr.strip()}"]
    diff = _git(root, "diff", "--name-only", f"{resolved}..HEAD")
    if diff.returncode != 0:
        return [f"git diff 失败：{diff.stderr.strip()}"]
    changed = [p.strip() for p in diff.stdout.splitlines() if p.strip()]
    illegal = [p for p in changed if affects_output(p)]
    if illegal:
        return [f"自采集以来有受监视路径改动：{illegal[0]}（共 {len(illegal)} 个）"]
    # BUG-114：历史 diff 干净不代表当前工作树干净。基线采集后未提交的受监视改动
    # 同样会改变日志，必须 fail-closed，否则「工作树改了但仍 PASS」可被签收。
    try:
        dirty_now = dirty_paths(root)
    except RuntimeError as exc:
        return [f"git status 失败：{exc}"]
    illegal_now = [p for p in dirty_now if affects_output(p)]
    if illegal_now:
        return [f"自采集以来工作树有未提交的受监视改动：{illegal_now[0]}（共 {len(illegal_now)} 个）"]
    return []


def compare_payload(
    payload: dict,
    data: dict[str, dict],
    root: Path,
    allow_stale: bool,
    quiet: bool = False,
    as_json: bool = False,
) -> int:
    stale = source_problems(payload, root)
    if stale:
        print(f"[stale] {' ; '.join(stale)}", file=sys.stderr)
        if not allow_stale:
            print("[stale] fail-closed：基线未绑定当前源码；--allow-stale 仅供排查，结果不得用于签收", file=sys.stderr)
            return EXIT_ARGS
        print("[stale] --allow-stale 已启用：结果不得用于签收", file=sys.stderr)
    base = payload.get("scenes")
    if not isinstance(base, dict) or not base:
        print("[compare_golden] 基线 scenes 缺失或为空", file=sys.stderr)
        return EXIT_ARGS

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

    if as_json:
        print(
            json.dumps(
                {"checked": checked, "diffs": diffs, "new_metrics": new_metrics, "stale": stale},
                ensure_ascii=False,
                indent=2,
            )
        )
    elif diffs:
        for d in diffs:
            print(f"[FAIL] {d}")
        print(f"FAIL: {len(diffs)} 处差异（比对 {checked} 个指标）")
    elif not quiet:
        print(f"PASS: {len(base)} 个场景 / {checked} 个指标与基线一致（新增指标 {new_metrics} 个，未纳入基线）")
    else:
        print(f"PASS: golden {checked}")
    return EXIT_DIFF if diffs else EXIT_OK


def disappeared_by_scene(old: dict, data: dict[str, dict]) -> dict[str, list[str]]:
    """旧基线里有、本次日志里没有的稳定指标，按场景分组（BUG-110：跨场景同名指标必须分开）。"""
    scenes = old.get("scenes") if isinstance(old, dict) else None
    if not isinstance(scenes, dict):
        return {}
    gone: dict[str, list[str]] = {}
    for scene, binfo in scenes.items():
        current = data.get(scene)
        missing = sorted(
            metric
            for metric in (binfo.get("metrics") or {})
            if current is None or metric not in current["metrics"]
        )
        if missing:
            gone[scene] = missing
    return gone


def disappeared_metrics(old: dict, data: dict[str, dict]) -> list[str]:
    """跨场景并集（自检/判重用；--write 覆盖判定走 disappeared_by_scene）。"""
    return sorted({metric for metrics in disappeared_by_scene(old, data).values() for metric in metrics})


def parse_accept_disappeared(
    values: list[str], gone: dict[str, set[str]]
) -> tuple[dict[tuple[str, str], str], list[str]]:
    """解析 --accept-disappeared <scene>|<key>=<cause>（旧写法 <key>=<cause> 仍可用）。

    BUG-110：旧实现只按指标键登记，两个场景消失同名指标时一条成因会同时覆盖两边。
    现在 gone 按场景分组：场景限定写法必须 `<scene>|<metric>`；旧写法仅在「该指标
    只在一个场景消失」时可解析，跨场景共用会判无效并要求补场景限定。
    指标键本身可能含 `=`（如 camera|room=0x0|deadzone），故逐个 `=` 位置尝试切分。
    """
    accepts: dict[tuple[str, str], str] = {}
    problems: list[str] = []
    scenes_of: dict[str, set[str]] = {}
    for scene, metrics in gone.items():
        for metric in metrics:
            scenes_of.setdefault(metric, set()).add(scene)
    for raw in values:
        matched: tuple[str, str] | None = None
        ambiguous = ""
        for index, char in enumerate(raw):
            if char != "=":
                continue
            key, cause = raw[:index], raw[index + 1:]
            cause = cause.strip()
            if not cause:
                continue
            scene, sep, metric = key.partition("|")
            if sep and scene in gone and metric in gone[scene]:
                matched = (scene, metric)
                break
            if key in scenes_of:
                scenes = sorted(scenes_of[key])
                if len(scenes) == 1:
                    matched = (scenes[0], key)
                else:
                    ambiguous = key
                break
        if matched is None:
            if ambiguous:
                problems.append(
                    f"--accept-disappeared 无效：{raw}"
                    f"（指标 {ambiguous} 在 {len(scenes_of[ambiguous])} 个场景消失，"
                    "必须逐场景写成 '<scene>|<key>=<cause>')"
                )
            else:
                problems.append(
                    f"--accept-disappeared 无效：{raw}"
                    "（`=` 左边必须是这次确实消失的完整指标键，或 '<scene>|<key>'; 右边写非空成因）"
                )
            continue
        if matched in accepts:
            problems.append(f"--accept-disappeared 重复：{matched[0]} | {matched[1]}")
            continue
        accepts[matched] = cause
    return accepts, problems


def write_baseline(
    logs: Path,
    baseline: Path,
    accept_raw: list[str],
    root: Path = REPO_ROOT,
) -> int:
    """--write：日志完整 + 来源干净 + 消失指标逐条注明成因，才写基线（BUG-106）。"""
    problems = validate_complete(logs)
    if problems:
        for problem in problems:
            print(f"[compare_golden] 拒绝写基线：{problem}", file=sys.stderr)
        return EXIT_ARGS
    data, problems = load_logs(logs)
    if problems:
        for problem in problems:
            print(f"[compare_golden] 拒绝写基线：{problem}", file=sys.stderr)
        return EXIT_ARGS
    old: dict = {}
    if baseline.is_file():
        try:
            old = json.loads(baseline.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            print(f"[compare_golden] 拒绝写基线：旧基线不是合法 JSON：{exc}", file=sys.stderr)
            return EXIT_ARGS
    gone = disappeared_by_scene(old, data)
    accepts, problems = parse_accept_disappeared(accept_raw, {scene: set(metrics) for scene, metrics in gone.items()})
    if problems:
        for problem in problems:
            print(f"[compare_golden] 拒绝写基线：{problem}", file=sys.stderr)
        return EXIT_ARGS
    missing = sorted(
        (scene, metric)
        for scene, metrics in gone.items()
        for metric in metrics
        if (scene, metric) not in accepts
    )
    if missing:
        print(
            f"[compare_golden] 拒绝写基线：{len(missing)} 个稳定指标消失且未注明成因"
            "（停损线 5 个：先查是否有行标识撞车）",
            file=sys.stderr,
        )
        for scene, metric in missing[:10]:
            print(f"[compare_golden]   消失 {scene} :: {metric}", file=sys.stderr)
        if len(missing) > 10:
            print(f"[compare_golden]   ……另有 {len(missing) - 10} 个", file=sys.stderr)
        return EXIT_ARGS
    for scene, metric in sorted(accepts):
        print(f"[write] accept-disappeared {scene} :: {metric} cause={accepts[scene, metric]}")
    meta, problems = capture_metadata(root, baseline)
    if meta is None:
        print(f"[compare_golden] 拒绝写基线：{problems[0]}", file=sys.stderr)
        return EXIT_ARGS
    payload = {
        **meta,
        "note": "由 tools/compare_golden.py --write 生成；带 captured_commit 供新鲜度判定",
        "scenes": {
            scene: {"exit_code": info["exit_code"], "metrics": info["metrics"]}
            for scene, info in data.items()
        },
    }
    baseline.parent.mkdir(parents=True, exist_ok=True)
    baseline.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2, sort_keys=True) + "\n",
        encoding="utf-8",
    )
    total = sum(len(info["metrics"]) for info in data.values())
    print(
        f"已写入基线 {baseline}：{len(data)} 个场景 / {total} 个稳定指标；"
        f"消失 {len(gone)} 条（均有成因）；"
        f"captured_commit={meta['captured_commit']} captured_dirty={len(meta['captured_dirty'])} 项"
    )
    return EXIT_OK


def run_self_test() -> int:
    """故障注入：三条过期/缺字段路径必须 exit 2，来源脏时 --write 必须拒绝。"""
    tmp = Path(tempfile.mkdtemp(prefix="golden_selftest_"))
    repo = tmp / "repo"
    repo.mkdir(parents=True)
    (repo / "scripts").mkdir()
    (repo / "docs").mkdir()
    (repo / "scripts" / "game.gd").write_text("var v := 1\n", encoding="utf-8")
    (repo / "docs" / "note.md").write_text("v1\n", encoding="utf-8")

    def git(*args: str) -> subprocess.CompletedProcess:
        proc = _git(repo, *args)
        if proc.returncode != 0:
            raise RuntimeError(f"fixture git {args} 失败：{proc.stderr}")
        return proc

    git("init", "-q")
    git("config", "user.email", "selftest@example.invalid")
    git("config", "user.name", "selftest")
    git("add", "-A")
    git("commit", "-q", "-m", "c1")
    c1 = git("rev-parse", "HEAD").stdout.strip()
    (repo / "scripts" / "game.gd").write_text("var v := 2\n", encoding="utf-8")
    git("add", "-A")
    git("commit", "-q", "-m", "c2 scripts")
    c2 = git("rev-parse", "HEAD").stdout.strip()
    (repo / "docs" / "note.md").write_text("v2\n", encoding="utf-8")
    git("add", "-A")
    git("commit", "-q", "-m", "c3 docs")
    c3 = git("rev-parse", "HEAD").stdout.strip()

    logs = tmp / "logs"
    logs.mkdir()
    (logs / "tests__x.log").write_text("### stdout\n[test] value=1\n### stderr\n", encoding="utf-8")
    manifest = [{"scene": "scenes/tests/x.tscn", "exit_code": 0, "log": "tests__x.log"}]
    (logs / "_manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
    data = {"scenes/tests/x.tscn": {"exit_code": 0, "metrics": {"test|value=1|value": "1"}, "variable": {}}}

    def payload(commit: str, dirty: list[str] | None = None) -> dict:
        return {
            "captured_commit": commit,
            "captured_dirty": dirty or [],
            "captured_at": "2026-11-27T00:00:00+08:00",
            "note": "selftest",
            "scenes": {"scenes/tests/x.tscn": {"exit_code": 0, "metrics": {"test|value=1|value": "1"}}},
        }

    results: list[tuple[str, bool, str]] = []

    def check(name: str, ok: bool, detail: str) -> None:
        results.append((name, ok, detail))

    good = payload(c2)
    problems = source_problems(good, repo)
    code = compare_payload(good, data, repo, allow_stale=False, quiet=True)
    check("fresh_docs_diff", not problems and code == EXIT_OK, f"problems={problems} exit={code}")

    stale = payload(c1)
    problems = source_problems(stale, repo)
    code = compare_payload(stale, data, repo, allow_stale=False, quiet=True)
    check("stale_prev_commit", bool(problems) and code == EXIT_ARGS, f"problems={problems} exit={code}")

    missing = payload(c2)
    del missing["captured_commit"]
    problems = source_problems(missing, repo)
    code = compare_payload(missing, data, repo, allow_stale=False, quiet=True)
    check("missing_field", bool(problems) and code == EXIT_ARGS, f"problems={problems} exit={code}")

    nonexistent = payload("0" * 40)
    problems = source_problems(nonexistent, repo)
    code = compare_payload(nonexistent, data, repo, allow_stale=False, quiet=True)
    check("nonexistent_commit", bool(problems) and code == EXIT_ARGS, f"problems={problems} exit={code}")

    bad_dirty = payload(c2, ["scripts/game.gd"])
    problems = source_problems(bad_dirty, repo)
    code = compare_payload(bad_dirty, data, repo, allow_stale=False, quiet=True)
    check("dirty_outside_allowlist", bool(problems) and code == EXIT_ARGS, f"problems={problems} exit={code}")

    (repo / "scripts" / "dirty.gd").write_text("var dirty := true\n", encoding="utf-8")
    meta, problems = capture_metadata(repo)
    check("write_rejects_dirty", meta is None and bool(problems), f"problems={problems}")
    (repo / "scripts" / "dirty.gd").unlink()

    (logs / "tests__y.log").write_text("### stdout\n[test] value=2\n", encoding="utf-8")
    problems = validate_complete(logs)
    check("write_rejects_incomplete_log", bool(problems), f"problems={problems}")

    # §4 受监视路径口径：tools/*.py 不算（门禁不进入 Godot），tools/*.gd 算（场景 preload）。
    (repo / "tools").mkdir()
    (repo / "tools" / "gate.py").write_text("print('gate')\n", encoding="utf-8")
    git("add", "-A")
    git("commit", "-q", "-m", "c4 tools py")
    c4 = git("rev-parse", "HEAD").stdout.strip()
    problems = source_problems(payload(c3), repo)
    code = compare_payload(payload(c3), data, repo, allow_stale=False, quiet=True)
    check("gate_py_not_watched", not problems and code == EXIT_OK, f"problems={problems} exit={code}")

    (repo / "tools" / "tool_scene.gd").write_text("extends Node\n", encoding="utf-8")
    git("add", "-A")
    git("commit", "-q", "-m", "c5 tools gd")
    c5 = git("rev-parse", "HEAD").stdout.strip()
    problems = source_problems(payload(c4), repo)
    code = compare_payload(payload(c4), data, repo, allow_stale=False, quiet=True)
    check("tool_gd_watched", bool(problems) and code == EXIT_ARGS, f"problems={problems} exit={code}")

    (repo / "docs" / "note.md").write_text("v3\n", encoding="utf-8")
    meta, problems = capture_metadata(repo)
    check("write_allows_docs_dirty", meta is not None and not problems, f"problems={problems}")

    # 2026-11-28 收窄：assets/ 下 Godot 不加载的文件（README.md / .gitkeep）不算受监视，
    # 但真资产（.png）必须算——否则换掉一张图也能拿到绿色基线。
    (repo / "assets" / "sprites").mkdir(parents=True)
    (repo / "assets" / "README.md").write_text("资产说明\n", encoding="utf-8")
    (repo / "assets" / "sprites" / ".gitkeep").write_text("", encoding="utf-8")
    git("add", "-A")
    git("commit", "-q", "-m", "c6 assets docs only")
    c6 = git("rev-parse", "HEAD").stdout.strip()
    problems = source_problems(payload(c5), repo)
    code = compare_payload(payload(c5), data, repo, allow_stale=False, quiet=True)
    check("asset_readme_not_watched", not problems and code == EXIT_OK, f"problems={problems} exit={code}")

    (repo / "assets" / "sprites" / "hero.png").write_bytes(b"\x89PNG\r\n\x1a\n")
    git("add", "-A")
    git("commit", "-q", "-m", "c7 assets png")
    c7 = git("rev-parse", "HEAD").stdout.strip()
    problems = source_problems(payload(c6), repo)
    code = compare_payload(payload(c6), data, repo, allow_stale=False, quiet=True)
    check("asset_png_watched", bool(problems) and code == EXIT_ARGS, f"problems={problems} exit={code}")

    # .uid 是 UID 旁文件：场景/资源用 uid:// 引用，单独改它也可能改变解析 → 必须判过期。
    (repo / "assets" / "sprites" / "hero.png.uid").write_text("uid://selftestuid\n", encoding="utf-8")
    git("add", "-A")
    git("commit", "-q", "-m", "c8 assets uid")
    c8 = git("rev-parse", "HEAD").stdout.strip()
    problems = source_problems(payload(c7), repo)
    code = compare_payload(payload(c7), data, repo, allow_stale=False, quiet=True)
    check("asset_uid_watched", bool(problems) and code == EXIT_ARGS, f"problems={problems} exit={code}")

    # BUG-106：撞车会把稳定指标降级为「变量」；--write 必须把它当作消失指标拦截。
    collided_text = "### stdout\n[level] foo x=1\n[level] bar x=2\n### stderr\n"
    stable_c, variable_c = parse_scene(collided_text)
    old_collided = {"scenes": {"scenes/tests/x.tscn": {"metrics": {"level|-|x": "1"}}}}
    gone_collided = disappeared_metrics(
        old_collided,
        {"scenes/tests/x.tscn": {"metrics": stable_c, "variable": variable_c}},
    )
    check(
        "untagged_collision",
        variable_c.get("level|-|x") == ["1", "2"] and gone_collided == ["level|-|x"],
        f"variable={variable_c} gone={gone_collided}",
    )
    legal_text = (
        "### stdout\n[player] apex frames=21 height=56.0\n[player] apex frames=21 height=56.1\n"
        "### stderr\n"
    )
    stable_legal, variable_legal = parse_scene(legal_text)
    problems = untagged_problems(
        {"scenes/tests/x.tscn": {"metrics": stable_legal, "variable": variable_legal}}
    )
    check(
        "legal_untagged",
        not problems and bool(stable_legal or variable_legal),
        f"problems={problems} stable={stable_legal} variable={variable_legal}",
    )

    # BUG-106：--write 遇到旧基线有、本次没有的稳定指标，必须逐条注明成因才允许重建。
    gone_logs = tmp / "gone_logs"
    gone_logs.mkdir()
    (gone_logs / "tests__x.log").write_text(
        "### stdout\n[test] name=S01 value=1\n### stderr\n", encoding="utf-8"
    )
    (gone_logs / "_manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
    gone_base = tmp / "gone_base.json"
    old_payload = payload(c8)
    old_payload["scenes"]["scenes/tests/x.tscn"]["metrics"] = {
        "test|name=S01|value": "1",
        "level|-|x": "1",
    }
    gone_base.write_text(json.dumps(old_payload), encoding="utf-8")
    refused = write_baseline(gone_logs, gone_base, [], root=repo)
    accepted = write_baseline(
        gone_logs, gone_base, ["level|-|x=自检：该行已迁到带判别键的新格式"], root=repo
    )
    rebuilt = json.loads(gone_base.read_text(encoding="utf-8"))
    gone_now = "level|-|x" not in rebuilt["scenes"]["scenes/tests/x.tscn"]["metrics"]
    check(
        "write_requires_disappeared_cause",
        refused == EXIT_ARGS and accepted == EXIT_OK and gone_now,
        f"refused={refused} accepted={accepted} gone_now={gone_now}",
    )

    # BUG-110：跨场景同名指标，旧写法一条成因不得同时覆盖两边。
    gone_two: dict[str, set[str]] = {"scenes/a.tscn": {"probe|hp"}, "scenes/b.tscn": {"probe|hp"}}
    legacy_accepts, legacy_problems = parse_accept_disappeared(["probe|hp=旧行删除"], gone_two)
    qualified_accepts, qualified_problems = parse_accept_disappeared(
        ["scenes/a.tscn|probe|hp=原因A", "scenes/b.tscn|probe|hp=原因B"], gone_two
    )
    check(
        "accept_scene_qualified",
        bool(legacy_problems) and not qualified_problems and len(qualified_accepts) == 2,
        f"legacy={legacy_problems} qualified={qualified_problems} accepts={qualified_accepts}",
    )
    one_accepts, one_problems = parse_accept_disappeared(
        ["probe|hp=旧行删除"], {"scenes/a.tscn": {"probe|hp"}}
    )
    check(
        "accept_legacy_single_scene",
        not one_problems and len(one_accepts) == 1,
        f"problems={one_problems} accepts={one_accepts}",
    )

    # BUG-111：第二次 --write 时基线自身不能进 captured_dirty。
    baseline2 = repo / "tests" / "golden" / "scene_metrics.json"
    baseline2.parent.mkdir(parents=True)
    first = write_baseline(gone_logs, baseline2, [], root=repo)
    second = write_baseline(gone_logs, baseline2, [], root=repo)
    second_payload = json.loads(baseline2.read_text(encoding="utf-8"))
    check(
        "second_write_ignores_baseline",
        first == EXIT_OK
        and second == EXIT_OK
        and "tests/golden/scene_metrics.json" not in second_payload["captured_dirty"],
        f"first={first} second={second} dirty={second_payload['captured_dirty']}",
    )

    # BUG-114：工作树里未提交的受监视改动必须判 stale；只脏 docs/ 不算（基线自身也不该算）。
    dirty_wt = repo / "scripts" / "worktree_dirty.gd"
    dirty_wt.write_text("var dirty := true\n", encoding="utf-8")
    problems = source_problems(payload(c8), repo)
    code = compare_payload(payload(c8), data, repo, allow_stale=False, quiet=True)
    check(
        "worktree_watched_dirty_stale",
        bool(problems) and code == EXIT_ARGS,
        f"problems={problems} exit={code}",
    )
    dirty_wt.unlink()
    problems = source_problems(payload(c8), repo)
    code = compare_payload(payload(c8), data, repo, allow_stale=False, quiet=True)
    check(
        "worktree_docs_only_ok",
        not problems and code == EXIT_OK,
        f"problems={problems} exit={code}",
    )

    # BUG-116：tests/gut/ 下的 GUT 用例不参与 golden 采集；tests/ 其他文件仍受监视。
    gut_case = repo / "tests" / "gut" / "probe_selftest.gd"
    gut_case.parent.mkdir(parents=True, exist_ok=True)
    gut_case.write_text("extends GutTest\n", encoding="utf-8")
    problems = source_problems(payload(c8), repo)
    code = compare_payload(payload(c8), data, repo, allow_stale=False, quiet=True)
    check(
        "worktree_gut_case_ok",
        not problems and code == EXIT_OK,
        f"problems={problems} exit={code}",
    )
    gut_case.unlink()

    other_case = repo / "tests" / "other_tmp.gd"
    other_case.write_text("extends GutTest\n", encoding="utf-8")
    problems = source_problems(payload(c8), repo)
    code = compare_payload(payload(c8), data, repo, allow_stale=False, quiet=True)
    check(
        "worktree_tests_other_stale",
        bool(problems) and code == EXIT_ARGS,
        f"problems={problems} exit={code}",
    )
    other_case.unlink()

    failed = [name for name, ok, _ in results if not ok]
    for name, ok, detail in results:
        print(f"[self-test] case={name} ok={'true' if ok else 'false'} detail={detail}")
    for name in failed:
        print(f"[self-test] FAIL case={name}", file=sys.stderr)
    print(f"[self-test] {'PASS' if not failed else 'FAIL'}: {len(results) - len(failed)}/{len(results)}")
    return EXIT_OK if not failed else EXIT_DIFF


def main() -> int:
    parser = argparse.ArgumentParser(description="场景日志 golden 基准比对")
    parser.add_argument("--logs", type=Path, default=DEFAULT_LOGS, help="日志目录（默认 out/logs）")
    parser.add_argument(
        "--baseline", type=Path, default=DEFAULT_BASELINE, help="基线文件（默认 tests/golden/scene_metrics.json）"
    )
    parser.add_argument("--write", action="store_true", help="用当前日志重建基线（写源版本字段）")
    parser.add_argument(
        "--accept-disappeared",
        action="append",
        default=[],
        metavar="SCENE|KEY=CAUSE",
        help="--write 时逐条注明消失的稳定指标成因（可重复，如 'scenes/x.tscn|level|-|x=行已加判别键'）",
    )
    parser.add_argument("--allow-stale", action="store_true", help="基线过期时仍比对（仅供排查，结果不得签收）")
    parser.add_argument("--self-test", action="store_true", help="故障注入自检（不读真仓）")
    parser.add_argument("--quiet", action="store_true", help="只打印结论")
    parser.add_argument("--json", action="store_true", help="输出 JSON 结果")
    args = parser.parse_args()

    if args.self_test:
        return run_self_test()

    if args.write:
        return write_baseline(args.logs, args.baseline, args.accept_disappeared, REPO_ROOT)

    if args.accept_disappeared:
        print("[compare_golden] --accept-disappeared 只能与 --write 同用", file=sys.stderr)
        return EXIT_ARGS

    data, problems = load_logs(args.logs)
    if problems:
        for p in problems:
            print(f"[compare_golden] {p}", file=sys.stderr)
        return EXIT_ARGS

    if not args.baseline.is_file():
        print(f"[compare_golden] 基线不存在：{args.baseline}（先跑 --write）", file=sys.stderr)
        return EXIT_ARGS
    try:
        payload = json.loads(args.baseline.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        print(f"[compare_golden] 基线不是合法 JSON：{exc}", file=sys.stderr)
        return EXIT_ARGS
    return compare_payload(payload, data, REPO_ROOT, args.allow_stale, args.quiet, args.json)


if __name__ == "__main__":
    raise SystemExit(main())
