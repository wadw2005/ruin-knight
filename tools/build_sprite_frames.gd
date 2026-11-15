extends SceneTree
## 命令行入口：godot --headless --path . --script tools/build_sprite_frames.gd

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
