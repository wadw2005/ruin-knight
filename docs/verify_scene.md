# 验收场景速查（accept_*.tscn）

> 触发：任何「做/改验收场景、看板、预览页」任务，动笔前整篇读一遍（约 400 tokens）。
> 目的：不重复造场景、不再试错 Godot 4.7 API、不把时间花在自用截图上。
> 来源：2026-11-12 RK-016 验收场景（27 min / 3 次重启 / 6 张自用对比图的那一轮）。
> 配套：生成阶段的坑与省 token 做法见 `docs/art_gen_pitfalls.md`（本文件只管验收场景）。

---

## 0 起手三问（不确认就动手最贵）

1. 你要看哪几件事？——默认只给两页：状态页（2× 放大 + 框线 + 脚底线）+ 总览页（1× 平铺全部帧）。
2. 看板形态：你自己在场景里按键切页，还是要我截图发你？
3. 是否已有可比对的旧场景可复用？（见 §1）

时间轴、逐帧步进、存图这类附加页，等用户明确要看再加。

## 1 现成资产，先抄后写

**先看有没有可抄的**：`out/verify/` 留着历次验收场景的可运行副本——`accept_mossguard.gd` + `.tscn`（身体 + 武器双层）、
`accept_weapon.gd`（357 行，帧步进 + 逐状态截图）、`preview_hd.gd`、`review_hurt_death.gd`、`preview_guard.gd`、`preview_jump.gd`。
**`out/` 被 `.gitignore` 忽略、不入库**（口径见 `docs/credits.md` §0），新克隆里没有这些文件：
本地有就抄，本地没有就按下面的骨架自建，不要去找不存在的路径。

可抄的四种页面骨架（按需挑，别全做）：

- 状态页：2× 放大 + 框线 + 脚底线；
- 总览页：1× 平铺全部帧；
- MOTION / SHEETS / CHAIN 三页（身体 + 武器双层）：串播 + 逐帧时长 + 自检 + 存图；
- 单体 + 武器层：帧步进 + 逐状态截图。

`.tscn` 永远 6 行左右（ext_resource + Node2D + script），节点全部在 `_ready()` 里建；
不要手写复杂 .tscn，也不要为每个新需求 clone 一份脚本。

## 2 纹理加载：绕开 .godot/imported

```gdscript
func _tex(rel: String) -> Texture2D:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(rel)) != OK:
		push_error("[verify] load fail " + rel)
		return null
	var t := ImageTexture.new()
	t.set_image(img)
	return t
```

本会话内新生成/替换的 PNG 若走 `res://` + preload，会读到 `.ctex` 旧缓存；
`Image.load` 读原始文件，无缓存问题。因此**不要**为了预览去重启编辑器或删 `.godot/`。

## 3 SpriteFrames 逐帧时长与串播

- Godot 4.7 的 `SpriteFrames` **没有** `set_frame_duration`（只有 `get_frame_duration`）。
- 正确顺序：先 `add_frame(anim, tex)`，再 `set_frame(anim, idx, tex, duration)`；
  直接 `set_frame` 而不先 `add_frame` 会得到 `frames=0`。
- 混合帧率（6fps 前摇 + 12fps 落锤）必须：`set_animation_speed(anim, 1.0)` +
  每帧单独给 duration，否则整段按一个 fps 播。
- 一次性动作链：`set_animation_loop(anim, false)`。

```gdscript
sf.add_animation("play")
sf.set_animation_speed("play", 1.0)
sf.set_animation_loop("play", false)
for i in texs.size():
	sf.add_frame("play", texs[i])
for i in texs.size():
	sf.set_frame("play", i, texs[i], 1.0 / fps_for(i))
```

## 4 零偏移叠加（身体 32×32 + 武器条带 W×32）

- 两精灵都 `centered = true`、`offset = Vector2(0, -16)`，运行时零偏移。
- 条带宽 W 取偶数；身体贴 x = (W − 32) / 2，此时 W/2 = 16 + 该偏移，两个精灵中心重合：
  W=96 → 身体 x=32..63；W=48 → 身体 x=8..39。
- 帧宽不同的条带（32 与 96）各自用 `AtlasTexture` 的 region，帧数必须相等。
- `texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST`，否则 2× 放大发糊。
- 图层顺序 = `add_child` 顺序：武器先加 = 在身体之下。

## 5 画面文字与自检输出

- 自检只用 `print("[模块] check state=... frames=... feet_bottom=... verdict=ok")`；
  不要画到画面上——会和帧标签打架，改一次行距要重启一次。
- 总览页行距：格 32 px + 标签 ~10 px → 行距 ≥ 44；行距 38 会让标签压到下一行精灵。
- 字体 `ThemeDB.fallback_font`，`FONT_SIZE = 8`，文字色 `Color(0.92, 0.90, 0.78)`。
- 场景内坐标按 320×180 画；`project.godot` 窗口 1280×720 只是 4× 放大。
- 帧标签用短码（i1/w1/u1/s1/t1/d1），并在标题行写图例，省一行。

## 6 eval 与键位

- `godot_command eval` 多行：先把对象赋给变量再逐行调用；
  不要在缩进块里声明局部变量（会 `error 43`）。
- 切页 `posmod(page + 1, 3)`；键位固定：1/2/3 直选、TAB 轮页、ESC 退出；
  功能键 LEFT/RIGHT 换状态、UP/DOWN 单帧、SPACE 播放、G 参考框、H 图层开合、P 存图。
- 不确定 API 时：一次 `eval` 打印 `get_method_list()`，比重启场景试三遍快。

## 7 运行通道与实例归属

- 一律 `godot_run_project` / `godot_command` / `godot_screenshot`；
  **不要**用 pwsh 起 Godot（file sandbox 拦 user:// 写入 → signal 11）。
- 起场景前 `godot_ping`；返回 `external: true` 且不是本轮要的场景 → `eval get_tree().quit()` 退出后重开。
- 端口被占就传 `port=9092`（或下一个空闲端口）。
- 交付后同样 `eval get_tree().quit()`，别把实例留在 9090/9092。

## 8 截图成本

- `godot_screenshot` 返回 base64 → 落盘 `out/<任务>/shots/xxx.png` 再 `read_image`。
- 每张 `read_image` 都进上下文：给用户 1–2 张关键图即可；自用核验用一张 PIL 拼合图，
  不要逐帧看、也不要为每项指标各渲一张。
- 场景内 P 键存图：`get_viewport().get_texture().get_image().save_png(...)`。

## 9 配套脚本

- Python 解释器口径与 `docs/tools.md` §1 同一份：推荐 `py -3.12`；DSH 自带 Python 也可用（两者都带 numpy / Pillow）。
- 先 write 到 `out/<任务>/*.py` 再运行；不要 `python -c`。
- 长下载 / 长脚本用 `pwsh run_in_background = true` + `job_output` 轮询，
  避免 `run_code` 默认 120 s 超时。

## 10 交付前三条

1. `godot_validate_script` 通过；
2. 实跑一遍，stdout 出现 `check ... verdict=ok` 与 summary 行；
3. `eval get_tree().quit()` 退掉实例，且未改 `project.godot`、未动 `.godot/`。
