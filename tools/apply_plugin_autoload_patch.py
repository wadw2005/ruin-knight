#!/usr/bin/env python3
"""tools/apply_plugin_autoload_patch.py — 本机补丁：让 DSH godot-bridge 插件保留项目自持的 autoload fork（M3-02）。

背景：插件 plugin/godot-bridge.mjs 的 ensureInteractionAutoload() 在每次 godot_run_project /
godot_command 自启动前，把 <project>/autoload/mcp_interaction_server.gd 与插件自带的 vendored
副本逐字节比较，不同就整份覆盖。本仓库该文件是合规 fork（print_debug→print、类型标注、
ParallaxBackground→Parallax2D），因此每次窗口采集都被覆盖，check_constitution 立刻红 3 项
（docs/open_items.md M3-02；docs/backlog.md S0 第 0 步）。

本脚本把插件那段比较改成：项目 fork 自带 marker，且 marker 里的 vendored-sha 与 vendored
autoload 的实际 sha256 前 8 位一致 → 跳过覆盖（插件返回 status="project-fork"）；其余情况
（无 marker / sha 过期 / 未打补丁）保持原样覆盖 → 仓库门禁红，属 fail-closed，不会静默保留
过期 fork。

marker 形态（写在 autoload/mcp_interaction_server.gd 头部注释）：
  project-fork: ruin-knight vendored-sha=<vendored mcp_interaction_server.gd 的 sha256 前 8 位>

用法：
  py -3.12 tools/apply_plugin_autoload_patch.py --check        # 只校验，不写盘
  py -3.12 tools/apply_plugin_autoload_patch.py --apply        # 打补丁（插件目录需可写）
  py -3.12 tools/apply_plugin_autoload_patch.py --revert       # 按块反替换撤销（不依赖备份）
  py -3.12 tools/apply_plugin_autoload_patch.py --emit-patch   # 生成审计用 diff 到 tools/patches/
  py -3.12 tools/apply_plugin_autoload_patch.py --apply --plugin-dir <godot-bridge 目录>

插件升级/重装后 .mjs 会被打回原样 → 重跑 --apply；若 vendored autoload 也变了，脚本会因
marker sha 不符而 exit 1，必须先重新 fork 并抬 marker（不许跳过校验）。

退出码：0 = 通过 / 已打 / 已撤；1 = 校验失败（锚点不匹配、marker 与 vendored sha 不符、写后自检失败）；2 = 参数或环境错误。
"""
from __future__ import annotations

import argparse
import difflib
import hashlib
import os
import re
import shutil
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
MJS_REL = Path("plugin/godot-bridge.mjs")
VENDORED_REL = Path("plugin/mcp_interaction_server.gd")
PATCH_REL = Path("tools/patches")
PROJECT_AUTOLOAD_REL = Path("autoload/mcp_interaction_server.gd")
PATCH_MARKER = "// ruin-knight patch: keep project autoload fork"
MARKER_RE = re.compile(r"project-fork: ruin-knight vendored-sha=([0-9a-f]{8,64})")

OLD_IMPORT = "import { readFileSync, existsSync } from 'node:fs'"
NEW_IMPORT = "import { readFileSync, existsSync } from 'node:fs'\r\nimport { createHash } from 'node:crypto'"

OLD_BLOCK = "      const existing = await readProjectFile(projectPath, 'autoload/mcp_interaction_server.gd')\r\n      let outcome = 'ok'\r\n      if (existing === null) {\r\n        outcome = 'fixed'\r\n      } else if (existing !== text) {\r\n        outcome = 'upgraded'\r\n      }\r\n      if (existing === null || existing !== text) {\r\n        await writeProjectFile(projectPath, 'autoload/mcp_interaction_server.gd', text)\r\n      }"
NEW_BLOCK = "      const existing = await readProjectFile(projectPath, 'autoload/mcp_interaction_server.gd')\r\n      // ruin-knight patch: keep project autoload fork\r\n      // A project may own a compliance fork of this autoload (print_debug -> print,\r\n      // typed vars, Parallax2D). The fork declares its identity in-file as\r\n      //   project-fork: ruin-knight vendored-sha=<sha256(vendored autoload)[0..8]>\r\n      // When that sha matches the vendored file, the fork is left untouched; any\r\n      // other state (no marker, stale sha) keeps the original overwrite path, which\r\n      // the project's own gates then catch (fail-closed).\r\n      const vendoredSha8 = createHash('sha256').update(text, 'utf8').digest('hex').slice(0, 8)\r\n      const forkMatch = typeof existing === 'string'\r\n        ? existing.match(/project-fork: ruin-knight vendored-sha=([0-9a-f]{8,64})/)\r\n        : null\r\n      const keepProjectFork = forkMatch !== null && forkMatch[1].toLowerCase() === vendoredSha8\r\n      let outcome = 'ok'\r\n      if (keepProjectFork) {\r\n        outcome = 'project-fork'\r\n      } else if (existing === null) {\r\n        outcome = 'fixed'\r\n      } else if (existing !== text) {\r\n        outcome = 'upgraded'\r\n      }\r\n      if (!keepProjectFork && (existing === null || existing !== text)) {\r\n        await writeProjectFile(projectPath, 'autoload/mcp_interaction_server.gd', text)\r\n      }"

OLD_RETURN = "        ...(outcome === 'upgraded' ? { note: 'mcp_interaction_server.gd was stale and has been overwritten with the current vendored version (plugin-managed file).' } : {}),\r\n      }"
NEW_RETURN = "        ...(outcome === 'upgraded' ? { note: 'mcp_interaction_server.gd was stale and has been overwritten with the current vendored version (plugin-managed file).' } : {}),\r\n        ...(outcome === 'project-fork' ? { note: 'kept the project-owned autoload fork (marker project-fork: ruin-knight matches the vendored sha); the plugin did not overwrite it.' } : {}),\r\n      }"

PAIRS = ((OLD_IMPORT, NEW_IMPORT), (OLD_BLOCK, NEW_BLOCK), (OLD_RETURN, NEW_RETURN))

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2


def default_plugin_dir() -> Path:
    env = os.environ.get("GODOT_BRIDGE_PLUGIN_DIR")
    if env:
        return Path(env)
    home = Path(os.environ.get("USERPROFILE") or Path.home())
    return home / ".dsh" / "profiles" / "desktop" / "node_modules" / "godot-bridge"


def read_text(path: Path) -> str:
    # newline="" keeps CRLF/LF exactly as on disk (plugin files are CRLF).
    with path.open("r", encoding="utf-8", newline="") as handle:
        return handle.read()


def write_text(path: Path, text: str) -> None:
    with path.open("w", encoding="utf-8", newline="") as handle:
        handle.write(text)


def is_patched(text: str) -> bool:
    return PATCH_MARKER in text


def vendored_sha8(vendored: Path) -> str:
    return hashlib.sha256(vendored.read_bytes()).hexdigest()[:8]


def marker_sha8(repo_gd: Path) -> str | None:
    match = MARKER_RE.search(read_text(repo_gd))
    return match.group(1).lower() if match else None


def check_state(root: Path, plugin_dir: Path) -> tuple[bool, list[str], dict]:
    notes: list[str] = []
    ok = True
    data: dict = {"plugin_dir": str(plugin_dir)}

    mjs = plugin_dir / MJS_REL
    vendored = plugin_dir / VENDORED_REL
    repo_gd = root / PROJECT_AUTOLOAD_REL

    for path, label in ((mjs, "plugin/godot-bridge.mjs"), (vendored, "plugin/mcp_interaction_server.gd"), (repo_gd, "autoload/mcp_interaction_server.gd")):
        if not path.exists():
            notes.append(f"[fail] missing {label}: {path}")
            ok = False
    if not ok:
        return False, notes, data

    vsha = vendored_sha8(vendored)
    msha = marker_sha8(repo_gd)
    data.update({"vendored_sha8": vsha, "marker_sha8": msha})
    if msha is None:
        notes.append("[fail] 项目 autoload 缺 marker（project-fork: ruin-knight vendored-sha=...）")
        ok = False
    elif msha != vsha:
        notes.append(
            f"[fail] marker 与 vendored sha 不符：marker={msha} vendored={vsha} —— vendored autoload 已变，"
            "必须重新 fork 并抬 marker（禁止跳过）"
        )
        ok = False
    else:
        notes.append(f"[ok] marker 与 vendored sha 一致：{vsha}")

    text = read_text(mjs)
    patched = is_patched(text)
    data["patched"] = patched
    if patched:
        missing = [i for i, (_, new) in enumerate(PAIRS) if new not in text]
        if missing:
            notes.append(f"[fail] 已含补丁注释但缺少补丁块 {missing}（文件被手工改过？）")
            ok = False
        else:
            notes.append("[ok] 插件已打补丁（结构自检通过）")
    else:
        for i, (old, _new) in enumerate(PAIRS):
            count = text.count(old)
            if count != 1:
                notes.append(f"[fail] 锚点 #{i} 出现 {count} 次（应为 1）：插件版本可能已变，需人工复核")
                ok = False
        if ok:
            notes.append("[ok] 锚点齐全，可打补丁")
    return ok, notes, data


def apply_patch(root: Path, plugin_dir: Path, dry_run: bool) -> int:
    ok, notes, data = check_state(root, plugin_dir)
    for line in notes:
        print(f"[plugin-patch] {line}")
    if not ok:
        print("[plugin-patch] 拒绝写入（fail-closed）", file=sys.stderr)
        return EXIT_FAIL
    if data.get("patched"):
        print("[plugin-patch] 已打补丁，无需重复执行")
        return EXIT_OK
    if dry_run:
        print("[plugin-patch] --check 通过（未写盘）")
        return EXIT_OK

    mjs = plugin_dir / MJS_REL
    text = read_text(mjs)
    new_text = text
    for old, new in PAIRS:
        new_text = new_text.replace(old, new, 1)
    backup = mjs.with_name(mjs.name + ".ruinknight.bak")
    if not backup.exists():
        shutil.copy2(mjs, backup)
        print(f"[plugin-patch] 备份：{backup}")
    write_text(mjs, new_text)
    after = read_text(mjs)
    if after != new_text or not is_patched(after):
        write_text(mjs, text)
        print("[plugin-patch] 写后自检失败，已回滚", file=sys.stderr)
        return EXIT_FAIL
    print(f"[plugin-patch] 已打补丁：{mjs}")
    print("[plugin-patch] 下一步：跑一次 godot_run_project，期望 autoload.status=\"project-fork\" 且工作树无 autoload 改动")
    return EXIT_OK


def revert_patch(root: Path, plugin_dir: Path) -> int:
    mjs = plugin_dir / MJS_REL
    if not mjs.exists():
        print(f"[plugin-patch] 插件不存在：{mjs}", file=sys.stderr)
        return EXIT_ARGS
    text = read_text(mjs)
    if not is_patched(text):
        print("[plugin-patch] 当前未打补丁，无需撤销")
        return EXIT_OK
    new_text = text
    for old, new in PAIRS:
        if new not in new_text:
            print("[plugin-patch] 撤销失败：补丁块不完整，请人工复核", file=sys.stderr)
            return EXIT_FAIL
        new_text = new_text.replace(new, old, 1)
    write_text(mjs, new_text)
    if is_patched(read_text(mjs)):
        print("[plugin-patch] 撤销后自检失败", file=sys.stderr)
        return EXIT_FAIL
    print(f"[plugin-patch] 已撤销：{mjs}")
    return EXIT_OK


def emit_patch(root: Path, plugin_dir: Path) -> int:
    mjs = plugin_dir / MJS_REL
    text = read_text(mjs)
    old_text = text
    for old, new in PAIRS:
        if new in old_text:
            old_text = old_text.replace(new, old, 1)
    new_text = old_text
    for old, new in PAIRS:
        new_text = new_text.replace(old, new, 1)
    diff = difflib.unified_diff(
        old_text.splitlines(keepends=True),
        new_text.splitlines(keepends=True),
        fromfile="a/plugin/godot-bridge.mjs",
        tofile="b/plugin/godot-bridge.mjs",
        n=3,
    )
    body = "".join(diff)
    # 仓库 .gitattributes 是 * text=auto eol=lf：patch 若保留 CRLF，提交后 blob 会被归一化成 LF，
    # 「入库文件」与「--emit-patch 现场输出」就对不上（重跑显脏、复核不可复现）。统一输出 LF；
    # 打补丁用本脚本 --apply（逐字节等价），走 git apply 时加 --ignore-whitespace 兼容 CRLF 插件文件。
    body = body.replace("\r\n", "\n")
    if not body:
        print("[plugin-patch] 无需生成 diff（插件已是目标状态？）", file=sys.stderr)
        return EXIT_FAIL
    version = "unknown"
    pkg = plugin_dir / "package.json"
    if pkg.exists():
        import json
        try:
            version = json.loads(read_text(pkg)).get("version", "unknown")
        except ValueError:
            pass
    out_dir = root / PATCH_REL
    out_dir.mkdir(parents=True, exist_ok=True)
    out = out_dir / f"godot-bridge-{version}-keep-project-autoload.patch"
    write_text(out, body)
    print(f"[plugin-patch] 已生成 {out}（{len(body.encode('utf-8'))} B）")
    print(f"[plugin-patch] 应用方式（插件目录内）：git apply --ignore-whitespace --unsafe-paths {out}  或直接用本脚本 --apply（推荐，逐字节等价）")
    return EXIT_OK


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="本机补丁：让 godot-bridge 保留项目 autoload fork（M3-02）")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="只校验，不写盘（默认）")
    mode.add_argument("--apply", action="store_true", help="打补丁")
    mode.add_argument("--revert", action="store_true", help="撤销补丁")
    mode.add_argument("--emit-patch", action="store_true", help="生成审计用 diff")
    parser.add_argument("--plugin-dir", type=Path, default=default_plugin_dir(), help="godot-bridge 安装目录")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="仓库根（默认脚本上两级）")
    args = parser.parse_args(argv)

    plugin_dir: Path = args.plugin_dir
    if not plugin_dir.exists():
        print(f"[plugin-patch] 插件目录不存在：{plugin_dir}（用 --plugin-dir 指定）", file=sys.stderr)
        return EXIT_ARGS

    if args.revert:
        return revert_patch(args.root, plugin_dir)
    if args.emit_patch:
        return emit_patch(args.root, plugin_dir)
    return apply_patch(args.root, plugin_dir, dry_run=not args.apply)


if __name__ == "__main__":
    sys.exit(main())
