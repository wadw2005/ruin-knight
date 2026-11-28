extends SceneTree
## 命令行入口（--script，真写盘）：godot --headless --path . --script tools/build_sprite_frames.gd
## 场景入口（推荐，默认 dry-run）：godot --headless --path . scenes/tests/sprite_frames_build.tscn
## 历史注释称 --script 在 4.7 下会卡住不退出；2026-11-28 在 4.7.2 mono 实测同结构探针
## 连续 3 次 exit=0 正常退出（不卡），本入口保留作兜底。
## 2026-11-28 实测 --script 真写盘（write=true）：ok=true files=8，data/sprite_frames 8 个 .tres 仅
## sub_resource 随机 id 重排（builder:10-11 已知噪声，file size 不变），git restore 后 SHA256 逐一复原。
## 两个入口都只调 build() → validate_table()，判据只有一份。

const Builder = preload("res://tools/sprite_frames_builder.gd")


func _initialize() -> void:
	# 这个入口是「真生成」：显式 write=true
	var result: Dictionary = Builder.new().build(Builder.TABLE_PATH, Builder.OUT_DIR, true)
	print("[build_sprite_frames] ok=%s files=%d" % [str(result.ok), result.files.size()])
	for key: String in result.files:
		print("[build_sprite_frames] key=%s anims=%d path=%s" % [key, result.counts[key], result.files[key]])
	for err: String in result.errors:
		printerr("[build_sprite_frames] error=", err)
	quit(0 if result.ok else 1)
