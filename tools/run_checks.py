#!/usr/bin/env python3
"""入库检查统一入口（ruin-knight）。

按顺序跑 RK-023 的全部机械检查，汇总成一张表。

    python tools/run_checks.py            # 全量（本地；有 Godot 时含运行时探针）
    python tools/run_checks.py --quiet    # 只输出汇总表
    python tools/run_checks.py --require-godot  # 无 Godot 判 FAIL（有 Godot 的 CI / 开发机）
    python tools/run_checks.py --skip-runtime   # 显式跳过运行时探针（无 Godot 的 CI）
    python tools/run_checks.py --require-verified   # 「未验证」行必须全部已登记 BLOCKED（V-11）
    python tools/run_checks.py --self-test      # 故障注入：BUG-102/108 判定 + V-11 登记解析 + 探针违规标记
    python tools/run_checks.py --fast     # 已删除：打印说明并 exit 2（给历史命令一个明确提示）

子检查的输出里以「未验证」开头的行会被汇总到表格之前，即使 --quiet 也打印：
那些是 BLOCKED（本环境无法判定）与人工签核缺口，退出码不受影响，但必须登记 docs/bugs.md；
`--require-verified` 强制每条都命中 bugs.md 的登记清单，未登记即 FAIL（V-11）。

退出码: 0 = 全绿（可能有 BLOCKED/WARN，已计入「未验证」行）;
        1 = 有检查 FAIL;
        2 = 环境错误（某个检查无法完成判定，例如缺少脚本、素材目录为空）。
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Sequence

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2

# 子检查退出码 → 状态。EXIT_ARGS(2) 是「环境错误」，不能与 FAIL 混为一谈：
# 它说明这次判定根本没做成，需要修环境或补素材，而不是素材不合规。
STATUS_BY_CODE = {0: "PASS", 1: "FAIL", 2: "ENV"}

# (名称, 脚本, 参数, 是否允许缺失)
CHECKS: tuple[tuple[str, str, tuple[str, ...], bool], ...] = (
    ("constitution", "check_constitution.py", (), False),
    ("data_contract", "check_data_contract.py", ("--quiet",), False),
    ("asset_names", "check_asset_names.py", (), False),
    ("imports", "check_imports.py", (), False),
    ("palette", "check_palette.py", ("--strict", "--quiet"), False),
    ("art_source", "check_art_source.py", ("--strict", "--quiet"), False),
    ("appendix_a", "check_appendix_a.py", ("--quiet",), False),
    ("art_metrics", "check_art_metrics.py", ("--quiet",), False),
    # V-07/V-12（MF-06）：场景覆盖完整性——目录枚举断言，未 tracked 的新场景同样受检。
    # M4-UID 防复发：这一行还合并了 uid_sidecar_report()（tracked *.gd ↔ *.gd.uid 配对），
    # 见 main() 里的说明——不新增第 10 项，「9 项」口径不变。
    ("coverage", "check_coverage.py", (), False),
)

# M4-UID 防复发（docs/open_items.md 的 M4-UID 项）：批 1 的 CI 假红根因是 Godot --import
# 给新脚本生成了未跟踪的 *.gd.uid 边车，compare_golden 把未提交的边车算成采集点之后的
# 脏改动（[stale] exit 2），本地却全绿。这里在提交前按 git 跟踪集合做配对断言。
# 口径：
#   * 只认 git ls-files（索引里的文件），未跟踪文件不参与——刚被 --import 生出来、还没
#     git add 的边车不会立刻报红；一旦 *.gd 进了索引而边车漏加，这里立刻红。
#   * 受管目录只到 scripts/ 与 tests/：tools/ 下 5 个 *.gd 只经 godot --script 运行，
#     Godot 不为其落 uid（2026-12-06 实测 5/5 无 uid），要求配对就是误报。
UID_REQUIRED_PREFIXES: tuple[str, ...] = ("scripts/", "tests/")
UID_SIDECAR_SUFFIX = ".gd.uid"

UNVERIFIED_PREFIX = "未验证"

# preflight（M3-02）：插件托管的 autoload 脚本。godot_run_project 启动时插件会把它覆盖成
# vendored 版本（print_debug→print、去显式类型、加 ParallaxBackground），一覆盖 check_constitution
# 就连带 FAIL 3 项（§5 类型标注 / §5 日志前缀 / §6 禁用写法）。脚本只判定、不改树：
# 静默改写会让「谁改了什么」无从追溯。CI 干净树自然通过。
PLUGIN_MANAGED_PATHS: tuple[str, ...] = ("autoload/mcp_interaction_server.gd",)
RESTORE_HINT = (
    "git restore --source=HEAD --staged --worktree -- autoload/mcp_interaction_server.gd"
)


# 运行时探针（C 批，缺陷单 D1）：headless 跑 tests 的探针场景与回归场景。
# 探针靠退出码与「[probe] summary fails=0」判定；回归场景要求退出码 0。
# Godot 发现顺序：环境变量 RK_GODOT → PATH 上的 godot / godot4；找不到时打「未验证」行
# 并保持退出码 0（BLOCKED）。本地 DSH 沙箱会拦截 Godot 的 user:// 写入，探针必须由
# godot_* 工具启动，不能在这里子进程拉起；CI / 有 Godot 的开发机由本步骤真跑。
RUNTIME_PROBE_SCENES: tuple[str, ...] = (
    "scenes/tests/respawn_fallback_test.tscn",
    "scenes/tests/c1_probe.tscn",
    "scenes/tests/c2a_probe.tscn",
    "scenes/tests/c2b_probe.tscn",
    "scenes/tests/c2c_probe.tscn",
    "scenes/tests/combat_probe.tscn",
    "scenes/tests/m3_probe.tscn",
    # M4 批 1（RK-031）：苔甲卫 AI 七状态 + 死亡/受击击退/弹反硬直。
    "scenes/tests/mossguard_ai_probe.tscn",
    "scenes/tests/weeping_idol_probe.tscn",
    # M4 批 3（RK-033）：苔鸦悬停/前摇/俯冲/拉升/受击六态 + 落点虚影/冷却/幂等守卫。
    "scenes/tests/moss_crow_probe.tscn",
    # M4 批 4（RK-034）：检查点/回血泉/死亡重生（玩家 died 信号 → 延时复活 + 敌人复位）。
    "scenes/tests/respawn_flow_probe.tscn",
    # M4 批 5A（RK031-VIS + RK033-VIS）：敌人 state→动画 / hold / flip / 资产橙静态断言。
    "scenes/tests/enemy_visual_probe.tscn",
    # M4 批 6B（RK-036）：L1 成品 S5–S8 验收（地形/检查点/敌人休眠/S5 空域/回血/重生/目标）。
    "scenes/tests/l1_final_probe.tscn",
    # M4 批 7（RK-037）：玩家血条 HUD（60x4 常驻 (8,8)，受伤同帧掉格）。
    "scenes/tests/hud_probe.tscn",
    # M4 批 8A（RK-038）：L2 成品灰盒 S0–S4（地形/坑/崩台/检查点/敌人分区）。
    "scenes/tests/l2_final_probe.tscn",
)
RUNTIME_REGRESSION_SCENES: tuple[str, ...] = (
    "scenes/tests/movement_test.tscn",
    "scenes/tests/jump_height_test.tscn",
    "scenes/tests/l1_traversal_test.tscn",
    "scenes/tests/data_contract_runtime_test.tscn",
    # C-02 静态几何门禁：level_data_check 校验 spawn/segment/zone/trigger/goal 落点，
    # 不接进这里就只在人工采集 golden 时才跑，等于「有判据没门禁」。
    "scenes/tests/level_data_check.tscn",
    # M4 批 8A（RK-038）：L2 成品灰盒有界启动（场景不自退，靠 --quit-after 600 收尾）。
    "scenes/levels/l2_ruin.tscn",
)
RUNTIME_TIMEOUT_S = 180

# 2026-11-28 BUG-108：Godot 已启动但 user:// 写入被宿主沙箱拦截时的特征。
# 这不是探针失败（同一场景用 godot_* 工具跑 exit 0），必须降级为 BLOCKED/未验证。
USER_WRITE_DENIED_MARKERS: tuple[str, ...] = (
    "Cannot save file 'user://",
    'Cannot save file "user://',
    "Cannot open file 'user://",
    'Cannot open file "user://',
)

# 批 7 修 C（审计 F9）：探针判定原先只看退出码与「[probe] summary fails=0」，探针脚本里
# push_error 出来的状态机违规与 SCRIPT ERROR 都不进判定——out/scratch/gate_blind.tscn
# 实测 exit 0 且含 illegal_transition 仍判 PASS。这里只取两类窄标记：c2b_probe 的
# `[camera] room_missing` 与 data_contract_runtime 的 5 行负例 ERROR 都是故意打的，
# 泛化匹配「ERROR:」必然误红；2026-12-05 实测 12 个运行时场景里这两类标记出现 0 次。
PROBE_VIOLATION_MARKERS: tuple[str, ...] = (
    "state event=illegal_transition",
    "SCRIPT ERROR",
)


def run_check(name: str, script: str, args: tuple[str, ...], allow_missing: bool) -> tuple[str, int, str]:
    """跑一个检查，返回 (状态, 退出码, 输出)。"""
    path = TOOLS / script
    if not path.is_file():
        if allow_missing:
            return "SKIP", 0, f"未实现：tools/{script}（步骤 2 交付）"
        return "FAIL", 1, f"缺少脚本：tools/{script}"
    # 子进程统一 UTF-8 输出，避免 Windows 控制台默认编码把中文打成乱码
    env = os.environ.copy()
    env["PYTHONIOENCODING"] = "utf-8"
    env["PYTHONUTF8"] = "1"
    proc = subprocess.run(
        [sys.executable, str(path), *args],
        cwd=str(ROOT),
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    status = STATUS_BY_CODE.get(proc.returncode, "FAIL")
    return status, proc.returncode, (proc.stdout or "").rstrip()


def find_godot() -> str:
    """按 RK_GODOT → PATH 顺序找 Godot；找不到返回空串（BLOCKED，不当作 FAIL）。"""
    candidates: list[str] = []
    env_path = os.environ.get("RK_GODOT", "")
    if env_path:
        candidates.append(env_path)
    for name in ("godot", "godot4"):
        found = shutil.which(name)
        if found:
            candidates.append(found)
    for candidate in candidates:
        if candidate and Path(candidate).is_file():
            return candidate
    return ""


def user_write_denied(output: str) -> bool:
    """Godot 已启动但 user:// 被宿主拦截（BUG-108）：环境限制，不是探针失败。"""
    return any(marker in output for marker in USER_WRITE_DENIED_MARKERS)


def probe_violations(output: str) -> list[str]:
    """探针输出里命中的违规标记（只对 RUNTIME_PROBE_SCENES 判定）。"""
    return [marker for marker in PROBE_VIOLATION_MARKERS if marker in output]


def run_runtime_probes(require_godot: bool = False) -> tuple[str, int, str]:
    """headless 跑探针与回归场景；输出沿用子检查的 PASS/FAIL 行格式。

    没有 Godot 时默认 SKIP（本地沙箱可改用 godot_* 工具）；--require-godot 时
    改为 FAIL，供有 Godot 的 CI / 开发机使用（BUG-102）。Godot 能启动但 user://
    被拦截的失败归为 BLOCKED，不计探针 FAIL（BUG-108）。
    """
    godot = find_godot()
    if not godot:
        if require_godot:
            return "FAIL", 1, (
                "FAIL: runtime_probes（--require-godot：未找到 Godot；"
                "设 RK_GODOT 或把 godot 加入 PATH 后重跑）"
            )
        return "SKIP", 0, (
            "未验证: runtime_probes（未找到 Godot：设 RK_GODOT 或把 godot 加入 PATH；"
            "本地沙箱请用 godot_* 工具跑同一批场景）"
        )
    failures: list[str] = []
    blocked: list[str] = []
    scenes = [(scene, True) for scene in RUNTIME_PROBE_SCENES]
    scenes += [(scene, False) for scene in RUNTIME_REGRESSION_SCENES]
    for scene, expect_probe in scenes:
        cmd = [godot, "--headless", "--path", str(ROOT), "--scene", scene]
        # 关卡场景不自退（顶部有 FpsMonitor / 没有探针的 quit），回归必须加有界帧数。
        if scene.startswith("scenes/levels/"):
            cmd += ["--quit-after", "600"]
        try:
            proc = subprocess.run(
                cmd,
                cwd=str(ROOT),
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=RUNTIME_TIMEOUT_S,
            )
        except subprocess.TimeoutExpired:
            failures.append(f"{scene} TIMEOUT>{RUNTIME_TIMEOUT_S}s")
            continue
        output = proc.stdout or ""
        if proc.returncode != 0:
            tail = [line for line in output.splitlines() if line.strip()][-3:]
            item = f"{scene} exit={proc.returncode} tail={' | '.join(tail)}"
            if user_write_denied(output):
                blocked.append(item)
            else:
                failures.append(item)
        elif expect_probe:
            if "[probe] summary fails=0" not in output:
                failures.append(f"{scene} 缺少 '[probe] summary fails=0'")
                continue
            hits = probe_violations(output)
            if hits:
                failures.append(f"{scene} 命中违规标记 " + "、".join(f"「{hit}」" for hit in hits))
    total = len(scenes)
    if failures:
        lines = ["FAIL: runtime_probes"] + ["FAIL " + item for item in failures]
        if blocked:
            lines.append(f"BLOCKED: {len(blocked)} 个场景 user:// 写入被拦截（环境限制，不计探针 FAIL）")
        return "FAIL", 1, "\n".join(lines)
    if blocked:
        detail = "\n".join("BLOCKED " + item for item in blocked)
        return "BLOCKED", 0, (
            "未验证: runtime_probes BLOCKED reason=user_write_denied "
            f"scenes={len(blocked)}/{total}；Godot 已启动但 user:// 写入被宿主拦截，"
            "这是环境限制不是探针失败；沙箱内请用 godot_* 工具跑同一批场景\n" + detail
        )
    return "PASS", 0, f"PASS: runtime_probes {total} 个场景全部通过"


def uid_sidecar_report(root: Path = ROOT) -> tuple[str, int, str]:
    """tracked *.gd ↔ *.gd.uid 配对断言（M4-UID 防复发），返回 (状态, 退出码, 输出)。

    以 git 索引为准做双向核对：受管目录下每个 tracked *.gd 必须有同名且已 tracked 的
    *.gd.uid；反向不允许孤儿 *.gd.uid。失败信息逐条给出缺失/孤儿的具体路径。
    git 不可用、索引为空 → ENV（fail-closed，不当 PASS）。
    """
    git_args = ["git", "-C", str(root), "ls-files", "-z", "--", "*.gd", "*.gd.uid"]
    try:
        proc = subprocess.run(
            git_args,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=60,
            check=False,
        )
    except (OSError, subprocess.SubprocessError) as exc:
        return "ENV", EXIT_ARGS, f"[run_checks] uid 边车配对无法判定：git 不可用（{exc}）"
    if proc.returncode != 0:
        detail = (proc.stderr or "").strip().splitlines()
        return (
            "ENV",
            EXIT_ARGS,
            f"[run_checks] uid 边车配对无法判定：git ls-files exit={proc.returncode}"
            + (f"（{detail[0]}）" if detail else ""),
        )

    paths = [line for line in proc.stdout.split("\0") if line]
    tracked = set(paths)
    gds = sorted(p for p in paths if p.endswith(".gd") and p.startswith(UID_REQUIRED_PREFIXES))
    sidecars = set(p for p in paths if p.endswith(UID_SIDECAR_SUFFIX))
    if not gds:
        return (
            "ENV",
            EXIT_ARGS,
            "[run_checks] uid 边车配对无法判定：受管目录下 0 个 tracked *.gd（空集不算通过）",
        )

    # 边车名 = 脚本名 + ".uid"（脚本本身已带 .gd，所以是 a.gd → a.gd.uid）。
    missing = [p for p in gds if p + ".uid" not in sidecars]
    orphans = sorted(
        p
        for p in sidecars
        if p.startswith(UID_REQUIRED_PREFIXES) and p[: -len(".uid")] not in tracked
    )
    if missing or orphans:
        lines = [
            "[run_checks] uid 边车配对 FAIL（M4-UID：--import 生成的 *.gd.uid 漏提交，"
            "compare_golden 会在 CI 报 [stale] exit 2）",
        ]
        for path in missing:
            lines.append(f"       [FAIL] 缺边车：{path}.uid（Godot --import 生成后 git add）")
        for path in orphans:
            lines.append(f"       [FAIL] 孤儿边车：{path}（同名 .gd 不在索引里：补 .gd 或删边车）")
        lines.append(
            f"       合计 {len(missing)} 个 tracked *.gd 缺边车 / {len(orphans)} 个孤儿边车；"
            f"本次检查 {len(gds)} 个 tracked *.gd（受管目录 scripts/ + tests/）"
        )
        return "FAIL", EXIT_FAIL, "\n".join(lines)

    return (
        "PASS",
        EXIT_OK,
        f"[run_checks] uid 边车配对 PASS：{len(gds)} 个 tracked *.gd 均有同名 .gd.uid"
        f"（sidecar；受管目录 scripts/ + tests/，以 git ls-files 为准）",
    )


def run_self_test() -> int:
    """BUG-102/108 故障注入 + V-11 登记解析：user:// 拦截归 BLOCKED、缺 Godot 判 FAIL、
    未登记 BLOCKED 行判未登记、M100 前缀碰撞判未登记（S-12 P2b）。"""
    results: list[tuple[str, bool, str]] = []

    def check(name: str, ok: bool, detail: str) -> None:
        results.append((name, ok, detail))

    single = "ERROR: Cannot save file 'user://tuning/x.tres'\n[probe] check tag=089 ok=false\n"
    double = 'ERROR: Cannot save file "user://tuning/x.tres"\n'
    check("user_write_denied_single", user_write_denied(single), "单引号 user:// 必须识别")
    check("user_write_denied_double", user_write_denied(double), "双引号 user:// 必须识别")
    check("user_write_denied_benign", not user_write_denied("ERROR: something else"), "普通错误不得误判")
    illegal = "ERROR: [player] state event=illegal_transition from=hurt to=attack_1\n"
    benign = "ERROR: [camera] room_missing width=0 height=0\n"
    check(
        "probe_violations_detects_illegal",
        probe_violations(illegal) == ["state event=illegal_transition"],
        "探针出现非法状态迁移必须判出",
    )
    check(
        "probe_violations_ignores_benign_error",
        probe_violations(benign) == [],
        "c2b_probe 负例的普通 ERROR 不得误判",
    )
    original = globals()["find_godot"]
    try:
        globals()["find_godot"] = lambda: ""
        status, code, output = run_runtime_probes(require_godot=True)
        check(
            "require_godot_missing_fails",
            status == "FAIL" and code == 1 and "未找到 Godot" in output,
            f"status={status} code={code} output={output.splitlines()[0] if output else ''}",
        )
        status, code, output = run_runtime_probes(require_godot=False)
        check(
            "missing_godot_skips",
            status == "SKIP" and code == 0,
            f"status={status} code={code}",
        )
    finally:
        globals()["find_godot"] = original
    # V-11：登记清单解析与未登记判定（真实 docs/bugs.md 作夹具，与 doc_refs 真实仓零红同类）。
    tokens = registered_unverified_tokens()
    check(
        "require_verified_registry_parsed",
        bool(tokens) and "runtime_probes" in tokens and "M10" in tokens,
        f"tokens={tokens}",
    )
    registered_lines = [
        "未验证: runtime_probes（--skip-runtime：本环境显式跳过运行时探针）",
        "未验证 1 条：M10（BLOCKED：本环境无法判定，退出码不受影响，但必须登记 docs/bugs.md）",
    ]
    check(
        "require_verified_registered_lines",
        unregistered_lines(registered_lines, tokens) == [],
        "已登记行不得判未登记",
    )
    check(
        "require_verified_unregistered_detected",
        unregistered_lines(registered_lines + ["未验证: zz_fake（未登记 BLOCKED）"], tokens)
        == ["未验证: zz_fake（未登记 BLOCKED）"],
        "未登记行必须判出",
    )
    check(
        "require_verified_m100_prefix_detected",
        unregistered_lines(
            [
                "未验证 1 条：M10（BLOCKED：本环境无法判定，退出码不受影响，但必须登记 docs/bugs.md）",
                "未验证 1 条：M100（BLOCKED：本环境无法判定，退出码不受影响，但必须登记 docs/bugs.md）",
            ],
            ["M10"],
        )
        == ["未验证 1 条：M100（BLOCKED：本环境无法判定，退出码不受影响，但必须登记 docs/bugs.md）"],
        "登记 {M10} 时「M100…」必须判未登记（S-12 P2b 前缀碰撞）",
    )
    for name, ok, detail in results:
        print(f"[self-test] case={name} ok={'true' if ok else 'false'} detail={detail}")
    failed = [name for name, ok, _ in results if not ok]
    print(f"[self-test] {'PASS: %d/%d' % (len(results) - len(failed), len(results)) if not failed else 'FAIL: ' + ', '.join(failed)}")
    return 0 if not failed else 1


def unverified_lines(output: str) -> list[str]:
    """抽出子检查里以「未验证」开头的行（BLOCKED / 人工签核缺口）。"""
    return [line.strip() for line in output.splitlines() if line.strip().startswith(UNVERIFIED_PREFIX)]


# V-11（t15 F-02 修订）：--require-verified 时，「未验证」行必须全部命中 docs/bugs.md 的
# 登记清单，未登记即 FAIL。清单单一来源 = bugs.md「统一自检」表行里「未验证 N 条（…）」
# 的括号段（现为「M10 BLOCKED、无 Godot 时 `runtime_probes`」）：取反引号标识符与
# 「大写字母 + 数字」编号（M10 这类；BLOCKED 无数字不会混入）作为登记令牌。
REGISTRY_ROW_RE = re.compile(r"未验证\s*\d+\s*条\s*（(.+?)）")
REGISTRY_TOKEN_RE = re.compile(r"`([^`]+)`|([A-Z]+\d+)")


def registered_unverified_tokens(root: Path = ROOT) -> list[str]:
    """从 docs/bugs.md 提取已登记 BLOCKED 令牌；解析不到返回空列表（fail-closed）。"""
    ledger = root / "docs" / "bugs.md"
    if not ledger.is_file():
        return []
    text = ledger.read_text(encoding="utf-8", errors="replace")
    match = REGISTRY_ROW_RE.search(text)
    if not match:
        return []
    tokens: list[str] = []
    for m in REGISTRY_TOKEN_RE.finditer(match.group(1)):
        token = m.group(1) or m.group(2)
        if token:
            tokens.append(token)
    return tokens


def unregistered_lines(unverified: list[str], tokens: list[str]) -> list[str]:
    """「未验证」行里未命中任一登记令牌的（V-11：未登记即不得宣称验证通过）。

    S-12 P2b：登记令牌按边界匹配 (?<![A-Z0-9])token(?![A-Z0-9])，不再子串命中——
    登记 M10 时「未验证 1 条：M100…」必须判未登记（令牌前缀碰撞假绿）。
    """
    patterns = [re.compile(r"(?<![A-Z0-9])" + re.escape(token) + r"(?![A-Z0-9])") for token in tokens]
    return [line for line in unverified if not any(pat.search(line) for pat in patterns)]


def preflight_plugin_managed() -> list[str]:
    """插件托管文件相对 HEAD 是否被改动/缺失（M3-02）。

    返回问题行列表；空列表=干净。fail-closed：git 缺失或退出码异常时也返回问题行，
    因为这些正是无法证明 autoload 没有被覆盖的场合。
    """
    problems: list[str] = []
    if shutil.which("git") is None:
        return ["[run_checks] preflight：找不到 git，无法核验插件托管文件（fail-closed）"]
    for rel in PLUGIN_MANAGED_PATHS:
        proc = subprocess.run(
            ["git", "diff", "--quiet", "HEAD", "--", rel],
            cwd=str(ROOT),
            capture_output=True,
            text=True,
        )
        if proc.returncode == 0:
            continue
        if proc.returncode == 1:
            problems.append(f"[run_checks] preflight：插件托管文件被改动/缺失 → {rel}")
            continue
        problems.append(f"[run_checks] preflight：git 无法判定 {rel}（exit={proc.returncode}）→ fail-closed")
    return problems


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="run_checks.py", description="RK-023 入库检查统一入口（全量）")
    p.add_argument("--quiet", action="store_true", help="只输出汇总表与「未验证」行")
    p.add_argument(
        "--require-godot",
        action="store_true",
        help="运行时探针必须有 Godot；找不到判 FAIL（默认 SKIP，供无 Godot 的本地沙箱）",
    )
    p.add_argument(
        "--skip-runtime",
        action="store_true",
        help="显式跳过 runtime_probes；输出「未验证」与「跳过 1 项」，不得写成全量通过",
    )
    p.add_argument(
        "--require-verified",
        action="store_true",
        help="「未验证」行必须全部命中 docs/bugs.md 登记的 BLOCKED 清单；未登记即 FAIL（V-11）",
    )
    # 2026-11-15 删除 --fast：它跳过度量（附录 B 阈值），CI 因此从未执行。保留参数只为给
    # 历史文档里的命令一个明确提示，而不是 argparse 的 unrecognized arguments。
    p.add_argument("--fast", action="store_true", help=argparse.SUPPRESS)
    return p


def main(argv: Sequence[str] | None = None) -> int:
    raw = list(argv) if argv is not None else sys.argv[1:]
    if "--self-test" in raw:
        return run_self_test()
    args = build_parser().parse_args(raw)
    if args.fast:
        print(
            "[run_checks] --fast 已于 2026-11-15 删除：它跳过附录 B 度量，CI 因此从未执行阈值。"
            "请直接全量运行：py -3.12 tools/run_checks.py",
            file=sys.stderr,
        )
        return EXIT_ARGS
    if args.require_godot and args.skip_runtime:
        print("[run_checks] --require-godot 与 --skip-runtime 互斥", file=sys.stderr)
        return EXIT_ARGS
    if not TOOLS.is_dir():
        print(f"[run_checks] 找不到 tools/：{TOOLS}", file=sys.stderr)
        return EXIT_ARGS

    dirty = preflight_plugin_managed()
    if dirty:
        for line in dirty:
            print(line, file=sys.stderr)
        print(f"[run_checks] preflight FAIL：{len(dirty)} 个插件托管文件相对 HEAD 有改动/缺失；"
              f"先复原再跑：{RESTORE_HINT}", file=sys.stderr)
        return EXIT_FAIL

    rows: list[tuple[str, str, int]] = []
    unverified: list[str] = []
    # M4-UID 防复发：配对断言与 coverage 同属「清单/目录枚举」类判据，合并进第 9 项同一行，
    # 不新增第 10 项——docs/bugs.md「CHECKS 项数上限 10」与 docs/tools.md「9 项」口径不变。
    uid_status, uid_code, uid_output = uid_sidecar_report()
    if uid_status == "FAIL" and args.quiet:
        # --quiet 只打汇总表，缺失路径必须无条件可见。
        print(uid_output, file=sys.stderr)
    for name, script, check_args, allow_missing in CHECKS:
        status, code, output = run_check(name, script, check_args, allow_missing)
        if name == "coverage":
            if uid_status == "FAIL":
                status, code = "FAIL", uid_code
            elif uid_status == "ENV" and status != "FAIL":
                status, code = "ENV", uid_code
            output = "\n".join(part for part in (output, uid_output) if part)
        rows.append((name, status, code))
        unverified.extend(unverified_lines(output))
        if not args.quiet:
            print(f"== {name} ==")
            if output:
                print(output)
            print()

    if args.skip_runtime:
        probe_status, probe_code, probe_output = (
            "SKIP",
            0,
            "未验证: runtime_probes（--skip-runtime：本环境显式跳过运行时探针；"
            "没有 Godot 的 CI 必须用这个口径，不得写成全量通过）",
        )
    else:
        probe_status, probe_code, probe_output = run_runtime_probes(require_godot=args.require_godot)
    rows.append(("runtime_probes", probe_status, probe_code))
    unverified.extend(unverified_lines(probe_output))
    if not args.quiet:
        print("== runtime_probes ==")
        print(probe_output)
        print()

    # 「未验证」行先于汇总表打印，--quiet 也不省略：绿勾不等于验过。
    if unverified:
        print(f"未验证汇总（{len(unverified)} 条，须登记 docs/bugs.md；--require-verified 强制核对）：")
        for line in unverified:
            print(f"  {line}")
        print()

    width = max(len(name) for name, _, _ in rows)
    print("=" * (width + 10))
    for name, status, code in rows:
        print(f"{name.ljust(width)}  {status}  exit={code}")
    print("=" * (width + 10))

    if args.require_verified:
        tokens = registered_unverified_tokens()
        if not tokens:
            print(
                "[run_checks] --require-verified：docs/bugs.md 没有可解析的已登记清单（fail-closed）",
                file=sys.stderr,
            )
            return EXIT_ARGS
        unregistered = unregistered_lines(unverified, tokens)
        if unregistered:
            print(f"FAIL: {len(unregistered)} 条「未验证」未登记 BLOCKED（docs/bugs.md）：")
            for line in unregistered:
                print(f"  [FAIL] {line}")
            print("      未登记即不得宣称验证通过（V-11）；登记 docs/bugs.md 后重跑。")
            return EXIT_FAIL

    failed = [name for name, status, _ in rows if status == "FAIL"]
    broken = [name for name, status, _ in rows if status == "ENV"]
    skipped = [name for name, status, _ in rows if status == "SKIP"]
    blocked = [name for name, status, _ in rows if status == "BLOCKED"]
    extra = f"，未验证 {len(unverified)} 条已汇总" if unverified else ""
    if args.require_verified and unverified:
        extra += "（均已登记 BLOCKED）"
    if failed:
        print(f"FAIL: {len(failed)} 项未通过（{', '.join(failed)}）")
        return EXIT_FAIL
    if broken:
        print(f"ERROR: {len(broken)} 项无法判定（{', '.join(broken)}）：修环境或补素材后重跑")
        return EXIT_ARGS
    if blocked:
        print(f"BLOCKED: {len(blocked)} 项无法判定（{', '.join(blocked)}）{extra}")
        return EXIT_OK
    if skipped:
        print(f"PASS: {len(rows) - len(skipped)} 项检查通过；跳过 {len(skipped)} 项（{', '.join(skipped)}）{extra}")
        return EXIT_OK
    print(f"PASS: {len(rows)} 项检查全部通过{extra}")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
