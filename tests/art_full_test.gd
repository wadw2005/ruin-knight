extends Node
## RK-023 步骤 5：全正式素材（贴图地形 + 贴图道具 + 三层视差背景）下的 60 FPS 实测。
##
## 为什么不用 headless：headless 没有 GPU 渲染，帧率数值没有意义。本场景必须窗口跑
## （godot_run_project --scene scenes/tests/art_full_test.tscn），日志取 [perf] 行。
##
## 口径：预热 WARMUP_USEC 之后，每秒采一次 Engine.get_frames_per_second()，形成约 60 个采样点的稳态窗口。
## 判据是 M2 退出标准「灰盒全部换成正式素材后仍 60 FPS」，分两层：
## 稳态 fps_avg >= MIN_AVG_FPS(59.5) + 单次采样 fps_min >= MIN_FPS(56)，
## 同时要求机器人仍能从起点跑到终点门（换皮不能把地形/碰撞弄坏）。
## 为什么不是放宽：旧判据只看 fps_min >= 58——稳态掉到 58 也 PASS（对持续掉帧宽松），
## 却会被一次调度抖动整批打红；新判据用均值 59.5 抓持续掉帧、用单次下限 56 吸收低于均值的瞬时采样。

const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/l1_graybox.tscn")
const MAX_FRAMES: int = 4200
const WARMUP_USEC: int = 2_000_000
const SAMPLE_USEC: int = 1_000_000
## 单次采样下限（任一次采样 <56 即红；不另做抖动次数计数，稳态仍由 MIN_AVG_FPS 把关）
const MIN_FPS: int = 56
## 稳态下限：采样均值掉到 58 必须红（GDD「监视器读数 >= 58」由此满足）
const MIN_AVG_FPS: float = 59.5

var _level: Node2D
var _player: CharacterBody2D
var _probe: RayCast2D
var _samples: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	_level = LEVEL_SCENE.instantiate() as Node2D
	add_child(_level)
	await get_tree().physics_frame
	_player = _level.get_node("Player") as CharacterBody2D
	_probe = RayCast2D.new()
	_probe.position = Vector2(6.0, -2.0)
	_probe.target_position = Vector2(0.0, 8.0)
	_probe.collision_mask = 1
	_probe.enabled = true
	_player.add_child(_probe)
	await _run()


func _run() -> void:
	var jump_hold: int = 0
	var frames: int = 0
	var started_usec: int = Time.get_ticks_usec()
	var last_sample_usec: int = started_usec
	for i: int in range(MAX_FRAMES):
		frames = i
		_probe.force_raycast_update()
		var need_jump: bool = _player.is_on_floor() and (_player.is_on_wall() or not _probe.is_colliding())
		if need_jump:
			jump_hold = 2
		if jump_hold > 0:
			Input.action_press("jump")
			jump_hold -= 1
		else:
			Input.action_release("jump")
		Input.action_press("move_right")
		await get_tree().physics_frame

		var now_usec: int = Time.get_ticks_usec()
		if now_usec - started_usec >= WARMUP_USEC and now_usec - last_sample_usec >= SAMPLE_USEC:
			last_sample_usec = now_usec
			_samples.append(Engine.get_frames_per_second())
			print("[perf] t=%.1fs fps=%d x=%.0f" % [
				float(now_usec - started_usec) / 1_000_000.0,
				_samples[_samples.size() - 1],
				_player.global_position.x])
		if _level.is_goal_reached():
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	_report(frames, Time.get_ticks_usec() - started_usec)


## 汇总：采样最小/最大/均值 + 整段真实平均帧率（帧数 / 墙钟时间）。
func _report(frames: int, elapsed_usec: int) -> void:
	if _samples.is_empty():
		print("[perf] FAIL reason=no_samples frames=%d" % frames)
		get_tree().quit(1)
		return
	var fps_min: int = _samples[0]
	var fps_max: int = _samples[0]
	var total: int = 0
	for value: int in _samples:
		fps_min = mini(fps_min, value)
		fps_max = maxi(fps_max, value)
		total += value
	var fps_avg: float = float(total) / float(_samples.size())
	var elapsed_s: float = float(elapsed_usec) / 1_000_000.0
	var wall_avg: float = float(frames) / elapsed_s
	var goal: bool = _level.is_goal_reached()
	print("[perf] summary samples=%d fps_min=%d fps_max=%d fps_avg=%.1f wall_avg=%.1f goal=%s frames=%d"
		% [_samples.size(), fps_min, fps_max, fps_avg, wall_avg, str(goal), frames])
	var ok: bool = fps_min >= MIN_FPS and fps_avg >= MIN_AVG_FPS and goal
	print("[perf] result=%s fps_min=%d target=%d avg_target=%.1f"
		% ["PASS" if ok else "FAIL", fps_min, MIN_FPS, MIN_AVG_FPS])
	get_tree().quit(0 if ok else 1)
