extends Node
## SpriteFrames 生成入口（committed 版；out/rk016/run_build_sprite_frames.tscn 只是本地副本）。
## 用法：godot --headless --path . scenes/tests/sprite_frames_build.tscn
## 为什么不用 tools/build_sprite_frames.gd（extends SceneTree + --script）：4.7 下会卡住不退出。

const Builder = preload("res://tools/sprite_frames_builder.gd")


func _ready() -> void:
	var result: Dictionary = Builder.new().build()
	print("[build_sprite_frames] ok=%s files=%d" % [str(result.ok), result.files.size()])
	for key: String in result.files:
		print("[build_sprite_frames] key=%s anims=%d path=%s" % [key, result.counts[key], result.files[key]])
	for err: String in result.errors:
		printerr("[build_sprite_frames] error=", err)
	get_tree().quit(0 if result.ok else 1)
