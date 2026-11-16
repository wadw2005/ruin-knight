#!/usr/bin/env python3
"""数据契约自检（ruin-knight）：gameplay 数值只能来自 data/*.tres。

为什么需要
----------
宪法 §5 要求「一切 gameplay 数值只来自 data/ 下 .tres」，但这条一直只是口头规则：
BUG-014（player_tuning 14 个值没落盘，跑的是脚本默认值）、BUG-015（prop_def 默认
16x16 把「没填」伪装成合法值）、BUG-016（Rect2 默认非空）都是同一个坑的不同表现。
资源脚本里的非空默认值会让「忘记填 .tres」静默变成「用了脚本里的数字」，本脚本把它
变成门禁可判。

检查项
------
A. scripts/resources/*.gd 里每个 @export 的默认值必须为空：0 / 0.0 / "" / false /
   Vector2.ZERO 这类 .ZERO / Rect2() 或全零 Rect2 / 全透明 Color / [] 空数组。
   枚举哨兵（"none"、"body" 等）无法用 0 表达，逐条登记在 tools/data_contract_allow.txt，
   登记后从判据 A 豁免；白名单条目必须命中真实字段，否则同样 FAIL（白名单不许烂）。
B. data/ 下每个 .tres 的资源块（[resource] 与 [sub_resource]）按其
   script = ExtResource("id") 找到脚本，脚本里标了 ## @required 的字段必须在块内出现
   键——判据只看「键存在」，写 0 也算填了（数值来自 .tres，而非脚本默认值）。
   悬空 script 引用（id 不存在）直接 FAIL，不许 continue 静默跳过。
C. 结构完整性：资源脚本 0 个 ## @required 视为 FAIL（否则判据 B 对它是空转）；
   data/ 下没有任何可判块、或 scripts/resources 下没有脚本 → exit 2（判定没做成）。
D. --self-test：在 tempfile fixture 上复验上面三条会红会绿——S0 合法仓必须 exit 0
   （证明不是恒红），S1 非空默认值 / S2 缺必填字段 / S3 悬空 script / S5 白名单烂
   必须 exit 1，S4 空目录必须 exit 2（空集不算通过）。

退出码: 0 = 通过; 1 = 有违约; 2 = 环境错误（没有可判对象）。
"""
from __future__ import annotations

import argparse
import contextlib
import io
import json
import re
import sys
import tempfile
from pathlib import Path

EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2
RESOURCE_DIR = "scripts/resources"
DATA_DIR = "data"
ALLOW_FILE = "tools/data_contract_allow.txt"

SCRIPT_REF_RE = re.compile(r"^script\s*=\s*ExtResource\(\s*\"([^\"]+)\"\s*\)\s*$")
# ext_resource 行里取 id 必须带前导空白：uid="uid://..." 内部也含子串 id="，漏掉空格就会
# 把 uid 截成资源 id，判据 B 随即静默错配（计划点名不许犯）。
EXT_ID_RE = re.compile(r"(?<!\S)id=\"([^\"]+)\"")
EXT_PATH_RE = re.compile(r"(?<!\S)path=\"res://([^\"]+)\"")
BLOCK_RE = re.compile(r"^\[(sub_resource|resource)\b")
GD_VAR_RE = re.compile(r"^@export[^\n]*?\bvar\s+(\w+)\s*:\s*([^=\n]+?)\s*(?:=\s*(.+?))?\s*$")
NUM_RE = re.compile(r"^[-+]?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?$")
ZERO_RE = re.compile(r"^[A-Za-z_][\w]*\.ZERO$")
RECT_EMPTY_RE = re.compile(r"^Rect2i?\(\s*\)$")
RECT_NUM_RE = re.compile(r"^Rect2i?\(\s*([^)]*)\)$")
COLOR_RE = re.compile(r"^Color\(\s*([^)]*)\)$")
REQUIRED_MARK_RE = re.compile(r"^##\s+@required(?:$|\s)")


def is_empty_default(text: str) -> bool:
    """@export 默认值是否等于「没填」。只认零值，不认语义。"""
    t = text.strip()
    if not t or t == "null":
        return True
    if t in ("false", "true"):
        return t == "false"
    if t.startswith('"') and t.endswith('"'):
        return t.strip('"') == ""
    if NUM_RE.match(t):
        return float(t) == 0.0
    if ZERO_RE.match(t) or RECT_EMPTY_RE.match(t):
        return True
    if t in ("[]", "{}") or re.match(r"^(?:Array|Dictionary)\[[^\]]*\]\(\s*\)$", t):
        return True
    if t.startswith("Packed") and t.endswith("()"):
        return True
    m = RECT_NUM_RE.match(t)
    if m:
        nums = [p.strip() for p in m.group(1).split(",") if p.strip()]
        return len(nums) == 4 and all(NUM_RE.match(n) and float(n) == 0.0 for n in nums)
    m = COLOR_RE.match(t)
    if m:
        inner = m.group(1).strip()
        if inner.startswith('"') and inner.endswith('"'):
            hexv = inner.strip('"')
            return len(hexv) == 8 and hexv[-2:].lower() == "00"
        nums = [p.strip() for p in inner.split(",") if p.strip()]
        return len(nums) == 4 and all(NUM_RE.match(n) and float(n) == 0.0 for n in nums)
    return False


def read_allow(root: Path) -> tuple[set[str], list[str]]:
    """返回 (豁免字段集合, 说明行)。说明行只用于报错定位。"""
    path = root / ALLOW_FILE
    if not path.is_file():
        return set(), []
    allow: set[str] = set()
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip()
        if line:
            allow.add(line)
    return allow, []


def scan_script(path: Path) -> tuple[list[tuple[int, str, str, str]], set[str]]:
    """解析一个资源脚本，返回 ([(行号, 字段, 默认值, 字段名)], 必填字段集合)。"""
    exports: list[tuple[int, str, str, str]] = []
    required: set[str] = set()
    pending = False
    for i, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.rstrip()
        stripped = line.strip()
        if stripped.startswith("##"):
            ## 只认行首的标记行；注释句子里提到 @required 不算（BUG-101：文档措辞能改坏门禁）。
            if REQUIRED_MARK_RE.match(stripped):
                pending = True
            continue
        if stripped.startswith("#") or not stripped:
            continue
        m = GD_VAR_RE.match(line)
        if m:
            name = m.group(1)
            default = (m.group(3) or "").strip()
            exports.append((i, name, default, m.group(2).strip()))
            if pending:
                required.add(name)
        pending = False
    return exports, required


def parse_tres(path: Path) -> tuple[dict[str, str], list[dict[str, object]]]:
    """解析 .tres：返回 (ext_id -> 脚本相对路径, 资源块列表)。"""
    exts: dict[str, str] = {}
    blocks: list[dict[str, object]] = []
    cur: dict[str, object] | None = None
    for i, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.rstrip()
        if line.startswith("[ext_resource"):
            mid = EXT_ID_RE.search(line)
            mpath = EXT_PATH_RE.search(line)
            if mid and mpath and 'type="Script"' in line:
                exts[mid.group(1)] = mpath.group(1)
            continue
        if BLOCK_RE.match(line):
            cur = {"line": i, "script_id": None, "keys": set()}
            blocks.append(cur)
            continue
        if cur is None:
            continue
        m = SCRIPT_REF_RE.match(line)
        if m:
            cur["script_id"] = m.group(1)
            continue
        key = re.match(r"^([A-Za-z_]\w*)\s*=", line)
        if key:
            cur["keys"].add(key.group(1))  # type: ignore[union-attr]
    return exts, blocks


# --------------------------------------------------------------- --self-test

SELF_TEST_SCRIPT = """extends Resource
## @required
@export var max_speed: float = 0.0
"""

SELF_TEST_TRES = """[gd_resource type="Resource" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/resources/t_res.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
max_speed = 90.0
"""

## BUG-101：注释句子里出现 @required 不算标记，只有行首 ## @required 才算。
SELF_TEST_SCRIPT_MARKER_WORD = """extends Resource
## @required
@export var b: String = ""

## 这个字段没有必填标记，注释里提到 @required 也不该生效
@export var a: String = ""
"""

SELF_TEST_TRES_MARKER_WORD = """[gd_resource type="Resource" load_steps=2 format=3]

[ext_resource type="Script" path="res://scripts/resources/t_res.gd" id="1_t"]

[resource]
script = ExtResource("1_t")
b = ""
"""

SELF_TEST_TRES_DANGLING = SELF_TEST_TRES + """
[sub_resource type="Resource" id="2_bad"]
script = ExtResource("99_missing")
"""


def _make_fixture(base: Path, script: str, tres: str, allow: str = "") -> Path:
    """造最小仓库（判据 A/B 只要 scripts/resources + data 两目录）。"""
    (base / RESOURCE_DIR).mkdir(parents=True)
    (base / DATA_DIR).mkdir(parents=True)
    (base / RESOURCE_DIR / "t_res.gd").write_text(script, encoding="utf-8")
    (base / DATA_DIR / "t_data.tres").write_text(tres, encoding="utf-8")
    if allow:
        (base / ALLOW_FILE).parent.mkdir(parents=True, exist_ok=True)
        (base / ALLOW_FILE).write_text(allow, encoding="utf-8")
    return base


def _capture(root: Path, expect: int, needle: str) -> tuple[bool, str]:
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = main(["--root", str(root)])
    hit = not needle or needle in (out.getvalue() + err.getvalue())
    return code == expect and hit, f"expect={expect} got={code} needle={'hit' if hit else 'miss'}"


def run_self_test() -> int:
    """判据必须会红也会绿：0 匹配不算通过（S0 反例），空集不算通过（S4）。"""
    cases = [
        ("S0", 0, "PASS: data_contract", SELF_TEST_SCRIPT, SELF_TEST_TRES, ""),
        ("S1", 1, "默认值非空（90.0）", SELF_TEST_SCRIPT.replace(": float = 0.0", ": float = 90.0"), SELF_TEST_TRES, ""),
        ("S2", 1, "缺必填字段 max_speed", SELF_TEST_SCRIPT, SELF_TEST_TRES.replace("max_speed = 90.0\n", ""), ""),
        ("S3", 1, "悬空", SELF_TEST_SCRIPT, SELF_TEST_TRES_DANGLING, ""),
        ("S5", 1, "白名单不许烂", SELF_TEST_SCRIPT, SELF_TEST_TRES, "t_res.ghost\n"),
        ("S6", 0, "PASS: data_contract", SELF_TEST_SCRIPT_MARKER_WORD, SELF_TEST_TRES_MARKER_WORD, ""),
    ]
    fails = 0
    for name, expect, needle, script, tres, allow in cases:
        with tempfile.TemporaryDirectory(prefix="dc_selftest_") as tmp:
            ok, detail = _capture(_make_fixture(Path(tmp), script, tres, allow), expect, needle)
        fails += 0 if ok else 1
        print(f"[self-test] case={name} {'ok' if ok else 'FAIL'} {detail}")
    with tempfile.TemporaryDirectory(prefix="dc_selftest_") as tmp:
        ok, detail = _capture(Path(tmp), EXIT_ARGS, "环境错误")
    fails += 0 if ok else 1
    print(f"[self-test] case=S4 {'ok' if ok else 'FAIL'} {detail}")
    print(f"[self-test] result pass={7 - fails} fail={fails}")
    return EXIT_OK if fails == 0 else EXIT_FAIL


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(prog="check_data_contract.py", description="数据契约自检（数值只来自 data/*.tres）")
    p.add_argument("--root", default=None, help="仓库根目录（默认脚本上一级）")
    p.add_argument("--quiet", action="store_true", help="只输出结论行")
    p.add_argument("--json", action="store_true", help="输出 JSON 报告")
    p.add_argument("--self-test", action="store_true", help="用 tempfile fixture 复验判据会红会绿（不扫真仓）")
    args = p.parse_args(list(argv) if argv is not None else None)
    if args.self_test:
        return run_self_test()

    root = Path(args.root).resolve() if args.root else Path(__file__).resolve().parent.parent
    scripts_dir = root / RESOURCE_DIR
    data_dir = root / DATA_DIR
    if not scripts_dir.is_dir() or not data_dir.is_dir():
        print(f"[data_contract] 环境错误：缺 {RESOURCE_DIR}/ 或 {DATA_DIR}/（root={root}）", file=sys.stderr)
        return EXIT_ARGS

    problems: list[str] = []
    allow, _ = read_allow(root)
    hit_allow: set[str] = set()
    gd_files = sorted(scripts_dir.glob("*.gd"))
    if not gd_files:
        print(f"[data_contract] 环境错误：{RESOURCE_DIR}/ 下没有 .gd", file=sys.stderr)
        return EXIT_ARGS

    required_map: dict[str, set[str]] = {}
    export_total = 0
    for gd in gd_files:
        rel = gd.relative_to(root).as_posix()
        exports, required = scan_script(gd)
        required_map[rel] = required
        if not required:
            problems.append(f"{rel}: 没有 ## @required 标记（判据 B 会对它空转）")
        stem = gd.stem
        for ln, name, default, _type in exports:
            export_total += 1
            token = f"{stem}.{name}"
            if token in allow:
                hit_allow.add(token)
                continue
            if not is_empty_default(default):
                problems.append(f"{rel}:{ln}: @export {name} 默认值非空（{default}）——数值必须来自 data/*.tres")

    tres_files = sorted(data_dir.rglob("*.tres"))
    tres_files = [f for f in tres_files if f.suffix == ".tres"]
    block_total = 0
    checked_blocks = 0
    for tres in tres_files:
        rel = tres.relative_to(root).as_posix()
        exts, blocks = parse_tres(tres)
        for blk in blocks:
            sid = blk["script_id"]
            if sid is None:
                continue
            block_total += 1
            script_rel = exts.get(str(sid))
            if script_rel is None:
                problems.append(f"{rel}:{blk['line']}: script=ExtResource(\"{sid}\") 悬空（ext_resource 里没有这个 id）")
                continue
            required = required_map.get(script_rel)
            if required is None:
                continue  # 非 scripts/resources 的脚本不参与判据 B
            checked_blocks += 1
            keys = blk["keys"]
            for field in sorted(required):
                if field not in keys:  # type: ignore[operator]
                    problems.append(f"{rel}:{blk['line']}: 缺必填字段 {field}（脚本 {script_rel} 标了 ## @required）")

    for token in sorted(allow - hit_allow):
        problems.append(f"{ALLOW_FILE}: 豁免条目 {token} 未命中任何非空默认值（白名单不许烂）")

    if checked_blocks == 0:
        print(f"[data_contract] 环境错误：data/ 下没有可判的资源块（tres={len(tres_files)}）", file=sys.stderr)
        return EXIT_ARGS

    a_fields = export_total
    ok = not problems
    if args.json:
        print(json.dumps({
            "ok": ok,
            "judgement_a": {"scripts": len(gd_files), "exports": a_fields, "allow": sorted(allow)},
            "judgement_b": {"tres": len(tres_files), "blocks": block_total, "checked": checked_blocks},
            "problems": problems,
        }, ensure_ascii=False, indent=2))
        return EXIT_OK if ok else EXIT_FAIL

    print(f"[data_contract] A 默认值: {len(gd_files)} 个资源脚本 / {a_fields} 个 @export，豁免 {len(hit_allow)} 条")
    print(f"[data_contract] B 必填: {len(tres_files)} 个 .tres / {block_total} 个资源块，核 {checked_blocks} 个")
    if problems:
        for line in problems:
            print(f"  FAIL {line}")
        print(f"FAIL: data_contract 违约 {len(problems)} 项")
        return EXIT_FAIL
    print("PASS: data_contract 默认值全空 + 必填字段全在 data/*.tres")
    return EXIT_OK


if __name__ == "__main__":
    sys.exit(main())
