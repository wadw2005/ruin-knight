# RK-021 交接文档：UI 素材（玩家血条 60×4 / Boss 血条 200×5 / 8×8 字模，0 gen）

> 自包含交接。新对话只需读本文件 + `.github/copilot-instructions.md` 即可接手，不必回溯 RK-021 的对话。
> 本轮只做**素材**：GDD §8 的 HUD 实现属 RK-037（玩家血条）与 RK-045（Boss 血条/界面），见 §9。

## 1. 目标与验收（素材全部通过，用户已验收 2026-11-14，见 §7）

**目标**：交付 `docs/backlog.md:71` 要求的 UI 素材——玩家血条 60×4、Boss 血条 200×5、8×8 字模，尺寸对上 GDD §8.1 的屏幕位置 (8,8)/(60,160)，字色 `#ead4aa` + 1 px `#181425`，全程序化 0 gen。

1. 6 张 PNG 入库：5 张血条在 `assets/ui/`、1 张字模图集在 `assets/fonts/`，命名符合 style-bible §7.2；
2. 血条尺寸 60×4 / 200×5，放在 (8,8)/(60,160) 后右缘 68 / 260，均在 320×180 内；
3. 颜色 100% 落在 Endesga 32 内、无纯黑、alpha 只有 0/255；
4. 全部 PNG 外轮廓 1 px `#181425` 闭合（`assets/ui`、`assets/fonts` **不**在 `OUTLINE_EXEMPT_DIRS` 内）；
5. 字模 64 字符、单元格 8×8、等宽 advance 8、行高 8，`UIFont8x8.build()` 一行可用；
6. 每条血条有满条 + 空槽两张，HUD 能只靠"叠两张 + 裁切"表现掉血，不需要额外填充片；
7. 验收场景 headless 跑出 `summary bars=5 font_chars=64 verdict=ok`；
8. 三条自检 exit 0（§7）；
9. 用户验收通过（2026-11-14），按用户要求提交存档点（见 §10）；HUD 接口属后续任务（RK-037/RK-045）。

## 2. 交付清单

| 文件 | 尺寸 | 色数 | 用途 | md5 |
| --- | --- | --- | --- | --- |
| `assets/ui/ui_player_hp_bar_full_60x4.png` | 60×4 | 3 | 玩家满条（`#63c74d` 上 / `#3e8948` 下） | `34413e9a0b034e4189e9180003e9c3fe` |
| `assets/ui/ui_player_hp_bar_track_60x4.png` | 60×4 | 2 | 玩家空槽（`#262b44`） | `27f142e3efa323dfb1996c496b3c5c18` |
| `assets/ui/ui_boss_hp_bar_full_200x5.png` | 200×5 | 4 | Boss 阶段一满条（`#feae34`/`#f77622`/`#d77643`） | `e4406c62b9d1c807e8f355cba25ebec9` |
| `assets/ui/ui_boss_hp_bar_p2_full_200x5.png` | 200×5 | 4 | Boss 阶段二满条（`#f6757a`/`#e43b44`/`#a22633`） | `73a8847eae65568212a2b60b985806c6` |
| `assets/ui/ui_boss_hp_bar_track_200x5.png` | 200×5 | 2 | Boss 空槽 | `fca4058856e25d4112e38911db7efc83` |
| `assets/fonts/ui_font_8x8_atlas_128x32.png` | 128×32 | 2 | 8×8 字模图集（16 列 × 4 行 = 64 字符） | `072d10660ba095b3c02d07741e0b6322` |

- 6 个 `.import` 已生成（Nearest / 无 mipmap / lossless），uid：`uid://1wu5td3wirg8k`（玩家满条）、`uid://3fwuafrmcx1vp`（玩家空槽）、`uid://2mmaq1j5b6l9k`（Boss 满条）、`uid://29r9c1y0apbnl`（阶段二）、`uid://2zmiyubi2atjp`（Boss 空槽）、`uid://u2fn7aihqsb6`（字模图集）。重生成命令：`python out/rk018/mkimport.py <6 个 rel 路径>`（已有则跳过，别洗 uid）。
- 生成器（入库）：`tools/ui_gen/build_ui.py`——确定性、零随机、自带色板/alpha/描边断言；`--check` 只对已存在 PNG 跑断言。
- 加载器（入库）：`scripts/ui/ui_font_8x8.gd`（`class_name UIFont8x8`）。
- 记录：`art_source/prompts/rk021_ui.md`（六问 + 报废说明 + 逐张 md5）。
- 验收场景：`out/verify/accept_rk021.tscn` + `accept_rk021.gd`（不入库，`out/` 被 gitignore）。

## 3. 尺寸口径（一处必须知道的取舍）

GDD §8.1 写「玩家血条 60×4 px + 1 px 边框」「Boss 血条 200×5 px」，两种读法：边框外扩（62×6 / 202×7）或边框计入（60×4 / 200×5）。

**本批采用"边框计入"**：60×4 里 `#181425` 边框占最外 1 px，内部可填色区域 58×2；Boss 200×5 内部 198×3。理由：

1. 放在 GDD 指定坐标 (8,8)/(60,160) 上，右缘分别是 x=68 / x=260，与 320 宽画面的右侧留白对称；
2. "外扩"读法会多 2 px，Boss 条右缘到 262，任何按 200 宽写的裁切/血条分隔线（GDD §8.1 的 50% 竖线在 x=160）都会错位 1–2 px；
3. 验收标准原文是"尺寸与 (8,8)/(60,160) 对"，按总面积算 60×4 / 200×5 才"对"。

若后续有需求改为外扩口径：只改 `build_ui.py` 的 `BARS` 表（宽高各 +2、内部行数不变），重跑即可；不要把已有 PNG 手改。

## 4. HUD 接入配方（RK-037 / RK-045 直接照抄）

### 4.1 玩家血条（(8,8)，60×4）

```gdscript
var bar := TextureProgressBar.new()
bar.texture_under = load("res://assets/ui/ui_player_hp_bar_track_60x4.png")
bar.texture_progress = load("res://assets/ui/ui_player_hp_bar_full_60x4.png")
bar.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT
bar.nine_patch_stretch = false          # UI 是 1× 原生像素，禁止九宫拉伸
bar.step = 0.0
bar.min_value = 0.0
bar.max_value = 100.0
bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
bar.position = Vector2(8, 8)
bar.size = Vector2(60, 4)               # 必须等于纹理尺寸
```

- 掉血 = `bar.value = hp`；裁切处露出 `texture_under` 的 `#262b44`，外框仍由下层空槽提供，**不会出现半截边框**。
- 两张纹理同尺寸同边框，叠起来像素级对齐；不需要再画独立填充片（那种图外圈是填充色，过不了 `check_palette` 的描边检查，见记录 §3）。
- 位置必须是整数；`texture_filter` 必须 Nearest，否则 4× 放大后血条边缘发糊。
- GDD §8.1 的"血条残影（P2）"未做：实现时加第二个 `TextureProgressBar`（同图、`modulate.a≈0.35`）做二次插值即可，不需要新素材。

### 4.2 Boss 血条（(60,160)，200×5）

同上，把两张纹理换成 `ui_boss_hp_bar_track_200x5.png` + `ui_boss_hp_bar_full_200x5.png`，`position = Vector2(60, 160)`、`size = Vector2(200, 5)`。

- **阶段二变红**：只把 `texture_progress` 换成 `ui_boss_hp_bar_p2_full_200x5.png`（`texture_under` 不变），无需重载场景。
- GDD §8.1 的"50% 处 1 px 竖线"（P1）未做：属 HUD 绘制，推荐在 `bar` 上叠一个 1 px 宽的 `ColorRect`（`#181425` 或 `#ead4aa`）于 `x = 60 + 100`；不要改素材。

### 4.3 像素对齐清单

1. `bar.position` 与 `bar.size` 用整数；
2. `CanvasItem.TEXTURE_FILTER_NEAREST`；
3. 父节点不要带 0.5 偏移或非整数缩放（项目 320×180 → 1280×720 是 4× 整数放大，安全）；
4. 血条与画布同一 `CanvasLayer`（建议 `layer = 10`），不要放进视差/世界节点下。

## 5. 8×8 字模接入

```gdscript
var font: FontFile = UIFont8x8.build()     # scripts/ui/ui_font_8x8.gd，class_name 直用
var label := Label.new()
label.add_theme_font_override("font", font)
label.add_theme_font_size_override("font_size", 8)
label.text = "HP 88/100"
```

- **只支持 8 px**：`fixed_size = 8`，图集是 1× 原生像素。设其它字号会走缩放，像素会糊；需要大字用 `scale` 整数倍或另做图集。
- 字符集（64 个，顺序即图集行优先）：`space A–Z 0–9 . , : ; ! ? ' " - + / % ( ) < > = * # & @ [ ] _ $ ~ |`；**无小写字母**，界面文字统一大写（GDD §8.2「中英混排只保留数字与英文」）。确需小写须新开记录扩图集，不要在图集里挤。
- 颜色已烘进图集（`#ead4aa` 字身 + `#181425` 描边），**不要**再用 `font_color` 染色，也不要把 `outline_size` 设成 >0（会叠第二层描边）；需要淡出只调 `modulate.a`。
- 度量：advance 8、ascent 8、descent 0、行高 8，等宽；`get_string_size("RK-021", …, 8) == (48, 8)`。
- 图集加载优先读磁盘 PNG（编辑器/开发态不依赖 `.ctex`），导出包里回落到已导入资源，所以 `assets/fonts/*.import` 必须一起提交（已提交）。
- 未提供 `.fnt`/`.ttf`：等宽 8 px 的 BMFont 对 8×8 网格没有额外信息量，而 `FontFile` 由脚本直接构造更可控（导出安全、无额外导入器）。

## 6. 生成器与复跑

```bash
# 生成（覆盖写 assets/ui/*.png 与 assets/fonts/ui_font_8x8_atlas_128x32.png）
python tools/ui_gen/build_ui.py
# 只跑断言（不写盘）
python tools/ui_gen/build_ui.py --check
```

输出逐行 `[ui_gen] file=… size=… md5=…`，最后 `[ui_gen] summary files=6 charset=64 cell=8 verdict=ok`，退出码 0。

- 确定性：脚本内无随机数、无时间/环境依赖；56 个字形（含空格）由 `GLYPHS` 字符网格硬编码，重放字节一致（§2 的 md5 可复现）。
- 断言在写盘**后**逐像素复核：色板归属、alpha 0/255、轮廓环 `#181425`（与 `tools/pixelize.py` 的 `silhouette_ring` 同语义，内孔边界也算环）。
- 改色/改尺寸只改脚本顶部常量表（`BARS` / `GLYPHS` / `CHARSET`），**不要手改 PNG**。
- 字符集上限锁在 16×4=64（断言 `len(CHARSET) == COLS*ROWS`）；加字符要把 `ROWS` 改成 5（128×40）并同步 `scripts/ui/ui_font_8x8.gd` 的 `ROWS`，并新开记录。

## 7. 验收场景与自检（2026-11-14 实测）

```bash
# 无窗自检（3 s）
<godot> --headless --path . out/verify/accept_rk021.tscn --quit-after 5
# 期望 8 行 check + 1 行 summary
```

实测输出（全部 `verdict=ok`）：

```text
[verify] check bar=ui_player_hp_bar_full_60x4.png size=(60, 4) expected=(60, 4) verdict=ok
[verify] check bar=ui_player_hp_bar_track_60x4.png size=(60, 4) expected=(60, 4) verdict=ok
[verify] check bar=ui_boss_hp_bar_track_200x5.png size=(200, 5) expected=(200, 5) verdict=ok
[verify] check bar=ui_boss_hp_bar_full_200x5.png size=(200, 5) expected=(200, 5) verdict=ok
[verify] check bar=ui_boss_hp_bar_p2_full_200x5.png size=(200, 5) expected=(200, 5) verdict=ok
[verify] check palette bad=0 half=0 gap=0 verdict=ok
[verify] check font chars=64 missing=0 height=8.0 text_w=48.0 verdict=ok
[verify] summary bars=5 font_chars=64 verdict=ok
```

自检（三条，2026-11-14 均 exit 0）：

```bash
python tools/check_palette.py --strict      # 109 张 PASS（bad=0、alpha 仅 0/255、44 张免描边）
python tools/check_art_source.py --strict   # 46 张原图 / 19 条记录 PASS
python tools/check_constitution.py          # 全项 PASS
```

有窗截图：`out/rk021/shots/accept_rk021_1x.png`（1280×720 = 4× 放大），画面左上为玩家血条 1× 与 3×，中上部为 64 字符样张，下方为 Boss 三条（空槽 / 阶段一 / 阶段二）。

## 8. 已知取舍与未做

| 项 | 状态 | 说明 |
| --- | --- | --- |
| 血条"边框计入尺寸"口径 | 已采纳 | §3；若改口径只改生成器常量 |
| 独立无边框填充片 | 不提供 | 外圈是填充色，过不了描边检查；HUD 用"空槽 + 裁切满条"替代 |
| 血条残影（GDD P2） | 未做 | 属 HUD，同图二次插值即可，无需素材 |
| Boss 阶段分隔线（GDD P1） | 未做 | 属 HUD 绘制（1 px ColorRect），不要烘进 PNG |
| 小写字母 / 其它字号 | 未做 | 界面文字统一大写、只用 8 px；扩字符需新开记录 |
| `.fnt` / `.ttf` 字体文件 | 不提供 | 理由见 §5，`UIFont8x8.build()` 足够 |
| `assets/fonts/` 授权说明 | 不需 | 本批无第三方字体，图集是自制 5×6 骨架 |
| HUD 节点/场景 | 未做 | RK-037（玩家血条）、RK-045（Boss 血条/四界面）；本轮只交付素材 |

## 9. 后续任务清单（拿到本文件即可开工）

1. **RK-037 玩家血条 HUD**：按 §4.1 建 `TextureProgressBar`，接 `player_health` 信号；残影（P2）按 §4.1 末段加第二层。
2. **RK-045 Boss 血条与界面**：按 §4.2 建条，阶段二换 `texture_progress`；50% 分隔线用 `ColorRect`；四界面（主菜单/暂停/死亡/通关）文字统一 `UIFont8x8.build()` + 全大写。
3. **交互提示（GDD §8.1 P2）**：8×8 字模即可排，无需新素材。
4. **别名/本地化**：若将来要中文，8×8 字模不含汉字——必须在 §6 的 `CHARSET`/`ROWS` 与新记录里立项，不要临时拼图。
5. 后续若再动本批素材，把 §2 的 6 张 PNG + 6 个 `.import` + `tools/ui_gen/build_ui.py` + `scripts/ui/ui_font_8x8.gd`（及其 `.gd.uid`，编辑器首次导入生成）+ 记录 + 本文件 + `docs/backlog.md` 一起提交；commit message 按 AGENTS.md 三段式写尺寸/md5 与三条自检退出码。

## 10. 存档点

- 2026-11-14：RK-021 素材入库（6 PNG + 6 `.import` + 生成器 + 加载器 + 记录 + 本交接 + `docs/backlog.md` 状态更新），commit 首行 `feat(rk021)`，hash 见 `git log --oneline --grep=rk021`。
- 未随本次提交：`out/`（gitignore）、`scripts/ui/ui_font_8x8.gd.uid`（编辑器首次导入才生成）。
