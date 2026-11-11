"""tools/pixelize.py 的自检（stdlib unittest，无需 pytest）。

跑法（需要带 Pillow / numpy 的 Python）：
    python tests/test_pixelize.py -v
    python -m unittest tests.test_pixelize -v
"""

from __future__ import annotations

import contextlib
import io
import json
import os
import shutil
import sys
import unittest
from pathlib import Path

os.environ.setdefault("PIXELIZE_NO_GUI", "1")

import numpy as np  # noqa: E402
from PIL import Image, ImageFilter  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import pixelize as P  # noqa: E402

PALETTE_PATH = ROOT / "docs" / "palette" / "endesga-32.hex"


def hexc(h: str) -> tuple[int, int, int]:
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def make_sprite() -> np.ndarray:
    """造一张 32x32、颜色全部合规、边缘丰富的测试精灵。"""
    img = np.zeros((32, 32, 4), np.uint8)
    stone_lit = hexc("8b9bb4")
    stone_top = hexc("c0cbdc")
    moss = hexc("3e8948")
    rust = hexc("d77643")
    outline = hexc("181425")
    dark = hexc("3a4466")

    img[8:32, 8:24] = (*stone_lit, 255)
    img[9, 9:23] = (*stone_top, 255)
    img[13:18, 11:16] = (*moss, 255)
    img[24:27, 10:22] = (*rust, 255)
    img[27:30, 11:15] = (*dark, 255)
    img[8:32, 8] = (*outline, 255)
    img[8:32, 23] = (*outline, 255)
    img[8, 8:24] = (*outline, 255)
    img[31, 8:24] = (*outline, 255)
    return img


def save(arr: np.ndarray, path: Path) -> Path:
    Image.fromarray(arr, "RGBA").save(path, format="PNG")
    return path


def fake_pixelize(src: np.ndarray, cell: int = 8, noise: int = 4, blur: float = 0.0) -> np.ndarray:
    """模拟 AI 的「伪像素」输出：NEAREST 放大 + 噪点（可选模糊）。"""
    big = Image.fromarray(src, "RGBA").resize(
        (src.shape[1] * cell, src.shape[0] * cell), Image.NEAREST
    )
    if blur > 0:
        big = big.filter(ImageFilter.GaussianBlur(blur))
    arr = np.array(big, np.uint8).astype(np.int16)
    rng = np.random.default_rng(1234)
    n = rng.integers(-noise, noise + 1, size=arr[:, :, :3].shape)
    arr[:, :, :3] = np.clip(arr[:, :, :3] + n, 0, 255)
    if blur > 0:
        # 模糊会把 alpha 拉出中间值，二值化前先归一
        a = arr[:, :, 3]
        arr[:, :, 3] = np.where(a >= 128, 255, 0)
    return arr.astype(np.uint8)


def run_cli(argv: list[str]) -> tuple[int, str, str]:
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = P.main(argv)
    return code, out.getvalue(), err.getvalue()


def load_png(path: Path) -> np.ndarray:
    """读成 RGBA uint8（用 with 关文件，避免 ResourceWarning）。"""
    with Image.open(path) as im:
        return np.array(im.convert("RGBA"), np.uint8)


def png_size(path: Path) -> tuple[int, int]:
    with Image.open(path) as im:
        return im.size


def visible(arr: np.ndarray) -> np.ndarray:
    """只取不透明像素的 RGB，用于逐像素比对。"""
    return arr[arr[:, :, 3] == 255][:, :3]


class PixelizeTest(unittest.TestCase):
    def setUp(self) -> None:
        # 临时目录放在工作区内：Windows 的 %TEMP% 会被文件沙箱拒绝写入。
        self.tmp = Path(__file__).resolve().parent / "_tmp_pixelize" / self._testMethodName
        shutil.rmtree(self.tmp, ignore_errors=True)
        self.tmp.mkdir(parents=True, exist_ok=True)
        self.src = make_sprite()
        self.palette = P.load_palette(PALETTE_PATH)

    def tearDown(self) -> None:
        shutil.rmtree(self.tmp, ignore_errors=True)

    def test_01_idempotent(self) -> None:
        """已是 1 px 的 32x32 图，原样进出。"""
        path = save(self.src, self.tmp / "knight.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli([str(path), "-o", str(out_dir)])
        self.assertEqual(code, P.EXIT_OK, stderr + stdout)
        out_png = out_dir / "knight_32x32.png"
        self.assertTrue(out_png.is_file())
        out = load_png(out_png)
        self.assertEqual(out.shape, (32, 32, 4))
        self.assertTrue(np.array_equal(out, self.src), "幂等测试：输出应与输入逐像素相同")
        rep = json.loads((out_dir / "knight_32x32_report.json").read_text("utf-8"))
        self.assertEqual(rep["cell"], 1)
        self.assertEqual(rep["palette_bad"], 0)
        self.assertEqual(rep["semi_alpha"], 0)

    def test_02_roundtrip_auto(self) -> None:
        """x8 放大 + 噪点，自动检测块大小后还原。"""
        fake = fake_pixelize(self.src, cell=8, noise=4)
        path = save(fake, self.tmp / "fake.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [str(path), "--target", "32x32", "-o", str(out_dir)]
        )
        self.assertEqual(code, P.EXIT_OK, stderr + stdout)
        rep = json.loads((out_dir / "fake_32x32_report.json").read_text("utf-8"))
        self.assertEqual(rep["cell"], 8, f"块大小检测失败：{rep}")
        out = load_png(out_dir / "fake_32x32.png")
        self.assertTrue(
            np.array_equal(visible(out), visible(self.src)), "还原后可见像素应与原图一致"
        )

    def test_03_roundtrip_blur(self) -> None:
        """x8 放大 + 模糊 + 噪点（更接近真实 AI 输出），允许极少量差异。"""
        fake = fake_pixelize(self.src, cell=8, noise=3, blur=1.0)
        path = save(fake, self.tmp / "blurry.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [str(path), "--pixel-size", "8", "--target", "32x32", "-o", str(out_dir)]
        )
        self.assertEqual(code, P.EXIT_OK, stderr + stdout)
        out = load_png(out_dir / "blurry_32x32.png")
        diff = int((visible(out) != visible(self.src)).any(axis=1).sum())
        total = visible(self.src).shape[0]
        self.assertLessEqual(diff, max(1, int(total * 0.02)), f"差异像素 {diff}/{total}")

    def test_04_palette_and_alpha(self) -> None:
        """输出必须 32x32、调色板外 = 0、半透明 = 0、脚底贴底。"""
        fake = fake_pixelize(self.src, cell=8)
        path = save(fake, self.tmp / "fake2.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [
                str(path),
                "--target",
                "32x32",
                "--canvas",
                "32x32",
                "--anchor",
                "center_bottom",
                "-o",
                str(out_dir),
            ]
        )
        self.assertEqual(code, P.EXIT_OK, stderr + stdout)
        out = load_png(out_dir / "fake2_32x32.png")
        self.assertEqual(out.shape, (32, 32, 4))
        alpha = out[:, :, 3]
        self.assertEqual(int(((alpha > 0) & (alpha < 255)).sum()), 0)
        pal = {tuple(int(v) for v in c) for c in self.palette.tolist()}
        bad = [tuple(int(v) for v in px) for px in out[:, :, :3][alpha == 255].tolist()]
        self.assertEqual([c for c in bad if c not in pal], [])
        self.assertEqual(int(alpha[31].max()), 255, "脚底应贴帧底")
        self.assertTrue((out_dir / "fake2_32x32_x8.png").is_file())
        self.assertEqual(png_size(out_dir / "fake2_32x32_x8.png"), (32 * 8, 32 * 8))

    def test_05_oversize_canvas(self) -> None:
        """目标超出画布 -> 报错退出，且不写任何文件。"""
        path = save(self.src, self.tmp / "big.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [str(path), "--target", "40x40", "--canvas", "32x32", "-o", str(out_dir)]
        )
        self.assertEqual(code, P.EXIT_IMAGE_FAIL)
        self.assertIn("fail", stderr)
        self.assertFalse(out_dir.exists() and any(out_dir.iterdir()))

    def test_06_dither_rejected(self) -> None:
        path = save(self.src, self.tmp / "d.png")
        code, stdout, stderr = run_cli(
            [str(path), "--dither", "ordered", "-o", str(self.tmp / "out")]
        )
        self.assertEqual(code, P.EXIT_ARGS)
        self.assertIn("none", stderr)

    def test_07_empty_dir(self) -> None:
        empty = self.tmp / "empty"
        empty.mkdir()
        code, stdout, stderr = run_cli([str(empty)])
        self.assertEqual(code, P.EXIT_ARGS)
        self.assertIn("没有找到", stderr)

    def test_08_unknown_bg(self) -> None:
        path = save(self.src, self.tmp / "b.png")
        code, stdout, stderr = run_cli([str(path), "--bg", "magic"])
        self.assertEqual(code, P.EXIT_IMAGE_FAIL)
        self.assertIn("--bg", stderr)

    def test_09_key_background(self) -> None:
        """白色背景 -> 抠掉后仍是同一张精灵。"""
        canvas = np.zeros((32, 32, 4), np.uint8)
        canvas[:, :] = (255, 255, 255, 255)
        canvas[8:32, 8:24] = self.src[8:32, 8:24]
        path = save(canvas, self.tmp / "white.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [str(path), "--bg", "#ffffff", "--pixel-size", "1", "--canvas", "32x32",
             "-o", str(out_dir)]
        )
        self.assertEqual(code, P.EXIT_OK, stderr + stdout)
        out = load_png(out_dir / "white_32x32.png")
        self.assertEqual(int((out[:, :, 3] == 255).sum()),
                         int((self.src[:, :, 3] == 255).sum()))

    def test_10_snap_feet(self) -> None:
        """带透明底的帧：--snap-feet 把最低不透明行推到画布最后一行。"""
        floating = self.src.copy()
        floating[30:32, :] = 0  # 底部留 2 px 透明，模拟浮空的 AI 帧
        path = save(floating, self.tmp / "float.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [
                str(path),
                "--pixel-size",
                "1",
                "--canvas",
                "32x32",
                "--snap-feet",
                "-o",
                str(out_dir),
            ]
        )
        self.assertEqual(code, P.EXIT_OK, stderr + stdout)
        out = load_png(out_dir / "float_32x32.png")
        self.assertEqual(int(out[:, :, 3][31].max()), 255, "脚底应贴帧底")
        rep = json.loads((out_dir / "float_32x32_report.json").read_text("utf-8"))
        self.assertEqual(rep["feet_row"], 31)

    def test_11_sheet(self) -> None:
        """多帧横向拼条带：帧距 0、每帧等宽、脚底行一致。"""
        paths = []
        for i in (1, 2, 3):
            p = self.tmp / f"f{i}.png"
            save(self.src, p)
            paths.append(p)
        out_dir = self.tmp / "out"
        sheet = out_dir / "knight_idle_sheet_3f_32x32.png"
        code, stdout, stderr = run_cli(
            [str(p) for p in paths]
            + [
                "--pixel-size",
                "1",
                "--canvas",
                "32x32",
                "--snap-feet",
                "--sheet",
                str(sheet),
                "-o",
                str(out_dir),
            ]
        )
        self.assertEqual(code, P.EXIT_OK, stderr + stdout)
        self.assertEqual(png_size(sheet), (32 * 3, 32))
        rep = json.loads(
            (out_dir / "knight_idle_sheet_3f_32x32_report.json").read_text("utf-8")
        )
        self.assertEqual(rep["n"], 3)
        self.assertEqual(rep["frame_w"], 32)
        self.assertEqual(rep["strip_w"], 96)
        self.assertEqual(rep["feet_rows"], [31, 31, 31])

    def test_12_require_body(self) -> None:
        """--require-body 超过上限即失败，且不写产物。"""
        path = save(self.src, self.tmp / "tall.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [
                str(path),
                "--pixel-size",
                "1",
                "--canvas",
                "32x32",
                "--require-body",
                "16x16",
                "-o",
                str(out_dir),
            ]
        )
        self.assertEqual(code, P.EXIT_IMAGE_FAIL)
        self.assertIn("require-body", stderr)
        self.assertFalse(out_dir.exists() and any(out_dir.iterdir()))

    def test_13_sheet_mismatch(self) -> None:
        """帧尺寸不一致时拼条带失败。"""
        a = save(self.src, self.tmp / "a.png")
        small = self.src[8:24, 8:24].copy()
        b = save(small, self.tmp / "b.png")
        out_dir = self.tmp / "out"
        code, stdout, stderr = run_cli(
            [str(a), str(b), "--pixel-size", "1", "--sheet",
             str(out_dir / "s.png"), "-o", str(out_dir)]
        )
        self.assertEqual(code, P.EXIT_IMAGE_FAIL)
        self.assertIn("帧尺寸不一致", stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
