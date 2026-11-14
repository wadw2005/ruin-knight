"""RK-020 合成图取样带明度拟合（style-bible §5.2 灰度判据）。

问题：中层「接地压暗」会让 y116..148（角色身体所占的带）整体变暗，
三层的合成图明度可能跌破 §5.2 门槛（角色 L=0.2645 → 带内需 ≥0.4645）。
做法：把压暗强度当成一个标量 ground_k，二分求解使合成图带内平均明度
最接近 BAND_TARGET（略高于门槛，留余量）。确定性、可复现，结果与参数一起打印。
"""

from __future__ import annotations

import numpy as np

LAYER_ORDER = ("far", "mid", "near")


def composite(layers: dict) -> np.ndarray:
    """按 far → mid → near 做 alpha 合成（黑底），返回 RGB uint8。"""
    ref = None
    for name in LAYER_ORDER:
        if name in layers:
            ref = layers[name]
            break
    h, w = ref.shape[:2]
    out = np.zeros((h, w, 3), np.float64)
    for name in LAYER_ORDER:
        img = layers.get(name)
        if img is None:
            continue
        a = img[..., 3:4].astype(np.float64) / 255.0
        out = out * (1.0 - a) + img[..., :3].astype(np.float64) * a
    return out.astype(np.uint8)


def lum(rgb: np.ndarray) -> np.ndarray:
    f = rgb.astype(np.float64) / 255.0
    return 0.2126 * f[..., 0] + 0.7152 * f[..., 1] + 0.0722 * f[..., 2]


def band_of(layers: dict, y0: int = 116, y1: int = 148) -> float:
    return float(lum(composite(layers))[y0:y1].mean())


def fit(build_mid, other: dict, target: float, lo: float = 0.0, hi: float = 1.2,
        iters: int = 9) -> tuple:
    """二分 ground_k（k 越大越暗），返回 (k, mid_img, band_L)。"""
    best = None
    for _ in range(iters):
        k = 0.5 * (lo + hi)
        layers = dict(other)
        layers["mid"] = build_mid(k)
        b = band_of(layers)
        cur = (k, layers["mid"], b)
        ok = b >= target
        if best is None:
            best = cur
        elif ok and (best[2] < target or b < best[2]):
            best = cur
        elif (not ok) and best[2] < target and abs(b - target) < abs(best[2] - target):
            best = cur
        if b < target:
            hi = k
        else:
            lo = k
    return best
