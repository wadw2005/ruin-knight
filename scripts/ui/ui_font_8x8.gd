class_name UIFont8x8
extends RefCounted
## 8×8 等宽像素字体加载器（RK-021）。
## 图集 assets/fonts/ui_font_8x8_atlas_128x32.png：16 列 × 4 行、单元格 8×8，
## 字符顺序与 CHARS 一致（行优先）；每字 5×6 主体 + 1 px #181425 描边。
## 用法：label.add_theme_font_override("font", UIFont8x8.build())

const CELL: int = 8
const COLS: int = 16
const ROWS: int = 4
const ATLAS_PATH: String = "res://assets/fonts/ui_font_8x8_atlas_128x32.png"
const CHARS: String = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:;!?'\"-+/%()<>=*#&@[]_$~|"


## 构建 FontFile；图集缺失时返回 null 并报错。
static func build() -> FontFile:
	var img: Image = _load_atlas_image()
	if img == null:
		push_error("[ui_font] atlas_missing path=%s" % ATLAS_PATH)
		return null
	if img.get_width() != COLS * CELL or img.get_height() != ROWS * CELL:
		push_error("[ui_font] atlas_size unexpected size=%s" % img.get_size())
		return null
	var key: Vector2i = Vector2i(CELL, 0)
	var font: FontFile = FontFile.new()
	font.fixed_size = CELL
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.set_texture_image(0, key, 0, img)
	for i: int in CHARS.length():
		var code: int = CHARS.unicode_at(i)
		var col: int = i % COLS
		var row: int = i / COLS
		var uv: Rect2 = Rect2(float(col * CELL), float(row * CELL), float(CELL), float(CELL))
		font.set_glyph_texture_idx(0, key, code, 0)
		font.set_glyph_uv_rect(0, key, code, uv)
		font.set_glyph_size(0, key, code, Vector2(CELL, CELL))
		font.set_glyph_offset(0, key, code, Vector2(0, -CELL))
		font.set_glyph_advance(0, CELL, code, Vector2(CELL, 0))
	font.set_cache_ascent(0, CELL, float(CELL))
	font.set_cache_descent(0, CELL, 0.0)
	return font


## 磁盘上有原始 PNG 时直接读（编辑器/开发态，不依赖 .ctex 导入缓存）；
## 导出包里没有源文件，退回已导入资源。
static func _load_atlas_image() -> Image:
	var abs_path: String = ProjectSettings.globalize_path(ATLAS_PATH)
	if FileAccess.file_exists(abs_path):
		var raw: Image = Image.new()
		if raw.load(abs_path) == OK:
			return raw
	if ResourceLoader.exists(ATLAS_PATH):
		var tex: Texture2D = load(ATLAS_PATH) as Texture2D
		if tex != null:
			return tex.get_image()
	return null
