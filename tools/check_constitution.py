#!/usr/bin/env python3
"""项目宪法机械检查（ruin-knight）。

用法:
    python tools/check_constitution.py              # 检查整个项目
    python tools/check_constitution.py --quiet      # 只输出结论行
    python tools/check_constitution.py --self-test  # 故障注入：时间戳调参快照必须判红

退出码: 0 = 全部通过; 1 = 有违反项。
对应 .github/copilot-instructions.md 的 §3 §4 §5 §6 §7 §8。
"""
from __future__ import annotations

import re
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONSTITUTION = ROOT / ".github" / "copilot-instructions.md"

# §6 Godot 3 -> 4 禁用写法（正则, 说明）
BANNED_PATTERNS: list[tuple[str, str]] = [
    (r"\bKinematicBody2D\b", "KinematicBody2D -> CharacterBody2D"),
    (r"\bKinematicBody3D\b", "KinematicBody3D -> CharacterBody3D"),
    (r"move_and_slide\(\s*[^)]*,", "move_and_slide 不得传参，先设 velocity"),
    (r"^\s*export\s+var\b", "export var -> @export var"),
    (r"^\s*onready\s+var\b", "onready var -> @onready var"),
    (r"\byield\s*\(", "yield(...) -> await ..."),
    (r"\.connect\(\s*[\"']", "connect(\"sig\", ...) -> sig.connect(callable)"),
    (r"\bemit_signal\s*\(", "emit_signal -> sig.emit()"),
    (r"\binstance\s*\(\s*\)", "instance() -> instantiate()"),
    (r"\bTileMap\b", "TileMap -> TileMapLayer"),
    (r"\brand_range\s*\(", "rand_range -> randf_range / randi_range"),
    (r"\bParallaxBackground\b", "ParallaxBackground -> Parallax2D"),
    (r"\bSpatial\b", "Spatial -> Node3D"),
    (r"\bPoolStringArray\b", "PoolStringArray -> PackedStringArray"),
    (r"\bPoolVector2Array\b", "PoolVector2Array -> PackedVector2Array"),
    (r"\bPoolIntArray\b", "PoolIntArray -> PackedInt32Array"),
    (r"\bOS\.get_ticks_usec\s*\(", "OS.get_ticks_usec -> Time.get_ticks_usec"),
    (r"\bget_node\(\s*[\"']\s*/root/", "get_node(\"/root/...\") 请用 get_tree().current_scene"),
]

# §5 GDScript 规范：必须带类型标注
UNTYPED_VAR = re.compile(r"^(?P<indent>\s*)var\s+(?P<name>[A-Za-z_]\w*)\s*=(?!=)")
ALLOWED_UNTYPED = {"_unused"}

SNAKE_CASE = re.compile(r"^[a-z][a-z0-9_]*\.(gd|tscn|tres|py|md)$")
# 2026-11-28 BUG-103：删除 player_tuning_<时间戳>.tres 的无条件白名单。
# 该例外会让任意时间戳快照绕过 §4 命名检查；调参面板的临时存档应写在 user:// 或 out/，
# 不应靠白名单混进 data/。

# 检查范围（tools/ 里的 .gd 生成器与运行器同样是项目代码，必须落在同一套写法约束里；
# autoload/ 的运行时单例同受 §5/§6 扫描（V-05），注册关系另由 check_autoload_registered 校验）
SCAN_DIRS = ["scripts", "scenes", "data", "tests", "tools", "autoload"]
SCAN_SUFFIXES = {".gd", ".tscn", ".tres"}


class Report:
    def __init__(self) -> None:
        self.problems: list[str] = []
        self.checks: list[tuple[str, bool, str]] = []

    def check(self, name: str, ok: bool, detail: str = "") -> None:
        self.checks.append((name, ok, detail))
        if not ok:
            self.problems.append(f"{name}: {detail}")

    def add(self, detail: str) -> None:
        self.problems.append(detail)


def iter_files() -> list[Path]:
    files: list[Path] = []
    for d in SCAN_DIRS:
        base = ROOT / d
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if p.is_file() and p.suffix in SCAN_SUFFIXES:
                files.append(p)
    return files


def strip_gd_comments(text: str) -> str:
    out: list[str] = []
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("#"):
            out.append("")
            continue
        out.append(line)
    return "\n".join(out)


def check_banned_patterns(rep: Report, files: list[Path]) -> None:
    hits: list[str] = []
    for p in files:
        if p.suffix != ".gd":
            continue
        rel = p.relative_to(ROOT).as_posix()
        for i, raw in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            line = raw.split("#", 1)[0] if "#" in raw and '"' not in raw.split("#", 1)[0] else raw
            if line.strip().startswith("#"):
                continue
            for pattern, why in BANNED_PATTERNS:
                if re.search(pattern, line):
                    hits.append(f"{rel}:{i}: {why}  ->  {raw.strip()[:80]}")
    rep.check("§6 Godot 3 禁用写法", not hits, "; ".join(hits[:10]))


def check_typed_vars(rep: Report, files: list[Path]) -> None:
    hits: list[str] = []
    for p in files:
        if p.suffix != ".gd":
            continue
        rel = p.relative_to(ROOT).as_posix()
        for i, raw in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            code = raw.split("#", 1)[0]
            if not code.strip():
                continue
            m = UNTYPED_VAR.match(code)
            if not m:
                continue
            name = m.group("name")
            value = code.split("=", 1)[1].strip()
            if name in ALLOWED_UNTYPED or value.startswith(("load(", "preload(", "await ")):
                continue
            hits.append(f"{rel}:{i}: var {name} = (缺少类型标注: Type = )")
    rep.check("§5 全部类型标注", not hits, "; ".join(hits[:10]))


def snake_case_hits(root: Path = ROOT) -> list[str]:
    """返回命名不合规的文件（相对 root）；抽出来供 --self-test 注入临时目录。"""
    hits: list[str] = []
    for d in ["scripts", "scenes", "data", "tests", "autoload"]:
        base = root / d
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if not p.is_file() or p.suffix not in SCAN_SUFFIXES:
                continue
            if SNAKE_CASE.match(p.name):
                continue
            hits.append(p.relative_to(root).as_posix())
    return hits


def check_snake_case(rep: Report, root: Path = ROOT) -> None:
    hits = snake_case_hits(root)
    rep.check("§4 目录/文件 snake_case", not hits, "; ".join(hits[:10]))


def check_directory_layout(rep: Report) -> None:
    allowed = {"scenes", "scripts", "assets", "data", "tests", "docs"}
    missing = [d for d in allowed if not (ROOT / d).is_dir()]
    rep.check("§4 目录约定(六个目录存在)", not missing, "; ".join(missing))


LOG_TAG = re.compile(r'"\s*\[(?P<tag>[^\]]*)\]')
LOG_TAG_OK = re.compile(r"^[a-z][a-z0-9_.]*$")          # [模块] 全小写，允许点分层级
LOG_EVENT_HEAD = re.compile(r"^[A-Za-z_]")               # ] 之后必须是事件名或 key=
LOG_KV_KEY = re.compile(r"\b([A-Za-z_][A-Za-z0-9_]*)\s*=(?![=>])")
LOG_KV_KEY_OK = re.compile(r"^[a-z_][a-z0-9_]*$")        # key 全小写


def check_log_format(rep: Report, files: list[Path]) -> None:
    """§5：`[模块] 事件 key=value`。

    2026-11-15 整改：旧实现只要行内出现任意 `[...]` 就算合规（`[JUMP]`、`[Hello]`、
    `[test] %s PASS` 全都能过）。现在三条都查：
    1) 模块名必须全小写且以字母开头（`[a-z][a-z0-9_.]*`）；
    2) `]` 之后必须紧跟事件名或 `key=`，不能是空白 / 格式符 / 直接结束；
    3) 行内 `key=` 的 key 必须全小写。
    """
    hits: list[str] = []
    for p in files:
        if p.suffix != ".gd":
            continue
        rel = p.relative_to(ROOT).as_posix()
        for i, raw in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if not re.search(r"\bprint(_rich|_raw|_debug)?\s*\(", raw):
                continue
            if re.search(r"\bprint_debug\s*\(", raw) or re.search(r"\bprinterr\s*\(", raw):
                continue
            tag = LOG_TAG.search(raw)
            if tag is None:
                hits.append(f"{rel}:{i}: 缺少 [模块] 前缀 -> {raw.strip()[:80]}")
                continue
            name = tag.group("tag").strip()
            if not LOG_TAG_OK.match(name):
                hits.append(f"{rel}:{i}: 模块名 [{name}] 必须全小写 -> {raw.strip()[:80]}")
                continue
            rest = raw[tag.end():].lstrip("\"' ")
            if not rest or not LOG_EVENT_HEAD.match(rest):
                hits.append(f"{rel}:{i}: [模块] 之后缺少事件名或 key= -> {raw.strip()[:80]}")
                continue
            for key in LOG_KV_KEY.findall(raw):
                if not LOG_KV_KEY_OK.match(key):
                    hits.append(f"{rel}:{i}: key {key}= 必须全小写 -> {raw.strip()[:80]}")
                    break
    rep.check("§5 日志 [模块] 事件 key=value", not hits, "; ".join(hits[:10]))


def check_autoload_registered(rep: Report) -> None:
    """autoload/ 下的脚本必须在 project.godot [autoload] 里注册，否则就是残留脚本。"""
    base = ROOT / "autoload"
    if not base.is_dir():
        rep.check("§4 autoload 脚本均已注册", True, "")
        return
    scripts = sorted(q.stem for q in base.glob("*.gd"))
    pg = ROOT / "project.godot"
    text = pg.read_text(encoding="utf-8", errors="replace") if pg.exists() else ""
    section = re.search(r"^\[autoload\]\s*$(.*?)(?=^\[|\Z)", text, re.M | re.S)
    body = section.group(1) if section else ""
    registered = set(re.findall(r"res://autoload/([A-Za-z0-9_]+)\.gd", body))
    orphans = [name for name in scripts if name not in registered]
    rep.check("§4 autoload 脚本均已注册", not orphans, "未注册: " + ", ".join(orphans))


def check_project_settings(rep: Report) -> None:
    pg = ROOT / "project.godot"
    if not pg.exists():
        rep.check("§3 项目设置", False, "project.godot 不存在")
        return
    text = pg.read_text(encoding="utf-8", errors="replace")
    problems: list[str] = []
    w = re.search(r"window/size/viewport_width\s*=\s*(\d+)", text)
    h = re.search(r"window/size/viewport_height\s*=\s*(\d+)", text)
    if w is None or w.group(1) != "320":
        problems.append("viewport_width 应为 320")
    if h is None or h.group(1) != "180":
        problems.append("viewport_height 应为 180")
    m = re.search(r"^textures/canvas_textures/default_texture_filter\s*=\s*(\d+)\s*$", text, re.M)
    if m is None or m.group(1) not in ("0", "1"):
        problems.append("建议设置 default_texture_filter=0(最近邻)/1，保持像素清晰")
    rep.check("§3 基础分辨率 320x180", not problems, "; ".join(problems))


def check_godot_dir_ignored(rep: Report) -> None:
    gi = ROOT / ".gitignore"
    ok = gi.exists() and any(
        line.strip().rstrip("/") == ".godot" for line in gi.read_text(encoding="utf-8").splitlines()
    )
    rep.check("§8 .godot/ 被忽略", ok, ".gitignore 未忽略 .godot/")


def check_constitution_sections(rep: Report) -> None:
    if not CONSTITUTION.exists():
        rep.check("§1 宪法存在", False, str(CONSTITUTION))
        return
    text = CONSTITUTION.read_text(encoding="utf-8")
    heads = re.findall(r"^## (\d+)\. (.+)$", text, re.M)
    expected = {"1": "规则来源", "7": "工作流程", "8": "禁止事项"}
    problems: list[str] = []
    if len(heads) < 8:
        problems.append(f"仅检测到 {len(heads)} 个大节，应 >= 8")
    for num, name in expected.items():
        if (num, name) not in heads:
            problems.append(f"缺少 ## {num}. {name}")
    rep.check("§1 宪法结构完整", not problems, "; ".join(problems))


def run_self_test() -> int:
    """BUG-103 故障注入：时间戳调参快照必须判红，普通 snake_case 快照不红。"""
    tmp = Path(tempfile.mkdtemp(prefix="constitution_selftest_"))
    data = tmp / "data"
    data.mkdir()
    bad = data / "player_tuning_2026-11-28-01-02-03.tres"
    good = data / "player_tuning.tres"
    bad.write_text("[gd_resource]\n", encoding="utf-8")
    good.write_text("[gd_resource]\n", encoding="utf-8")
    hits = snake_case_hits(tmp)
    bad_flagged = "data/player_tuning_2026-11-28-01-02-03.tres" in hits
    good_flagged = "data/player_tuning.tres" in hits
    print(f"[self-test] timestamp_snapshot_flagged={bad_flagged} normal_snapshot_flagged={good_flagged} hits={hits}")
    ok = bad_flagged and not good_flagged
    print(f"[self-test] {'PASS' if ok else 'FAIL'}")
    return 0 if ok else 1


def main() -> int:
    if "--self-test" in sys.argv:
        return run_self_test()
    quiet = "--quiet" in sys.argv
    rep = Report()

    check_constitution_sections(rep)
    check_directory_layout(rep)
    files = iter_files()
    check_banned_patterns(rep, files)
    check_typed_vars(rep, files)
    check_snake_case(rep)
    check_log_format(rep, files)
    check_autoload_registered(rep)
    check_project_settings(rep)
    check_godot_dir_ignored(rep)

    if not quiet:
        print(f"宪法检查: {CONSTITUTION.relative_to(ROOT)}")
        print(f"扫描文件: {len(files)} 个")
        print("-" * 60)
        for name, ok, detail in rep.checks:
            print(f"[{'PASS' if ok else 'FAIL'}] {name}")
            if not ok and detail:
                print(f"       {detail}")
        print("-" * 60)

    if rep.problems:
        print(f"FAIL: {len(rep.problems)} 项未通过")
        for p in rep.problems:
            print(f"  - {p}")
        return 1
    print("PASS: 全部宪法检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
