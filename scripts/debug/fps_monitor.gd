extends Node
## 帧率自检：每 1 秒输出一次 [debug] fps=。

var _elapsed: float = 0.0
var _frames: int = 0


func _ready() -> void:
	print("[debug] fps_monitor ready")


func _process(delta: float) -> void:
	_elapsed += delta
	_frames += 1
	if _elapsed >= 1.0:
		print("[debug] fps=%d frames=%d" % [Engine.get_frames_per_second(), _frames])
		_elapsed = 0.0
		_frames = 0
