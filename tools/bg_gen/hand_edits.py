"""用户手改像素登记（2026-11-14 用户用 Pixelorama 手改后导出，m03491「五张全部采纳」）。

生成器重跑会把手改覆盖掉，所以把用户改动的像素逐段登记在这里，由各生成器在
K.enforce() 之前调用 apply_edits() 应用，保证「重跑 == 入库 PNG」逐像素一致。

每条 = (y, x0, x1, color)：x 闭区间；color 为十六进制色串 #rrggbb；None 表示清除为 alpha=0。
改色只覆盖 RGB 并把 alpha 置 255（背景层 alpha 只有 0/255 两态）。

所有条目在写任何像素前先经 validate_ops() 校验：图像形状、y/x 范围、颜色格式
任一不合法都直接 ValueError（带 scene/layer/下标），不再让 numpy 的负索引/
越界切片静默写错行。`py -3.12 tools/bg_gen/hand_edits.py --self-test` 跑校验自测。

除用户手改外，还包含一处历史基线差异：l2 远层 x209..222 y120..126 的塌砖坑，
入库版是旧版 wall_tiles「missing」变体（坑底整块 deep=ink），当前代码已改为
shade 主面 + 一行 deep（见 wall_tiles.py 注释），两者不同；为保持重跑一致，
该格按入库版登记。
"""
from __future__ import annotations

import argparse
import re

import numpy as np

EDITS = {
    ("l2_ruin", "far"): [
        (39, 102, 103, "#3a4466"),
        (39, 108, 108, "#3a4466"),
        (51, 57, 57, "#265c42"),
        (52, 58, 59, "#265c42"),
        (53, 58, 59, "#3e8948"),
        (53, 60, 61, "#265c42"),
        (54, 57, 57, "#3e8948"),
        (54, 58, 58, "#c0cbdc"),
        (54, 59, 60, "#3e8948"),
        (55, 57, 57, "#3e8948"),
        (55, 59, 59, "#265c42"),
        (55, 66, 66, "#3a4466"),
        (55, 69, 69, "#3a4466"),
        (55, 71, 71, "#3a4466"),
        (56, 58, 58, "#265c42"),
        (56, 59, 59, "#3e8948"),
        (56, 60, 60, "#265c42"),
        (57, 225, 225, "#265c42"),
        (58, 222, 222, "#3e8948"),
        (58, 224, 225, "#265c42"),
        (59, 221, 221, "#3e8948"),
        (59, 224, 225, "#3e8948"),
        (60, 223, 223, "#265c42"),
        (60, 224, 225, "#3e8948"),
        (61, 220, 220, "#3e8948"),
        (61, 222, 225, "#265c42"),
        (61, 226, 226, "#3e8948"),
        (62, 223, 223, "#3e8948"),
        (62, 224, 224, "#265c42"),
        (62, 225, 225, "#3e8948"),
        (62, 297, 297, "#3e8948"),
        (63, 223, 224, "#3e8948"),
        (63, 225, 225, "#265c42"),
        (63, 297, 297, "#3e8948"),
        (63, 299, 300, "#3e8948"),
        (63, 301, 301, "#265c42"),
        (63, 304, 304, "#265c42"),
        (64, 296, 297, "#3e8948"),
        (64, 298, 298, "#265c42"),
        (64, 299, 300, "#3e8948"),
        (64, 301, 301, "#265c42"),
        (64, 304, 304, "#265c42"),
        (65, 297, 297, "#265c42"),
        (65, 298, 298, "#c0cbdc"),
        (65, 299, 301, "#265c42"),
        (65, 302, 303, "#3e8948"),
        (65, 304, 304, "#265c42"),
        (66, 298, 300, "#265c42"),
        (66, 301, 301, "#3e8948"),
        (67, 297, 300, "#265c42"),
        (67, 301, 301, "#3e8948"),
        (68, 296, 296, "#265c42"),
        (68, 297, 297, "#3e8948"),
        (68, 298, 298, "#265c42"),
        (68, 299, 301, "#3e8948"),
        (69, 296, 298, "#3e8948"),
        (69, 299, 300, "#265c42"),
        (70, 297, 297, "#265c42"),
        (70, 298, 299, "#3e8948"),
        (72, 100, 100, "#265c42"),
        (73, 96, 96, "#265c42"),
        (73, 98, 98, "#265c42"),
        (73, 99, 99, "#3e8948"),
        (74, 95, 95, "#3e8948"),
        (74, 96, 96, "#265c42"),
        (74, 98, 98, "#265c42"),
        (75, 95, 95, "#265c42"),
        (75, 99, 99, "#265c42"),
        (76, 97, 97, "#3e8948"),
        (103, 72, 72, "#3a4466"),
        (104, 72, 73, "#8b9bb4"),
        (105, 72, 72, "#8b9bb4"),
        (106, 72, 73, "#8b9bb4"),
        (107, 72, 72, "#8b9bb4"),
        (120, 209, 222, "#262b44"),
        (121, 209, 222, "#262b44"),
        (122, 209, 222, "#262b44"),
        (123, 209, 222, "#262b44"),
        (124, 209, 222, "#262b44"),
        (125, 209, 209, "#262b44"),
        (125, 214, 222, "#262b44"),
    ],
    ("boss", "mid"): [
        (41, 81, 82, "#b86f50"),
        (41, 86, 86, "#b86f50"),
        (41, 88, 88, "#b86f50"),
        (41, 91, 92, "#b86f50"),
        (41, 96, 97, "#b86f50"),
        (41, 100, 100, "#b86f50"),
        (41, 102, 102, "#b86f50"),
        (41, 106, 106, "#b86f50"),
        (41, 109, 110, "#b86f50"),
        (41, 115, 115, "#b86f50"),
        (41, 122, 124, "#b86f50"),
        (41, 126, 126, "#b86f50"),
        (42, 80, 126, "#b86f50"),
        (43, 80, 82, "#e8b796"),
        (43, 83, 84, "#ead4aa"),
        (43, 85, 85, "#e8b796"),
        (43, 86, 86, "#ead4aa"),
        (43, 87, 91, "#e8b796"),
        (43, 92, 94, "#ead4aa"),
        (43, 95, 97, "#e8b796"),
        (43, 98, 98, "#ead4aa"),
        (43, 99, 100, "#e8b796"),
        (43, 101, 101, "#ead4aa"),
        (43, 102, 105, "#e8b796"),
        (43, 106, 106, "#ead4aa"),
        (43, 107, 107, "#e8b796"),
        (43, 108, 109, "#ead4aa"),
        (43, 110, 113, "#e8b796"),
        (43, 114, 114, "#ead4aa"),
        (43, 115, 116, "#e8b796"),
        (43, 117, 118, "#ead4aa"),
        (43, 119, 120, "#e8b796"),
        (43, 121, 121, "#ead4aa"),
        (43, 122, 123, "#e8b796"),
        (43, 124, 125, "#ead4aa"),
        (43, 126, 126, "#e8b796"),
        (55, 68, 68, None),
        (56, 65, 65, "#e8b796"),
        (56, 68, 69, "#e8b796"),
        (56, 75, 75, "#e8b796"),
        (56, 77, 78, "#e8b796"),
        (57, 68, 68, "#e8b796"),
        (57, 71, 71, "#e8b796"),
        (57, 73, 73, "#e8b796"),
        (57, 76, 76, "#e8b796"),
        (57, 79, 79, "#e8b796"),
        (58, 63, 64, None),
        (58, 67, 67, None),
        (59, 62, 62, None),
        (59, 71, 71, None),
        (59, 74, 74, None),
        (59, 76, 76, None),
        (60, 59, 59, None),
        (60, 66, 66, None),
        (60, 68, 68, None),
        (60, 72, 72, None),
        (61, 58, 58, None),
        (61, 60, 60, None),
        (61, 73, 73, None),
        (61, 78, 78, None),
        (61, 208, 208, "#b86f50"),
        (61, 210, 210, "#b86f50"),
        (61, 215, 215, "#b86f50"),
        (61, 218, 218, "#b86f50"),
        (123, 43, 46, "#e8b796"),
        (124, 43, 46, "#733e39"),
        (125, 81, 85, "#733e39"),
        (125, 86, 86, None),
    ],
}


HEX_RE = re.compile(r"^#[0-9a-fA-F]{6}$")


def validate_ops(img: np.ndarray, ops, scene: str, layer: str) -> None:
    """校验一组手改条目；任何一条不合法都在写像素前抛 ValueError。"""
    if not isinstance(img, np.ndarray) or img.ndim != 3 or img.shape[2] != 4:
        raise ValueError("%s/%s: image must be HxWx4 RGBA ndarray, got %r" % (scene, layer, getattr(img, "shape", None)))
    h, w = img.shape[:2]
    for i, op in enumerate(ops):
        if not isinstance(op, (tuple, list)) or len(op) != 4:
            raise ValueError("%s/%s[%d]: expected (y, x0, x1, color), got %r" % (scene, layer, i, op))
        y, x0, x1, color = op
        for name, value in (("y", y), ("x0", x0), ("x1", x1)):
            if not isinstance(value, int) or isinstance(value, bool):
                raise ValueError("%s/%s[%d]: %s must be int, got %r" % (scene, layer, i, name, value))
        if not 0 <= y < h:
            raise ValueError("%s/%s[%d]: y=%d outside 0..%d" % (scene, layer, i, y, h - 1))
        if not 0 <= x0 <= x1 < w:
            raise ValueError("%s/%s[%d]: x range %d..%d outside 0..%d (or x0>x1)" % (scene, layer, i, x0, x1, w - 1))
        if color is not None and (not isinstance(color, str) or not HEX_RE.match(color)):
            raise ValueError("%s/%s[%d]: color must be #rrggbb or None, got %r" % (scene, layer, i, color))


def apply_edits(img: np.ndarray, scene: str, layer: str) -> None:
    """把手改像素写到 img 上（原地修改）。scene/layer 没有登记时什么也不做。"""
    ops = EDITS.get((scene, layer))
    if not ops:
        return
    validate_ops(img, ops, scene, layer)
    for y, x0, x1, color in ops:
        if color is None:
            img[y, x0:x1 + 1] = 0
            continue
        r = int(color[1:3], 16)
        g = int(color[3:5], 16)
        b = int(color[5:7], 16)
        img[y, x0:x1 + 1, 0] = r
        img[y, x0:x1 + 1, 1] = g
        img[y, x0:x1 + 1, 2] = b
        img[y, x0:x1 + 1, 3] = 255


def _self_test() -> int:
    """Permanent probe: all registered edits valid; four malformed entries rejected."""
    probe = np.zeros((180, 320, 4), np.uint8)
    for (scene, layer), ops in EDITS.items():
        validate_ops(probe, ops, scene, layer)
    bad = [
        ("y", [(-1, 0, 0, "#ffffff")]),
        ("x", [(0, 0, 320, "#ffffff")]),
        ("xorder", [(0, 2, 1, "#ffffff")]),
        ("color", [(0, 0, 0, "#zzzzzz")]),
    ]
    failures = []
    for name, ops in bad:
        try:
            validate_ops(probe, ops, "self", name)
        except ValueError:
            continue
        failures.append(name)
    if failures:
        print("[hand_edits] self-test FAIL: %s" % ", ".join(failures))
        return 1
    print("[hand_edits] self-test PASS: registered=%d malformed_rejected=%d" % (len(EDITS), len(bad)))
    return 0


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="手改像素登记表校验")
    ap.add_argument("--self-test", action="store_true", help="跑登记表与四种坏条目的固定探针")
    args = ap.parse_args(argv)
    if args.self_test:
        return _self_test()
    ap.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
