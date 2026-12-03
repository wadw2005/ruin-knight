extends Node
## 跳跃高度实测：干净平地连续实跳 5 次，落地时输出 apex_height 并与设计值比较。
## BUG-030：目标高度从 data/player_tuning.tres 读，测试不复制设计数值。

const PLAYER_SCENE: PackedScene = preload("res://scenes/player.tscn")
const TUNING_PATH: String = "res://data/player_tuning.tres"
const JUMP_TIMES: int = 5
const TOLERANCE: float = 3.0
const ACTIONS: Array[String] = ["move_left", "move_right", "move_down", "jump", "attack", "block", "pause"]

var _player: CharacterBody2D
var _world: Node2D
var _heights: Array[float] = []
var _fails: int = 0
var _target_height: float = 0.0


func _ready() -> void:
	var tuning: Resource = load(TUNING_PATH)
	if tuning == null:
		push_error("[test] jump_height tuning_missing path=%s" % TUNING_PATH)
		get_tree().quit(1)
		return
	_target_height = float(tuning.get("jump_height"))
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	add_child(_player)
	_world = Node2D.new()
	add_child(_world)
	_add_floor(0.0, 600.0, 0.0)
	await _step(3)
	await _run_jumps()
	_report()
	get_tree().quit(1 if _fails > 0 else 0)


func _run_jumps() -> void:
	for i: int in range(JUMP_TIMES):
		await _reset(120.0, 0.0)
		_player.last_apex_frames = 0
		_player.last_apex_height = 0.0
		_player.last_land_vy = 0.0
		Input.action_press("jump")
		await _step(1)
		Input.action_release("jump")
		var guard: int = 0
		while _player.last_apex_frames == 0 and guard < 60:
			await _step(1)
			guard += 1
		var apex_frames: int = _player.last_apex_frames
		var apex_height: float = _player.last_apex_height
		guard = 0
		var fall_frames: int = 0
		while not _player.is_on_floor() and guard < 120:
			await _step(1)
			guard += 1
			fall_frames += 1
		await _step(2)
		_heights.append(apex_height)
		var deviation: float = apex_height - _target_height
		print("[test] land n=%d apex_height=%.2f target=%.1f deviation=%+.2f apex_frames=%d fall_frames=%d land_vy=%.1f" % [i + 1, apex_height, _target_height, deviation, apex_frames, fall_frames, _player.last_land_vy])
		if absf(deviation) > TOLERANCE:
			_fails += 1
			print("[test] jump_height FAIL n=%d deviation=%+.2f tolerance=%.1f" % [i + 1, deviation, TOLERANCE])


func _report() -> void:
	var total: float = 0.0
	var minimum: float = _heights[0]
	var maximum: float = _heights[0]
	for height: float in _heights:
		total += height
		minimum = minf(minimum, height)
		maximum = maxf(maximum, height)
	var mean: float = total / float(_heights.size())
	var mean_deviation: float = mean - _target_height
	print("[test] jump_height summary n=%d min=%.2f max=%.2f mean=%.2f target=%.2f mean_deviation=%+.2f percent=%.1f%% tolerance=%.1f" % [_heights.size(), minimum, maximum, mean, _target_height, mean_deviation, mean_deviation / _target_height * 100.0, TOLERANCE])
	if _fails == 0:
		print("[test] jump_height PASS")
	else:
		print("[test] jump_height FAIL fails=%d" % _fails)


func _step(count: int) -> void:
	for i: int in range(count):
		await get_tree().physics_frame
		await get_tree().process_frame


func _release_all() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _add_floor(x: float, w: float, top: float) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x + w * 0.5, top + 8.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(w, 16.0)
	shape_node.shape = rect
	body.add_child(shape_node)
	_world.add_child(body)


func _reset(x: float, top: float) -> void:
	_release_all()
	_player.global_position = Vector2(x, top)
	_player.call("reset_motion_state")
	await _step(3)
