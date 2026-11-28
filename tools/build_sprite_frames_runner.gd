extends Node
## SpriteFrames 生成入口（committed 版；out/rk016/run_build_sprite_frames.tscn 只是本地副本）。
## 用法：godot --headless --path . scenes/tests/sprite_frames_build.tscn        # 默认 dry-run，只校验
##       RK_BUILD_WRITE=1 godot --headless --path . scenes/tests/sprite_frames_build.tscn   # 真落盘
## 为什么仍保留本场景入口：默认 dry-run 可安全进回归。历史注释称 --script（tools/build_sprite_frames.gd）
## 在 4.7 下会卡住不退出；2026-11-28 在 4.7.2 mono 实测同结构探针连续 3 次 exit=0（不卡），
## 该入口保留作兜底。--script 的 write=true 真写盘 2026-11-28 实测 ok=true files=8。
## 本场景 RK_BUILD_WRITE=1 分支同实测（BUG-115）：ok=true files=8，8 个 .tres 与备份语义一致
## （动画名/帧数/帧率/循环/图集 region 全等），文本差异只有 sub_resource id 与动画数组顺序；
## git restore 后 8 文件 SHA256 逐一复原。两个入口都只调 build() → validate_table()。
## 为什么默认 dry-run：这个场景在 noheadless 回归里会被跑，旧版每次都改写 data/sprite_frames/*.tres
## 并剥掉 uid（2026-11-15 实测 35 行 diff），把校验脚本变成了生成器。

const Builder = preload("res://tools/sprite_frames_builder.gd")


func _ready() -> void:
	var write: bool = OS.get_environment("RK_BUILD_WRITE") == "1"
	var result: Dictionary = Builder.new().build(Builder.TABLE_PATH, Builder.OUT_DIR, write)
	print("[build_sprite_frames] mode=%s ok=%s files=%d" % [
		"write" if write else "dry_run", str(result.ok), result.files.size(),
	])
	for key: String in result.files:
		print("[build_sprite_frames] key=%s anims=%d path=%s" % [key, result.counts[key], result.files[key]])
	for err: String in result.errors:
		printerr("[build_sprite_frames] error=", err)
	get_tree().quit(0 if result.ok else 1)
