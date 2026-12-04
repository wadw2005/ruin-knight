#!/usr/bin/env python3
"""tools/batch_exit_check.py — 批出口 S-03 六判据 + M3-F 三绿（--exit）。

判据（21 S-03；fail-closed，任一红 → exit 1）：
  0 插件托管   autoload/mcp_interaction_server.gd 相对 HEAD 有改动/缺失 → 红（M3-02：
             godot_run_project 启动时插件会覆盖成 vendored 版，连带 check_constitution 三项 FAIL；
             复原命令 git restore --source=HEAD --staged --worktree -- <path>，脚本不自动改树）。
  ① 体积    git diff --numstat <base>..HEAD 加和 ≤400；≤600 且 --manifest 含「overage: 理由」报备行；
             >600 → HALTED。--include-uncommitted 时改用 git diff --numstat <base>（未跟踪文件不计，由⑥兜底）。
  ② 台账区间 git diff -U0 <range> -- docs/bugs.md 的 @@ -a,b +c,d @@ 新侧行号 ⊆ --bugs-range A-B。
  ③ 旧串闭包 删除行提取派生集（路径引用含 :数字、≥5 ASCII 标识符、数字字面量），
             逐条比对 --manifest 引用清单（精确匹配或 ignore: 条目记例外）；
             violation → ③红；误报率 = violation/派生 >10% 或例外>3 条 → HALTED。
  ④ golden  subprocess compare_golden.py --json exit 0 且 stale=[]、unreliable_result=false；
             tests/golden/scene_metrics.json 的 captured_commit ∈ ancestors(HEAD)。
  ⑤ 报告原文 --report 文件里 grep 每个 --report-tokens（以 ; 或 ；分隔）。
  ⑥ 范围    git status --porcelain -uall 路径 ⊆ --admission 准入清单 ∪ open_items excused 段；越界 exit 1。
S-08：fail_count≥2 或 ①>600 → HALTED（停批拆分提示）。
--exit（M3-F 三绿 + 体积，33 §3.8）：跑 0 插件 + ①体积 + ④＋归档绿（out/logs/_manifest.json v2：
  collected_commit==HEAD 且 sha256 可复算）。①默认查 HEAD~1..HEAD；--base 可改查 base..HEAD（批出口整批）；
  400–600 需显式 --manifest 的「overage: 理由」报备，>600 → HALTED。不跑②③⑤⑥。

用法：
  py -3.12 tools/batch_exit_check.py --json --base <批基> --include-uncommitted --bugs-range 439-478 \
      --admission <准入清单> --manifest <引用清单> --report <报告> --report-tokens "a;b"
  py -3.12 tools/batch_exit_check.py --json --exit
退出码：0 = 通过；1 = 判据红/HALTED；2 = 参数错误。
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2

REPO_ROOT = Path(__file__).resolve().parents[1]
RE_PATH_TOKEN = re.compile(r"(?:docs|data|scenes|scripts|tests|tools|autoload|assets)/[\w./\-]+\.(?:py|gd|tscn|tres|md|json|cfg|txt|png)(?::\d+)?")
RE_IDENT = re.compile(r"[A-Za-z_][A-Za-z0-9_]{4,}")
RE_NUM = re.compile(r"\d+")
RE_HUNK = re.compile(r"@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@")


def run_git(root: Path, args: list[str]) -> subprocess.CompletedProcess:
    return subprocess.run(
        ["git", "-C", str(root), *args],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )


def diff_output(root: Path, spec: str, extra: list[str] | None = None) -> str:
    cmd = ["git", "-C", str(root), "diff", "-U0", spec]
    if extra:
        cmd += ["--", *extra]
    proc = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    return proc.stdout


def deleted_tokens(diff: str) -> list[str]:
    """删除行 → 派生 tokens（路径引用含 :数字、≥5 ASCII 标识符、数字字面量）。"""
    tokens: list[str] = []
    for line in diff.splitlines():
        if line.startswith("---") or line.startswith("-- ") or not line.startswith("-"):
            continue
        body = line[1:]
        tokens += RE_PATH_TOKEN.findall(body)
        tokens += RE_IDENT.findall(body)
        tokens += RE_NUM.findall(body)
    return tokens


def read_manifest(path: Path) -> tuple[set[str], list[tuple[str, str]], bool]:
    tokens: set[str] = set()
    ignores: list[tuple[str, str]] = []
    overage = False
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            s = line.strip()
            if not s or s.startswith("#"):
                continue
            if s.startswith("overage:"):
                overage = True
                continue
            if s.startswith("ignore:"):
                parts = s[len("ignore:"):].strip().split(None, 1)
                if parts:
                    ignores.append((parts[0], parts[1] if len(parts) > 1 else ""))
                continue
            tokens.add(s)
    return tokens, ignores, overage


def read_excused_paths(root: Path) -> set[str]:
    text = (root / "docs" / "open_items.md").read_text(encoding="utf-8")
    paths: set[str] = set()
    lines = text.splitlines()
    idx = None
    for n, line in enumerate(lines):
        if line.strip().startswith("## ") and "excused" in line:
            idx = n
            break
    if idx is None:
        return paths
    in_table = False
    for line in lines[idx:]:
        if line.strip().startswith("|"):
            in_table = True
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if cells and cells[0] and cells[0] != "路径" and not all(re.fullmatch(r":?-{3,}:?", c) for c in cells):
                paths.add(cells[0])
        elif in_table:
            break
    return paths


def plugin_managed_dirty(root: Path) -> list[str]:
    """插件托管文件相对 HEAD 是否改动/缺失（M3-02；空列表=干净）。

    fail-closed：git 缺失或退出码异常时同样返回问题行，不能把「无法判定」当干净。
    """
    rel = "autoload/mcp_interaction_server.gd"
    if shutil.which("git") is None:
        return [f"{rel}（找不到 git，无法核验 → fail-closed）"]
    proc = run_git(root, ["diff", "--quiet", "HEAD", "--", rel])
    if proc.returncode == 0:
        return []
    if proc.returncode == 1:
        return [f"{rel}（先 git restore --source=HEAD --staged --worktree -- {rel}）"]
    return [f"{rel}（git diff exit={proc.returncode}，无法判定 → fail-closed）"]


def volume_check(root: Path, spec: str, manifest_path: Path | None) -> tuple[list[str], bool, str]:
    """① 体积：numstat 合计 ≤400 绿；400<合计≤600 需 overage 报备；>600 → HALTED。

    manifest_path=None 表示不读报备（--exit 未显式给 --manifest 时）；git 无法判定时 fail-closed。
    """
    proc = subprocess.run(
        ["git", "-C", str(root), "diff", "--numstat", spec],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    if proc.returncode != 0:
        note = f"git diff --numstat {spec} exit {proc.returncode}，无法判定（fail-closed）"
        return [f"① {note}"], False, note
    total = 0
    for line in proc.stdout.splitlines():
        parts = line.split()
        if len(parts) >= 2 and parts[0].isdigit() and parts[1].isdigit():
            total += int(parts[0]) + int(parts[1])
    overage = False
    if manifest_path is not None:
        _, _, overage = read_manifest(manifest_path)
    fails: list[str] = []
    halted = False
    if total > 600:
        fails.append(f"① numstat 合计 {total} > 600 → HALTED")
        halted = True
    elif total > 400 and not overage:
        fails.append(f"① numstat 合计 {total} > 400 且无 overage 报备行")
    note = f"numstat 合计 {total}（{'含 overage 报备' if overage else '无 overage 报备'}）"
    return fails, halted, note


def check_batch(root: Path, args: argparse.Namespace) -> dict:
    fails: list[str] = []
    halted = False
    spec = args.base if args.include_uncommitted else f"{args.base}..HEAD"

    # 0 插件托管文件（M3-02）：窗口跑覆盖 autoload 是插件行为，必须复原再判定
    dirty_plugin = plugin_managed_dirty(root)
    if dirty_plugin:
        fails.append(f"0 插件托管文件被改动/缺失：{dirty_plugin[0]}")

    # ① 体积（与 --exit 共用 volume_check）
    volume_fails, volume_halted, volume_note = volume_check(root, spec, args.manifest)
    fails += volume_fails
    halted = halted or volume_halted
    manifest_tokens, ignores, _overage = read_manifest(args.manifest)

    # ② 台账区间
    bugs_diff = diff_output(root, spec, ["docs/bugs.md"])
    hunk_bad: list[str] = []
    hunk_count = 0
    for m in RE_HUNK.finditer(bugs_diff):
        hunk_count += 1
        new_start, new_count = int(m.group(3)), int(m.group(4) or 1)
        if not (args.bugs_range[0] <= new_start and new_start + new_count - 1 <= args.bugs_range[1]):
            hunk_bad.append(f"@@ +{new_start},{new_count} @@ 越界（允许 {args.bugs_range[0]}-{args.bugs_range[1]}）")
    if hunk_bad:
        fails.append("② docs/bugs.md hunk 越界：" + hunk_bad[0])
    bugs_note = "无 hunk" if hunk_count == 0 else f"hunk {hunk_count} 处全在区间 {args.bugs_range[0]}-{args.bugs_range[1]} 内"

    # ③ 旧串闭包 + 误报率标定
    full_diff = diff_output(root, spec)
    derived = deleted_tokens(full_diff)
    violations: list[str] = []
    ignore_used = 0
    for tok in derived:
        if tok in manifest_tokens:
            continue
        ignore_entry = next((t for t in ignores if t[0] == tok), None)
        if ignore_entry:
            ignore_used += 1
            continue
        violations.append(tok)
    rate = (len(violations) / len(derived)) if derived else 0.0
    if violations:
        fails.append(f"③ 派生集 {len(derived)} 个中 {len(violations)} 个未解释（如 {violations[0]}）")
    if rate > 0.10:
        fails.append(f"③ 误报率 {rate:.0%} > 10% → HALTED")
        halted = True
    if ignore_used > 3:
        fails.append(f"③ 例外 {ignore_used} 条 > 3 → HALTED")
        halted = True
    derive_note = f"派生 {len(derived)} 个，violation {len(violations)} 个，误报率 {rate:.0%}，例外 {ignore_used} 条"

    # ④ golden
    cmp_proc = subprocess.run(
        [sys.executable, str(root / "tools" / "compare_golden.py"), "--json"],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    if cmp_proc.returncode != 0:
        fails.append(f"④ compare_golden --json exit {cmp_proc.returncode}")
    else:
        try:
            cmp = json.loads(cmp_proc.stdout)
        except json.JSONDecodeError:
            fails.append("④ compare_golden --json 输出不可解析")
            cmp = {}
        if cmp.get("stale") or cmp.get("unreliable_result"):
            fails.append(f"④ golden 未绿：stale={cmp.get('stale')} unreliable_result={cmp.get('unreliable_result')}")
    metrics_path = root / "tests" / "golden" / "scene_metrics.json"
    cc = None
    if metrics_path.exists():
        try:
            cc = json.loads(metrics_path.read_text(encoding="utf-8")).get("captured_commit")
        except json.JSONDecodeError:
            fails.append("④ scene_metrics.json 不可解析")
    if cc:
        anc = run_git(root, ["merge-base", "--is-ancestor", cc, "HEAD"])
        if anc.returncode != 0:
            fails.append(f"④ captured_commit {cc[:10]} 不是 HEAD 祖先")
    else:
        fails.append("④ scene_metrics.json 缺 captured_commit")

    # ⑤ 报告原文
    if args.report:
        try:
            report_text = Path(args.report).read_text(encoding="utf-8")
        except OSError as exc:
            fails.append(f"⑤ 报告不可读：{exc}")
            report_text = ""
        rtokens = [t.strip() for t in re.split(r"[;；]", args.report_tokens or "") if t.strip()]
        for tok in rtokens:
            if tok not in report_text:
                fails.append(f"⑤ 报告缺 token：{tok}")
        report_note = f"tokens {len(rtokens)} 个全命中"
    else:
        report_note = "无 --report（⑤跳过）"

    # ⑥ 范围
    status_proc = run_git(root, ["status", "--porcelain", "-uall", "-z"])
    status_paths = [f[3:] for f in status_proc.stdout.split("\0") if len(f) > 3]
    admission = {s.strip() for s in args.admission.read_text(encoding="utf-8").splitlines() if s.strip() and not s.strip().startswith("#")}
    excused = read_excused_paths(root)
    out_of_scope = [p for p in status_paths if p not in admission and p not in excused]
    if out_of_scope:
        fails.append(f"⑥ 越界 {len(out_of_scope)} 个文件：{out_of_scope[0]}" + (" 等" if len(out_of_scope) > 1 else ""))
    scope_note = f"status {len(status_paths)} 个文件全在准入清单∪excused" if not out_of_scope else "有越界"

    fail_count = len(fails)
    if fail_count >= 2:
        halted = True
        fails.append(f"S-08 fail_count={fail_count} ≥ 2 → HALTED")
    ok = not fails
    return {
        "script": "batch_exit_check",
        "mode": "batch",
        "ok": ok,
        "halted": halted,
        "fail_count": fail_count,
        "fails": fails,
        "notes": {"volume": volume_note, "bugs_range": bugs_note, "derive": derive_note, "report": report_note, "scope": scope_note},
        "derived_tokens": derived,
        "exit_code": EXIT_OK if ok else EXIT_FAIL,
    }


def check_exit(root: Path, base: str | None = None, manifest_path: Path | None = None) -> dict:
    """--exit（M3-F 三绿 + 体积）：0 插件 + ①体积 + ④/G1–G3。"""
    fails: list[str] = []
    dirty_plugin = plugin_managed_dirty(root)
    if dirty_plugin:
        fails.append(f"0 插件托管文件被改动/缺失：{dirty_plugin[0]}")
    spec = f"{base}..HEAD" if base else "HEAD~1..HEAD"
    volume_fails, volume_halted, volume_note = volume_check(root, spec, manifest_path)
    fails += volume_fails
    cmp_proc = subprocess.run(
        [sys.executable, str(root / "tools" / "compare_golden.py"), "--json"],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    if cmp_proc.returncode != 0:
        fails.append(f"G2 比对绿：compare_golden --json exit {cmp_proc.returncode}")
    else:
        try:
            cmp = json.loads(cmp_proc.stdout)
        except json.JSONDecodeError:
            cmp = {}
            fails.append("G2 比对绿：compare_golden --json 输出不可解析")
        if cmp.get("stale") or cmp.get("unreliable_result"):
            fails.append(f"G2 比对绿未过：stale={cmp.get('stale')} unreliable_result={cmp.get('unreliable_result')}")
    metrics_path = root / "tests" / "golden" / "scene_metrics.json"
    cc = None
    if metrics_path.exists():
        try:
            cc = json.loads(metrics_path.read_text(encoding="utf-8")).get("captured_commit")
        except json.JSONDecodeError:
            fails.append("G1 采集绿：scene_metrics.json 不可解析")
    if cc:
        anc = run_git(root, ["merge-base", "--is-ancestor", cc, "HEAD"])
        if anc.returncode != 0:
            fails.append(f"G1 采集绿未过：captured_commit {cc[:10]} 不是 HEAD 祖先")
    else:
        fails.append("G1 采集绿：scene_metrics.json 缺 captured_commit")
    head = run_git(root, ["rev-parse", "HEAD"]).stdout.strip()
    manifest_path = root / "out" / "logs" / "_manifest.json"
    if not manifest_path.exists():
        fails.append("G3 归档绿：out/logs/_manifest.json 不存在")
    else:
        try:
            mf = json.loads(manifest_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            mf = {}
            fails.append("G3 归档绿：manifest 不可解析")
        if mf.get("version") != 2:
            fails.append(f"G3 归档绿：manifest version={mf.get('version')} 非 v2")
        if mf.get("collected_commit") != head:
            fails.append("G3 归档绿：manifest collected_commit != HEAD")
        else:
            try:
                from compare_golden import compute_logs_sha256
                recomputed = compute_logs_sha256(root / "out" / "logs")
            except (ImportError, OSError) as exc:
                recomputed = None
                fails.append(f"G3 归档绿：sha256 复算失败：{exc}")
            if recomputed is not None and recomputed != mf.get("sha256"):
                fails.append(f"G3 归档绿：sha256 复算 {recomputed[:12]} != manifest {str(mf.get('sha256'))[:12]}")
    ok = not fails
    return {
        "script": "batch_exit_check",
        "mode": "exit",
        "ok": ok,
        "halted": volume_halted,
        "fails": fails,
        "notes": {"volume": volume_note},
        "exit_code": EXIT_OK if ok else EXIT_FAIL,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="批出口 S-03 六判据 + M3-F 三绿（21 S-03 / 33 §3.8）")
    parser.add_argument("--json", action="store_true", help="输出 JSON")
    parser.add_argument("--quiet", action="store_true", help="只输出错误")
    parser.add_argument("--self-test", action="store_true", help="运行注入自检")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="仓库根（默认脚本上两级）")
    parser.add_argument("--base", default=None, help="批基 commit（--exit 模式可省略；给了则体积查 base..HEAD）")
    parser.add_argument("--include-uncommitted", action="store_true", help="diff 含未提交工作树改动")
    parser.add_argument("--admission", type=Path, default=None, help="本批准入清单（每行一个路径，# 注释）")
    parser.add_argument("--bugs-range", default="439-478", help="本批 docs/bugs.md 允许区间 A-B")
    parser.add_argument("--manifest", type=Path, default=None, help="本批引用清单（token/ignore:/overage:）；--exit 省略则不读 overage 报备")
    parser.add_argument("--report", default=None, help="本批报告文件（⑤ token 对账）")
    parser.add_argument("--report-tokens", default="", help="报告必须含有的 tokens（; 或 ；分隔）")
    parser.add_argument("--exit", dest="exit_mode", action="store_true", help="M3-F 三绿模式")
    args = parser.parse_args(argv)

    if args.self_test:
        return self_test()

    if args.exit_mode:
        result = check_exit(args.root, args.base, args.manifest)
    else:
        if not args.base:
            print("[batch_exit_check] batch 模式必须给 --base", file=sys.stderr)
            if args.json:
                print(json.dumps({"script": "batch_exit_check", "ok": False, "error": "missing --base", "exit_code": EXIT_ARGS}, ensure_ascii=False))
            return EXIT_ARGS
        if args.manifest is None:
            # 保持 batch 模式历史默认（b2-t49 引用清单）；--exit 模式不设默认，避免误读旧报备
            args.manifest = Path("out/exec-m1m2-fix/b2-t49-manifest.txt")
        if not args.admission:
            print("[batch_exit_check] batch 模式必须给 --admission", file=sys.stderr)
            if args.json:
                print(json.dumps({"script": "batch_exit_check", "ok": False, "error": "missing --admission", "exit_code": EXIT_ARGS}, ensure_ascii=False))
            return EXIT_ARGS
        try:
            a, b = args.bugs_range.split("-")
            args.bugs_range = (int(a), int(b))
        except ValueError:
            print("[batch_exit_check] --bugs-range 需 A-B", file=sys.stderr)
            return EXIT_ARGS
        result = check_batch(args.root, args)

    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    elif not args.quiet:
        for f in result["fails"]:
            print("[FAIL] " + f)
        print("batch_exit_check：" + ("通过" if result["ok"] else ("HALTED/红" if result.get("halted") else "有红")))
    return result["exit_code"]


# ---------------------------------------------------------------- self-test

OPEN_ITEMS_GREEN = """## 3. excused 段（MF-04 excused_paths）

| 路径 | 理由 | 批准人 |
|---|---|---|
%s
## 4. 未处置项表

| ID | 状态 | batch | owner | opened_at | deadline | audit_link | risk |
|---|---|---|---|---|---|---|---|
| U-01 | blocked | 无（随 RK-033） | repair-tech | 2026-12-01 | RK-033 收口时点 | ledger §3 U-01 裁定行 | M10 不阻塞 M3 |
"""

STUB_CMP = """import hashlib, json, os, sys
from pathlib import Path

def compute_logs_sha256(logs: Path) -> str:
    hasher = hashlib.sha256()
    for log in sorted(logs.glob("*.log")):
        hasher.update(log.name.encode("utf-8"))
        hasher.update(b"\\0")
        hasher.update(log.read_bytes())
        hasher.update(b"\\0")
    return hasher.hexdigest()

if __name__ == "__main__":
    if os.environ.get("BEC_STALE") == "1":
        print(json.dumps({"checked": 539, "diffs": [], "new_metrics": 0, "new_scenes": 0, "stale": ["s1"], "change_scope": [], "unreliable_result": False}))
        sys.exit(2)
    print(json.dumps({"checked": 539, "diffs": [], "new_metrics": 0, "new_scenes": 0, "stale": [], "change_scope": [], "unreliable_result": False}))
    sys.exit(0)
"""


def git(root: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, encoding="utf-8", errors="replace")


def make_repo(root: Path) -> tuple[str, str]:
    """建 fixture git 仓库（bugs.md 行 1-4 说明、5-10 为 §9 区）。返回 (base, head)。"""
    git(root, "init", "-q", "-b", "main", ".")
    git(root, "config", "user.email", "t@t")
    git(root, "config", "user.name", "t")
    (root / "docs").mkdir()
    (root / "tools").mkdir()
    (root / "tests" / "golden").mkdir(parents=True)
    (root / "out" / "logs").mkdir(parents=True)
    bugs = ["# bugs"] + [f"填充行 {i}" for i in range(1, 4)] + ["## 9. 机制登记"] + [f"机制行 {i}" for i in range(6, 11)] + [f"后段 {i}" for i in range(11, 13)]
    bugs[7] = "机制行 8 run_checks_legacy 项"
    (root / "docs" / "bugs.md").write_text("\n".join(bugs) + "\n", encoding="utf-8")
    (root / "docs" / "open_items.md").write_text(OPEN_ITEMS_GREEN % "", encoding="utf-8")
    (root / "tools" / "compare_golden.py").write_text(STUB_CMP, encoding="utf-8")
    (root / "out" / "logs" / "s1.log").write_text("scene=s1 checked=100\n", encoding="utf-8")
    git(root, "add", "-A")
    git(root, "commit", "-qm", "base")
    base = git(root, "rev-parse", "HEAD").stdout.strip()
    (root / "tests" / "golden" / "scene_metrics.json").write_text(
        json.dumps({"captured_at": "2026-12-01", "captured_commit": base, "captured_dirty": [], "note": "", "previous_captured_commit": "", "scenes": {}}),
        encoding="utf-8",
    )
    git(root, "add", "-A")
    git(root, "commit", "-qm", "metrics")
    head = git(root, "rev-parse", "HEAD").stdout.strip()
    return base, head


def write_exit_manifest(root: Path, head: str) -> None:
    """写 out/logs/_manifest.json v2（sha256 与 compare_golden.compute_logs_sha256 同口径）。"""
    import hashlib
    logs_dir = root / "out" / "logs"
    hasher = hashlib.sha256()
    names: list[str] = []
    for log in sorted(logs_dir.glob("*.log")):
        names.append(log.name)
        hasher.update(log.name.encode("utf-8"))
        hasher.update(b"\0")
        hasher.update(log.read_bytes())
        hasher.update(b"\0")
    (logs_dir / "_manifest.json").write_text(json.dumps({
        "version": 2, "collected_commit": head,
        "collected_at": "2026-12-01T00:00:00", "scenes": names,
        "sha256": hasher.hexdigest(),
    }), encoding="utf-8")


def commit_bugs(root: Path, old: str, new: str, msg: str) -> None:
    bugs_path = root / "docs" / "bugs.md"
    text = bugs_path.read_text(encoding="utf-8")
    if old not in text:
        raise RuntimeError(f"fixture 缺替换锚点：{old}")
    bugs_path.write_text(text.replace(old, new, 1), encoding="utf-8")
    git(root, "add", "-A")
    git(root, "commit", "-qm", msg)


def run_st_case(root: Path, argv: list[str], env_extra: dict[str, str] | None = None) -> int:
    import os
    saved = {}
    for k, v in (env_extra or {}).items():
        saved[k] = os.environ.get(k)
        os.environ[k] = v
    try:
        proc = subprocess.run(
            [sys.executable, str(REPO_ROOT / "tools" / "batch_exit_check.py"), "--json", *argv],
            capture_output=True, text=True, encoding="utf-8", errors="replace",
        )
        return proc.returncode
    finally:
        for k, v in saved.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v


def run_st_case_capture(root: Path, argv: list[str]) -> tuple[int, str]:
    proc = subprocess.run(
        [sys.executable, str(REPO_ROOT / "tools" / "batch_exit_check.py"), "--json", *argv],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    return proc.returncode, proc.stdout


def self_test() -> int:
    results: list[tuple[str, bool, str]] = []

    def case(name: str, want: int, got: int, note: str = ""):
        ok = got == want
        results.append((name, ok, f"want {want} got {got} {note}"))
        print(("PASS " if ok else "[FAIL] ") + f"case {name}: want exit {want}, got {got} {note}")

    def case_bool(name: str, ok: bool, note: str = ""):
        results.append((name, ok, note))
        print(("PASS " if ok else "[FAIL] ") + f"case {name}: {note}")

    def aux_of(root: Path) -> Path:
        p = root.parent / "aux"
        p.mkdir(exist_ok=True)
        return p

    MANIFEST_GREEN = "8\nrun_checks_legacy\n"

    # 1 全绿（提交形态，base..HEAD）
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        commit_bugs(root, "机制行 8 run_checks_legacy 项", "机制行 8 修订", "c2")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text(MANIFEST_GREEN, encoding="utf-8")
        (aux / "report.txt").write_text("26/26 exit 0\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt"), "--report", str(aux / "report.txt"), "--report-tokens", "26/26;exit 0"])
        case("全绿（提交形态）", 0, got)

    # 2 越界文件注入（未提交改动 + 未跟踪 stray.txt）
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        bugs_path = root / "docs" / "bugs.md"
        bugs_path.write_text(bugs_path.read_text(encoding="utf-8").replace("机制行 8 run_checks_legacy 项", "机制行 8 修订", 1), encoding="utf-8")
        (root / "stray.txt").write_text("越界\n", encoding="utf-8")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--include-uncommitted", "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("越界文件注入", 1, got)

    # 3 ① 超 400 无报备（450 行纯中文新文件，无删除行派生 token，不触 bugs.md）
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        (root / "docs" / "big.md").write_text("\n".join("填充行甲" for _ in range(450)), encoding="utf-8")
        git(root, "add", "-A")
        git(root, "commit", "-qm", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/big.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("①超400无报备", 1, got)

    # 4 ① overage 报备 → 通过
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        (root / "docs" / "big.md").write_text("\n".join("填充行甲" for _ in range(450)), encoding="utf-8")
        git(root, "add", "-A")
        git(root, "commit", "-qm", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/big.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("overage: 批内重建\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("①overage报备", 0, got)

    # 5 ② 越界（改行 2）
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        commit_bugs(root, "填充行 1", "填充行 1x", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("填充\n1\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("②越界", 1, got)

    # 6 ③ 未解释
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        commit_bugs(root, "机制行 8 run_checks_legacy 项", "机制行 8 修订", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("③未解释", 1, got)

    # 7 ③ ignore 1 条 → 通过
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        commit_bugs(root, "机制行 8 run_checks_legacy 项", "机制行 8 修订", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("8\nignore: run_checks_legacy 批内豁免\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("③ignore1条", 0, got)

    # 8 ③ 例外 >3 → HALTED
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        bugs_path = root / "docs" / "bugs.md"
        bugs_path.write_text(bugs_path.read_text(encoding="utf-8").replace("机制行 8 run_checks_legacy 项", "机制行 8 alpha_one beta_two gamma_three delta_four", 1), encoding="utf-8")
        git(root, "add", "-A")
        git(root, "commit", "-qm", "c2")
        commit_bugs(root, "机制行 8 alpha_one beta_two gamma_three delta_four", "机制行 8 修订", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("8\nignore: alpha_one 理由\nignore: beta_two 理由\nignore: gamma_three 理由\nignore: delta_four 理由\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("③例外>3 HALTED", 1, got)

    # 9 ③ 误报率 >10% → HALTED
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        bugs_path = root / "docs" / "bugs.md"
        bugs_path.write_text(bugs_path.read_text(encoding="utf-8").replace("机制行 8 run_checks_legacy 项", "机制行 8 alpha_one beta_two gamma_three delta_four omega_five", 1), encoding="utf-8")
        git(root, "add", "-A")
        git(root, "commit", "-qm", "c2")
        commit_bugs(root, "机制行 8 alpha_one beta_two gamma_three delta_four omega_five", "机制行 8 修订", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("8\nalpha_one\nbeta_two\ngamma_three\ndelta_four\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("③误报率 HALTED", 1, got)

    # 10 ④ stale
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        commit_bugs(root, "机制行 8 run_checks_legacy 项", "机制行 8 修订", "c2")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text(MANIFEST_GREEN, encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")], env_extra={"BEC_STALE": "1"})
        case("④stale", 1, got)

    # 11 ⑤ token 缺
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        commit_bugs(root, "机制行 8 run_checks_legacy 项", "机制行 8 修订", "c2")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text(MANIFEST_GREEN, encoding="utf-8")
        (aux / "report.txt").write_text("26/26\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt"), "--report", str(aux / "report.txt"), "--report-tokens", "26/26;exit 0"])
        case("⑤token缺", 1, got)

    # 12 --exit 全绿
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        write_exit_manifest(root, head)
        got = run_st_case(root, ["--root", str(root), "--exit"])
        case("--exit全绿", 0, got)

    # 13 --exit G3 sha256 篡改
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        (root / "out" / "logs" / "_manifest.json").write_text(json.dumps({
            "version": 2, "collected_commit": head,
            "collected_at": "2026-12-01T00:00:00", "scenes": ["s1"],
            "sha256": "f" * 64,
        }), encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--exit"])
        case("--exit sha256篡改", 1, got)

    # 14 ⑥ excused 放行（未跟踪 stray.txt 在 excused 段）
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        (root / "docs" / "open_items.md").write_text(OPEN_ITEMS_GREEN % "| stray.txt | 理由 | Captain |", encoding="utf-8")
        bugs_path = root / "docs" / "bugs.md"
        bugs_path.write_text(bugs_path.read_text(encoding="utf-8").replace("机制行 8 run_checks_legacy 项", "机制行 8 修订", 1), encoding="utf-8")
        (root / "stray.txt").write_text("越界\n", encoding="utf-8")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\ndocs/open_items.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text(MANIFEST_GREEN, encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--include-uncommitted", "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt")])
        case("⑥excused放行", 0, got)

    # 15 ②⑤ 双红 → HALTED
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        commit_bugs(root, "填充行 1", "填充行 1x", "c3")
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        (aux / "manifest.txt").write_text("1\n", encoding="utf-8")
        (aux / "report.txt").write_text("", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--base", base, "--bugs-range", "5-10", "--admission", str(aux / "admission.txt"), "--manifest", str(aux / "manifest.txt"), "--report", str(aux / "report.txt"), "--report-tokens", "missing_token"])
        case("②⑤双红HALTED", 1, got)

    # 16 缺 --base → exit 2
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        aux = aux_of(root)
        (aux / "admission.txt").write_text("docs/bugs.md\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--admission", str(aux / "admission.txt")])
        case("缺--base exit2", 2, got)

    # 17 --exit ① 超 400 无报备 → 红
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        (root / "docs" / "big.md").write_text("\n".join("填充行乙" for _ in range(450)), encoding="utf-8")
        git(root, "add", "-A")
        git(root, "commit", "-qm", "c17")
        write_exit_manifest(root, git(root, "rev-parse", "HEAD").stdout.strip())
        got = run_st_case(root, ["--root", str(root), "--exit"])
        case("--exit超400无报备", 1, got)

    # 18 --exit ① 超 400 有 overage 报备 → 绿
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        (root / "docs" / "big.md").write_text("\n".join("填充行乙" for _ in range(450)), encoding="utf-8")
        git(root, "add", "-A")
        git(root, "commit", "-qm", "c18")
        write_exit_manifest(root, git(root, "rev-parse", "HEAD").stdout.strip())
        aux = aux_of(root)
        (aux / "manifest_overage.txt").write_text("overage: 单文件体量必需\n", encoding="utf-8")
        got = run_st_case(root, ["--root", str(root), "--exit", "--manifest", str(aux / "manifest_overage.txt")])
        case("--exit超400有报备", 0, got)

    # 19 --exit ① >600 → HALTED
    with tempfile.TemporaryDirectory(prefix="bec_st_") as td:
        root = Path(td)
        base, head = make_repo(root)
        (root / "docs" / "huge.md").write_text("\n".join("填充行丙" for _ in range(650)), encoding="utf-8")
        git(root, "add", "-A")
        git(root, "commit", "-qm", "c19")
        write_exit_manifest(root, git(root, "rev-parse", "HEAD").stdout.strip())
        got, out = run_st_case_capture(root, ["--root", str(root), "--exit"])
        case_bool("--exit超600HALTED", got == 1 and '"halted": true' in out, f"exit {got}")

    passed = sum(1 for _, ok, _ in results if ok)
    total = len(results)
    print(f"batch_exit_check self-test: {passed}/{total}")
    return EXIT_OK if passed == total else EXIT_FAIL


if __name__ == "__main__":
    raise SystemExit(main())
