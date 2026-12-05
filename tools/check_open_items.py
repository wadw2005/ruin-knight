#!/usr/bin/env python3
"""tools/check_open_items.py — 未处置项台账 fail-closed 判据（33 §7.4 MF-04 / 21 S-02 / 33 §3.8 M3-A/G/H）。

判据（全部 fail-closed，任一红 → exit 1）：
  J1 状态枚举    docs/open_items.md §4 每行状态 ∈ {open, in_progress, blocked, wontfix, closed}
  J2 已转正双向   closed 行 batch 列写 BUG-NNN 且 docs/bugs.md 该 BUG 行含「转自:<ID>」；
                 反向：bugs.md 每条「转自:<ID>」必须指向 closed 行
  J3 带入 M3 行  batch 列含「M3」的行 risk 必须非空
  J4 待分诊     状态 open 且 batch 为空/以「无」开头的行 ≤ 10；未关行（open/in_progress/blocked）ID/risk 不得含 P0/P1
  J5 U 项超期    U-* 行：opened_at 必须可解析；deadline 可解析，或不可解析而 audit_link 含「裁定」（期限由裁定行定义）；
                 超期（deadline 已过；不可解析且无裁定时按 opened_at+7 天兜底）标红上报，不自动降级（本脚本只读）
  J6 CAND 对账   open_items 的 CAND ∈ docs/supervision_ledger.md §5 清单；清单非终态 CAND 必须进 open_items；清单 ≥11 个
  J7 gate_trust  docs/gate_trust.md 最近证伪列日期 >30 天 → [stale-trust] 红，上报进 open_items 一条 P2
  J8 excused 段  open_items §3 excused 行 ≤5，每行 路径/理由/批准人 非空且批准人含 Captain
  J9 归档行证据  open_items §4.1 归档行：状态=closed、含「证据：commit <sha>」、sha 可 cat-file 且为 HEAD 祖先、
                  ID 不重复出现在主表；无 §4.1 节时 skip（用户裁定 A，2026-12-02 批 4）

数据域（只读上报，供 tools/m3_entry_check.py 转发，不参与本脚本 exit code）：
  audit_rounds（tracked 文档里的 audit-round 行）、u_rulings（U-01/02/03 裁定行）、cand_1_01（处置行）。

对账基准 = tracked 台账附件（docs/supervision_ledger.md §5 的 11 号清单），不依赖 out/ 文件存在。

用法：
  py -3.12 tools/check_open_items.py --json
  py -3.12 tools/check_open_items.py --self-test
退出码：0 = 全部判据通过；1 = 判据红；2 = 参数/结构错误。
"""
from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

EXIT_OK = 0
EXIT_FAIL = 1
EXIT_ARGS = 2

REPO_ROOT = Path(__file__).resolve().parents[1]
STATUSES = {"open", "in_progress", "blocked", "wontfix", "closed"}
TERMINAL_STATES = {"已闭合", "已修", "记录不动作"}
RE_ID = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_/\-]*")
RE_BUG = re.compile(r"BUG-\d+")
RE_CAND = re.compile(r"CAND-\d+-\d+")
RE_RULED = re.compile(r"已裁定（(\d{4}-\d{2}-\d{2})）")
RE_DATE = re.compile(r"\d{4}-\d{2}-\d{2}")
RE_EVIDENCE = re.compile(r"证据[:：]\s*commit\s+([0-9a-fA-F]{7,40})")
RE_HEADING_41 = re.compile(r"#{2,6}\s*4\.1\b")


def split_row(line: str) -> list[str] | None:
    text = line.strip()
    if not text.startswith("|"):
        return None
    return [c.strip() for c in text.strip("|").split("|")]


def table_blocks(lines: list[str]) -> list[tuple[int, list[str], list[list[str]]]]:
    """按 | 行分组返回 [(起始行号, 表头格, 数据行格列表)]；分隔行（全 - 或全 :---）跳过。"""
    blocks: list[tuple[int, list[str], list[list[str]]]] = []
    i = 0
    while i < len(lines):
        if not lines[i].strip().startswith("|"):
            i += 1
            continue
        start = i
        buf: list[list[str]] = []
        while i < len(lines) and lines[i].strip().startswith("|"):
            cells = split_row(lines[i])
            if cells is not None:
                buf.append(cells)
            i += 1
        # 去掉纯分隔行
        rows = [c for c in buf if not all(re.fullmatch(r":?-{3,}:?", cell) for cell in c)]
        if rows:
            blocks.append((start + 1, rows[0], rows[1:]))
    return blocks


def section_tables(text: str, section_marker: str) -> list[tuple[int, list[str], list[list[str]]]]:
    """取某个 ## 小节之后的表格（先按小节切，再 parse 表格）。"""
    lines = text.splitlines()
    idx = None
    for n, line in enumerate(lines):
        if line.strip().startswith("## ") and section_marker in line:
            idx = n
            break
    if idx is None:
        return []
    # 只取本位小节：遇到下一个标题（##/###/####）即止。
    # BUG-147（2026-12-06）：原实现切到文末，全靠 read_rows 只取 blocks[0] 兜底；
    # 一旦表中出现空行把表打断，后续行就静默丢失。
    end = len(lines)
    for n in range(idx + 1, len(lines)):
        if lines[n].startswith("#"):
            end = n
            break
    return table_blocks(lines[idx:end])


def read_rows(root: Path) -> list[dict]:
    """open_items §4 数据行 → [dict(字段)]；结构缺失 raise。"""
    text = (root / "docs" / "open_items.md").read_text(encoding="utf-8")
    blocks = section_tables(text, "未处置项表")
    if not blocks:
        raise RuntimeError("docs/open_items.md 缺「## 4. 未处置项表」小节或表")
    keys = ["ID", "状态", "batch", "owner", "opened_at", "deadline", "audit_link", "risk"]
    out: list[dict] = []
    # BUG-147（2026-12-06）：§4 表被空行打断时，后续块的首行会被 table_blocks 当成表头。
    # 原实现只读 blocks[0]，断表后的行对 J1–J9 完全不可见（fail-open）。
    for index, (_, header, rows) in enumerate(blocks):
        if index == 0:
            if header[:2] != ["ID", "状态"]:
                raise RuntimeError("docs/open_items.md §4 表头不符合 ID|状态|…")
            data = rows
        else:
            data = [header, *rows]
        for cells in data:
            if len(cells) < 8:
                raise RuntimeError("docs/open_items.md §4 行列数 <8（断表后续块）")
            out.append({keys[k]: cells[k] for k in range(8)})
    return out


def read_excused(root: Path) -> dict:
    text = (root / "docs" / "open_items.md").read_text(encoding="utf-8")
    blocks = section_tables(text, "excused")
    rows: list[list[str]] = []
    if blocks:
        for _, header, data in blocks:
            if header[:1] == ["路径"]:
                rows = data
                break
    problems: list[str] = []
    if len(rows) > 5:
        problems.append(f"excused 行数 {len(rows)} > 5（上限）")
    for cells in rows:
        if len(cells) < 3:
            problems.append("excused 行列数 <3")
            continue
        path_c, reason, approver = cells[0], cells[1], cells[2]
        if not path_c:
            problems.append("excused 行缺路径")
        if not reason:
            problems.append(f"excused {path_c or '?'} 缺理由")
        if "Captain" not in approver:
            problems.append(f"excused {path_c or '?'} 批准人非 Captain：{approver}")
    return {"count": len(rows), "problems": problems, "paths": [c[0] for c in rows if c]}


def git(root: Path, *args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, encoding="utf-8", errors="replace")


def read_archive_rows(root: Path) -> list[tuple[int, list[str]]] | None:
    """open_items §4.1 归档表 → [(文件行号, 单元格列表)]；无 §4.1 节返回 None；结构缺失 raise。"""
    text = (root / "docs" / "open_items.md").read_text(encoding="utf-8")
    lines = text.splitlines()
    idx = next((n for n, line in enumerate(lines) if RE_HEADING_41.match(line.strip())), None)
    if idx is None:
        return None
    buf: list[tuple[int, list[str]]] = []
    for n in range(idx + 1, len(lines)):
        cells = split_row(lines[n])
        if cells is None:
            if buf:
                break
            continue
        if not all(re.fullmatch(r":?-{3,}:?", cell) for cell in cells):
            buf.append((n + 1, cells))
    if not buf:
        raise RuntimeError("docs/open_items.md §4.1 节存在但无表")
    header = buf[0][1]
    if header[:2] != ["ID", "状态"]:
        raise RuntimeError("docs/open_items.md §4.1 表头不符合 ID|状态|…")
    return buf[1:]


def check(root: Path) -> dict:
    today = datetime.date.today()
    rows = read_rows(root)
    problems: list[dict] = []
    judgements: list[dict] = []

    def add(jid: str, detail: str, red: bool):
        judgements.append({"id": jid, "ok": not red, "detail": detail})
        if red:
            problems.append({"id": jid, "detail": detail})

    # J1 状态枚举
    bad_status = [r["ID"] + "=" + r["状态"] for r in rows if r["状态"] not in STATUSES]
    add("J1 状态枚举", f"共 {len(rows)} 行；非法状态 {len(bad_status)} 行", bool(bad_status))
    if bad_status:
        judgements[-1]["detail"] += "：" + bad_status[0] + (" 等" if len(bad_status) > 1 else "")

    # J2 已转正双向
    bugs_text = (root / "docs" / "bugs.md").read_text(encoding="utf-8")
    closed_rows = [r for r in rows if r["状态"] == "closed"]
    j2_bad: list[str] = []
    for r in closed_rows:
        m = RE_BUG.search(r["batch"])
        if not m:
            j2_bad.append(f"{r['ID']} closed 但 batch 无 BUG-NNN")
            continue
        if not re.search(r"转自:\s*" + re.escape(r["ID"]), bugs_text):
            j2_bad.append(f"{r['ID']} closed 但 bugs.md 无「转自:{r['ID']}」行")
    for m in re.finditer(r"转自:\s*(\S+)", bugs_text):
        ref = m.group(1).rstrip("。；;")
        if ref not in {r["ID"] for r in closed_rows}:
            j2_bad.append(f"bugs.md「转自:{ref}」指向非 closed 行")
    add("J2 已转正双向", f"closed {len(closed_rows)} 行；问题 {len(j2_bad)} 条", bool(j2_bad))
    if j2_bad:
        judgements[-1]["detail"] += "：" + j2_bad[0] + (" 等" if len(j2_bad) > 1 else "")

    # J3 带入 M3 行 risk 非空
    j3_bad = [r["ID"] for r in rows if "M3" in r["batch"] and not r["risk"].strip()]
    add("J3 带入 M3 行 risk", f"M3 行 {len([r for r in rows if 'M3' in r['batch']])} 条；risk 空 {len(j3_bad)} 条", bool(j3_bad))
    if j3_bad:
        judgements[-1]["detail"] += "：" + ",".join(j3_bad)

    # J4 待分诊
    triage = [r for r in rows if r["状态"] == "open" and (not r["batch"].strip() or r["batch"].strip().startswith("无"))]
    # O-2（2026-12-06）：P 级也可能写在 ID 列（如 S12-P0），只扫 risk 会漏判；
    # 合并 ID + risk 一起匹配，避免「ID 里带 P0/P1 的未关行」从 J4 漏过。
    p_red = [
        r["ID"]
        for r in rows
        if r["状态"] in {"open", "in_progress", "blocked"}
        and re.search(r"\bP[01]\b", f"{r['ID']} {r['risk']}")
    ]
    j4_bad = []
    if len(triage) > 10:
        j4_bad.append(f"待分诊 {len(triage)} > 10")
    if p_red:
        j4_bad.append("未关行 risk 含 P0/P1：" + ",".join(p_red))
    add("J4 待分诊", f"待分诊 {len(triage)} 行（≤10）；P0/P1 {len(p_red)} 行", bool(j4_bad))
    if j4_bad:
        judgements[-1]["detail"] += "；" + "；".join(j4_bad)

    # J5 U 项超期（标红上报，不自动降级：本脚本只读）
    # BUG-137：① closed 行不计超期（终止态没有「待动作」语义）；
    #          ② deadline 不可解析但 audit_link 含「裁定」时，期限由裁定行定义
    #             （如 U-01 随 RK-033 收口），不再套 opened_at+7 天兜底——
    #             原实现会让 U-01/U-02/U-03 在 opened_at+7 天后集体误红。
    j5_bad: list[str] = []
    u_rows = [r for r in rows if r["ID"].startswith("U-") and r["状态"] != "closed"]
    for r in u_rows:
        try:
            opened = datetime.date.fromisoformat(r["opened_at"].strip())
        except ValueError:
            j5_bad.append(f"{r['ID']} opened_at 不可解析：{r['opened_at']}")
            continue
        deadline = None
        deadline_txt = r["deadline"].strip()
        if RE_DATE.fullmatch(deadline_txt):
            deadline = datetime.date.fromisoformat(deadline_txt)
        if deadline is None:
            if "裁定" in r["audit_link"]:
                continue
            j5_bad.append(f"{r['ID']} deadline 不可解析且 audit_link 无「裁定」")
            continue
        if deadline < today:
            j5_bad.append(f"{r['ID']} 超期（opened_at={opened}；不自动降级，保持 {r['状态']}，标红上报）")
    add("J5 U 项超期", f"U 行 {len(u_rows)} 条（closed 不计）；问题 {len(j5_bad)} 条", bool(j5_bad))
    if j5_bad:
        judgements[-1]["detail"] += "：" + j5_bad[0] + (" 等" if len(j5_bad) > 1 else "")

    # J6 CAND 对账（对账基准 = tracked 台账附件，不依赖 out/）
    ledger_text = (root / "docs" / "supervision_ledger.md").read_text(encoding="utf-8")
    j6_bad: list[str] = []
    m_head = re.search(r"11 号 tracked 附件清单（对账基准）.*?：([^。\n]+)", ledger_text)
    if not m_head:
        j6_bad.append("ledger §5 缺「11 号 tracked 附件清单（对账基准）」行")
        listed: list[str] = []
    else:
        listed = RE_CAND.findall(m_head.group(1))
        if len(listed) < 11:
            j6_bad.append(f"清单 {len(listed)} 个 < 11")
    ledger_rows: dict[str, str] = {}
    for _, header, data in table_blocks(ledger_text.splitlines()):
        if header[:2] == ["候选号", "一句话"]:
            for cells in data:
                if len(cells) >= 3 and RE_CAND.fullmatch(cells[0]):
                    ledger_rows[cells[0]] = cells[2]
            break
    oi_cands = {r["ID"] for r in rows if RE_CAND.fullmatch(r["ID"])}
    for cid in oi_cands:
        if cid not in listed:
            j6_bad.append(f"open_items {cid} 不在 ledger §5 清单")
        elif cid not in ledger_rows:
            j6_bad.append(f"open_items {cid} 在清单但 ledger §5 表无行")
    for cid, state in ledger_rows.items():
        if state not in TERMINAL_STATES and cid not in oi_cands:
            j6_bad.append(f"ledger {cid} 状态「{state}」非终态但未进 open_items")
    if len(ledger_rows) < 11:
        j6_bad.append(f"ledger §5 台账 {len(ledger_rows)} 行 < 11")
    add("J6 CAND 对账", f"清单 {len(listed)} 个；open_items CAND {len(oi_cands)} 个；问题 {len(j6_bad)} 条", bool(j6_bad))
    if j6_bad:
        judgements[-1]["detail"] += "：" + j6_bad[0] + (" 等" if len(j6_bad) > 1 else "")

    # J7 gate_trust 证伪日期 ≤30 天
    gt_text = (root / "docs" / "gate_trust.md").read_text(encoding="utf-8")
    stale: list[dict] = []
    for _, header, data in table_blocks(gt_text.splitlines()):
        col = next((i for i, h in enumerate(header) if "最近证伪" in h), None)
        if col is None:
            continue
        for cells in data:
            if len(cells) <= col:
                continue
            dates = RE_DATE.findall(cells[col])
            if not dates:
                stale.append({"row": cells[0][:60], "date": None, "age_days": None})
                continue
            newest = max(datetime.date.fromisoformat(d) for d in dates)
            age = (today - newest).days
            if age > 30:
                stale.append({"row": cells[0][:60], "date": newest.isoformat(), "age_days": age})
    j7_bad = [f"[stale-trust] {s['row']}" for s in stale]
    add("J7 gate_trust 日期", f"证伪行 {len(stale) and '含' or '无'}超期 {len(stale)} 条；命中上报进 open_items 一条 P2", bool(j7_bad))
    if j7_bad:
        judgements[-1]["detail"] += "：" + j7_bad[0] + (" 等" if len(j7_bad) > 1 else "")

    # J8 excused 段
    excused = read_excused(root)
    add("J8 excused 段", f"{excused['count']} 条；问题 {len(excused['problems'])} 条", bool(excused["problems"]))
    if excused["problems"]:
        judgements[-1]["detail"] += "：" + excused["problems"][0]

    # J9 §4.1 归档行证据（用户裁定 A，2026-12-02 批 4）
    archive_rows = read_archive_rows(root)
    j9_bad: list[str] = []
    j9_sha_ok = 0
    if archive_rows is None:
        add("J9 归档行证据", "无 §4.1 节，skip", False)
    else:
        main_ids = {r["ID"] for r in rows}
        for line_no, cells in archive_rows:
            if len(cells) < 8:
                j9_bad.append(f"第 {line_no} 行列数 {len(cells)} <8")
                continue
            rid, state = cells[0], cells[1]
            if state != "closed":
                j9_bad.append(f"第 {line_no} 行 {rid} 状态「{state}」≠ closed")
            shas = RE_EVIDENCE.findall(" ".join(cells))
            if not shas:
                j9_bad.append(f"第 {line_no} 行 {rid} 缺「证据：commit <sha>」")
                continue
            for sha in shas:
                t = git(root, "cat-file", "-t", sha)
                if t.returncode != 0 or t.stdout.strip() != "commit":
                    j9_bad.append(f"第 {line_no} 行 {rid} sha {sha} cat-file 非 commit 对象")
                    continue
                anc = git(root, "merge-base", "--is-ancestor", sha, "HEAD")
                if anc.returncode == 1:
                    j9_bad.append(f"第 {line_no} 行 {rid} sha {sha} 非 HEAD 祖先")
                elif anc.returncode != 0:
                    j9_bad.append(f"第 {line_no} 行 {rid} sha {sha} 祖先判定失败（git 退出 {anc.returncode}）")
                else:
                    j9_sha_ok += 1
            if rid in main_ids:
                j9_bad.append(f"第 {line_no} 行 {rid} 重复出现在主表")
        add("J9 归档行证据", f"归档 {len(archive_rows)} 行；sha 通过 {j9_sha_ok} 个；问题 {len(j9_bad)} 条", bool(j9_bad))
        if j9_bad:
            judgements[-1]["detail"] += "：" + j9_bad[0] + (" 等" if len(j9_bad) > 1 else "")

    # ---- 数据域（只读上报，不参与 exit code）----
    audit_rows = []
    for md in sorted((root / "docs").rglob("*.md")):
        for n, line in enumerate(md.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            if "audit-round" in line:
                audit_rows.append({"file": str(md.relative_to(root)).replace("\\", "/"), "line": n, "text": line.strip()[:240]})
    u_rulings: dict[str, dict] = {}
    for uid in ("U-01", "U-02", "U-03"):
        ruled, date = False, None
        for line in ledger_text.splitlines():
            if uid in line and "已裁定" in line:
                m = RE_RULED.search(line)
                if m:
                    ruled, date = True, m.group(1)
                break
        u_rulings[uid] = {"ruled": ruled, "date": date}
    oi_cand_row = next((r for r in rows if r["ID"] == "CAND-1-01"), None)
    cand_state = ledger_rows.get("CAND-1-01", "")
    cand_1_01 = {
        "in_open_items": oi_cand_row is not None,
        "ledger_state": cand_state,
        "m3_impact": bool(oi_cand_row) and ("M3" in (oi_cand_row["batch"] + oi_cand_row["risk"])),
    }

    ok = not problems
    return {
        "script": "check_open_items",
        "ok": ok,
        "judgements": judgements,
        "待分诊": len(triage),
        "p0p1_open": p_red,
        "audit_rounds": {"count": len(audit_rows), "rows": audit_rows},
        "u_rulings": u_rulings,
        "cand_1_01": cand_1_01,
        "stale_trust": stale,
        "excused": {"count": excused["count"], "valid": not excused["problems"], "problems": excused["problems"]},
        "exit_code": EXIT_OK if ok else EXIT_FAIL,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="未处置项台账 fail-closed 判据（33 §7.4 MF-04）")
    parser.add_argument("--json", action="store_true", help="输出 JSON")
    parser.add_argument("--quiet", action="store_true", help="只输出错误")
    parser.add_argument("--self-test", action="store_true", help="运行注入自检")
    parser.add_argument("--root", type=Path, default=REPO_ROOT, help="仓库根（默认脚本上两级）")
    args = parser.parse_args(argv)

    if args.self_test:
        return self_test()

    try:
        result = check(args.root)
    except (OSError, RuntimeError, json.JSONDecodeError) as exc:
        print(f"[check_open_items] 结构/环境错误：{exc}", file=sys.stderr)
        if args.json:
            print(json.dumps({"script": "check_open_items", "ok": False, "error": str(exc), "exit_code": EXIT_ARGS}, ensure_ascii=False))
        return EXIT_ARGS

    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    elif not args.quiet:
        for j in result["judgements"]:
            print(("PASS " if j["ok"] else "[FAIL] ") + j["id"] + "：" + j["detail"])
        print("check_open_items：" + ("全部判据通过" if result["ok"] else "有判据红（fail-closed）"))
    return result["exit_code"]


# ---------------------------------------------------------------- self-test

GREEN_OPEN_ITEMS = """## 3. excused 段（MF-04 excused_paths）

| 路径 | 理由 | 批准人 |
|---|---|---|
%s
## 4. 未处置项表

| ID | 状态 | batch | owner | opened_at | deadline | audit_link | risk |
|---|---|---|---|---|---|---|---|
| U-01 | blocked | 无（随 RK-033） | repair-tech | 2026-12-01 | RK-033 收口时点 | ledger §3 U-01 裁定行 | M10 不阻塞 M3 |
| A1 | open | M3 | repair-tech | 2026-12-01 | M3 出口前 | ledger §3 A1 裁定行 | 战斗参数数据驱动 |
| CAND-1-01 | open | 批 0/M3 | impl-process | 2026-12-01 | M6 导出前 | ledger §5 CAND-1-01 行 | S1：M3 内登记义务 |
| V-09 | wontfix | 批 3 | 验证轨 | 2026-12-01 | 批 3 出口前 | 33 §6.5 V-09 行 | addons 豁免过宽 |
"""

GREEN_LEDGER = """> **11 号 tracked 附件清单（对账基准）**：CAND-1-01、CAND-1-02、CAND-1-03、CAND-1-04、CAND-1-05、CAND-2-01、CAND-2-02、CAND-2-03、CAND-2-04、CAND-3-01、CAND-4-01。

## 5. 候选台账（CAND）

| 候选号 | 一句话 | 状态 | 处置与依据 | 出处 |
|---|---|---|---|---|
%s
"""

CAND_ROW = "| CAND-{n} | 说明{n} | {state} | 处置 | 出处 |"

GREEN_BUGS = """## 9. 机制登记（寿命表）

| 机制 | 引入阶段 | 用途 | 寿命 | 复查 / 淘汰条件 |
|---|---|---|---|---|
| 示例 | A 组 | 示例 | 永久 | 无 |
"""

GREEN_GATE_TRUST = """# gate_trust.md — 门禁信任表（S-05）

| 判据 | 验什么对象 | 最近证伪实验（命令＋日期＋变红摘要） | CI 执行 | SKIP 条件 | 失效风险 |
|---|---|---|---|---|---|
| 判据甲 | 对象甲 | 命令（%s；变红摘要） | 否 | 无 | 风险 |
"""


def make_repo(root: Path) -> tuple[str, str]:
    """建 fixture git 仓库：commit A（root）＋commit B（HEAD）。返回 (sha_a, sha_b)。"""
    git(root, "init", "-q", "-b", "main", ".")
    git(root, "config", "user.email", "t@t")
    git(root, "config", "user.name", "t")
    (root / "f.txt").write_text("a", encoding="utf-8")
    git(root, "add", "f.txt")
    git(root, "commit", "-qm", "A")
    sha_a = git(root, "rev-parse", "HEAD").stdout.strip()
    (root / "f.txt").write_text("b", encoding="utf-8")
    git(root, "commit", "-qam", "B")
    sha_b = git(root, "rev-parse", "HEAD").stdout.strip()
    return sha_a, sha_b


def orphan_commit(root: Path) -> str:
    """侧枝孤儿 commit（非 main 祖先）。"""
    git(root, "checkout", "-q", "--orphan", "side")
    (root / "g.txt").write_text("s", encoding="utf-8")
    git(root, "add", "g.txt")
    git(root, "commit", "-qm", "S")
    sha = git(root, "rev-parse", "HEAD").stdout.strip()
    git(root, "checkout", "-q", "main")
    return sha


def oi_with_archive(sha: str, *, rid: str = "V-99", status: str = "closed", risk: str = "") -> str:
    """GREEN_OPEN_ITEMS ＋ §4.1 归档表（单行）。"""
    if not risk:
        risk = "已闭合（2026-12-02）；证据：commit " + sha + "（说明）"
    return GREEN_OPEN_ITEMS.rstrip() + (
        "\n#### 4.1 已闭合清单（self-test 归档表）\n\n"
        "| ID | 状态 | batch | owner | opened_at | deadline | audit_link | risk |\n"
        "|---|---|---|---|---|---|---|---|\n"
        f"| {rid} | {status} | 批 1 | repair-tech | 2026-12-01 | 批 1 出口前 | 33 §5.6 | {risk} |\n"
    ) + "\n"


def build_fixture(root: Path, *, oi: str, bugs: str, ledger: str, gate_trust: str) -> None:
    docs = root / "docs"
    docs.mkdir(parents=True)
    (docs / "open_items.md").write_text(oi, encoding="utf-8")
    (docs / "bugs.md").write_text(bugs, encoding="utf-8")
    (docs / "supervision_ledger.md").write_text(ledger, encoding="utf-8")
    (docs / "gate_trust.md").write_text(gate_trust, encoding="utf-8")


def self_test() -> int:
    today = datetime.date.today().isoformat()
    cand_ids = ["CAND-1-01", "CAND-1-02", "CAND-1-03", "CAND-1-04", "CAND-1-05", "CAND-2-01", "CAND-2-02", "CAND-2-03", "CAND-2-04", "CAND-3-01", "CAND-4-01"]
    cand_states = ["已闭合", "已修", "已修", "已闭合", "已修", "已修", "已修", "记录不动作", "已修", "已闭合", "已修"]
    cand_rows = "\n".join(
        CAND_ROW.format(n=cid.replace("CAND-", ""), state=s)
        for cid, s in zip(cand_ids, cand_states)
    )
    green_ledger = GREEN_LEDGER % cand_rows + "\n| 2026-12-01 | U-01 裁定 | 议题 | 已裁定（2026-12-01）：不阻塞 M3 |\n| 2026-12-01 | U-02 裁定 | 议题 | 已裁定（2026-12-01）：采纳试玩签收 |\n| 2026-12-01 | U-03 裁定 | 议题 | 已裁定（2026-12-01）：无导出需求 |\n"
    green_oi = GREEN_OPEN_ITEMS % ""
    green_gt = GREEN_GATE_TRUST % today
    cases: list[tuple[str, str, str, str, str, int, str]] = [
        ("全绿", green_oi, GREEN_BUGS, green_ledger, green_gt, 0, ""),
        ("J9 无 4.1 节 skip", green_oi, GREEN_BUGS, green_ledger, green_gt, 0, ""),
        ("J1 非法状态", green_oi.replace("| blocked |", "| opne |", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J1"),
        ("J2 closed 无 BUG 行", green_oi.replace("| V-09 | wontfix |", "| V-09 | closed |"), GREEN_BUGS, green_ledger, green_gt, 1, "J2"),
        ("J2 反向转自非 closed", green_oi, GREEN_BUGS + "\n| BUG-301 | A 组 | 转自:U-01 记录 | 永久 | 无 |\n", green_ledger, green_gt, 1, "J2"),
        ("J3 M3 行 risk 空", green_oi.replace("| 战斗参数数据驱动 |", "|  |", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J3"),
        ("J4 待分诊 11 行", green_oi.rstrip() + "\n" + "\n".join(f"| X{i} | open | 无 | repair-tech | 2026-12-01 | 未定 | 出处 | 风险 |" for i in range(11)), GREEN_BUGS, green_ledger, green_gt, 1, "J4"),
        ("J4 P0 未关", green_oi.replace("| 战斗参数数据驱动 |", "| P0 阻塞 M3 |", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J4"),
        ("J4 P1 写 ID 列", green_oi.replace("| A1 | open |", "| A1-P1 | open |", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J4"),
        ("J2 断表后续块仍解析", green_oi.replace("| V-09 | wontfix |", "\n| V-09 | closed |", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J2"),
        ("J5 超期 U 不降级", green_oi.replace("2026-12-01 | RK-033 收口时点 | ledger §3 U-01 裁定行", "2026-11-01 | 未定 | ledger §3 U-01 行", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J5"),
        ("J5 deadline 已过", green_oi.replace("RK-033 收口时点", "2026-11-01", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J5"),
        ("J5 已裁定无期不判超期", green_oi.replace("2026-12-01 | RK-033 收口时点", "2026-11-01 | 未定", 1), GREEN_BUGS, green_ledger, green_gt, 0, ""),
        ("J5 closed 不判超期", green_oi.replace(
            "| U-01 | blocked | 无（随 RK-033） | repair-tech | 2026-12-01 | RK-033 收口时点 | ledger §3 U-01 裁定行 |",
            "| U-01 | closed | BUG-901 | repair-tech | 2026-11-01 | 未定 | ledger §3 U-01 行 |",
            1), GREEN_BUGS + "\n| BUG-901 | A 组 | 转自:U-01 | 永久 | 无 |\n", green_ledger, green_gt, 0, ""),
        ("J6 幽灵 CAND", green_oi.replace("CAND-1-01", "CAND-9-99", 1), GREEN_BUGS, green_ledger, green_gt, 1, "J6"),
        ("J6 非终态缺行", green_oi, GREEN_BUGS, green_ledger.replace("CAND-1-02、", "", 1).replace("| CAND-1-02 | 说明1-02 | 已修 |", "| CAND-1-02 | 说明1-02 | 进行中 |", 1), green_gt, 1, "J6"),
        ("J7 stale-trust", green_oi, GREEN_BUGS, green_ledger, GREEN_GATE_TRUST % "2026-01-01", 1, "J7"),
        ("J8 excused 超 5 条", GREEN_OPEN_ITEMS % "\n".join(f"| p{i} | 理由 | Captain |" for i in range(6)), GREEN_BUGS, green_ledger, green_gt, 1, "J8"),
        ("J8 批准人非 Captain", GREEN_OPEN_ITEMS % "| p0 | 理由 | repair-tech |", GREEN_BUGS, green_ledger, green_gt, 1, "J8"),
        ("excused 1 条合法", GREEN_OPEN_ITEMS % "| p0 | 理由 | Captain |", GREEN_BUGS, green_ledger, green_gt, 0, ""),
    ]
    passed = 0
    for name, oi, bugs, ledger, gt, want_exit, red_id in cases:
        with tempfile.TemporaryDirectory(prefix="coi_st_") as td:
            root = Path(td)
            build_fixture(root, oi=oi, bugs=bugs, ledger=ledger, gate_trust=gt)
            result = check(root)
            got = result["exit_code"]
            ok = got == want_exit and (not red_id or any(not j["ok"] and j["id"].startswith(red_id) for j in result["judgements"]))
            if ok:
                passed += 1
                print(f"PASS case {name}: exit {got}")
            else:
                print(f"[FAIL] case {name}: want exit {want_exit} red {red_id}, got exit {got}")
    # ---- J9 归档行证据用例（需要真 git 仓库）----
    j9_specs = [
        ("J9 全绿归档", "ok", 0, ""),
        ("J9 状态非 closed", "status", 1, "J9"),
        ("J9 缺证据", "noevid", 1, "J9"),
        ("J9 sha 不存在", "badsha", 1, "J9"),
        ("J9 sha 非祖先", "orphan", 1, "J9"),
        ("J9 ID 重复主表", "dup", 1, "J9"),
    ]
    for name, mode, want_exit, red_id in j9_specs:
        with tempfile.TemporaryDirectory(prefix="coi_st_j9_") as td:
            root = Path(td)
            sha_a, _sha_b = make_repo(root)
            sha = sha_a
            if mode == "orphan":
                sha = orphan_commit(root)
            rid, status, risk = "V-99", "closed", ""
            if mode == "status":
                status = "open"
            elif mode == "noevid":
                risk = "已闭合（2026-12-02）"
            elif mode == "badsha":
                sha = "deadbeefdeadbeefdeadbeefdeadbeefdeadbeef"
            elif mode == "dup":
                rid = "U-01"
            build_fixture(root, oi=oi_with_archive(sha, rid=rid, status=status, risk=risk), bugs=GREEN_BUGS, ledger=green_ledger, gate_trust=green_gt)
            result = check(root)
            got = result["exit_code"]
            ok = got == want_exit and (not red_id or any(not j["ok"] and j["id"].startswith(red_id) for j in result["judgements"]))
            if ok:
                passed += 1
                print(f"PASS case {name}: exit {got}")
            else:
                print(f"[FAIL] case {name}: want exit {want_exit} red {red_id}, got exit {got}")
    total = len(cases) + len(j9_specs)
    print(f"check_open_items self-test: {passed}/{total}")
    return EXIT_OK if passed == total else EXIT_FAIL


if __name__ == "__main__":
    raise SystemExit(main())
