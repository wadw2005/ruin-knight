extends Node
## L1 灰盒通行验收：机器人持续右移，遇墙或前方无地面时起跳，从起点跑到终点门。

const LEVEL_SCENE: PackedScene = preload("res://scenes/levels/l1_graybox.tscn")
const MAX_FRAMES: int = 4200

var _level: Node2D
var _player: CharacterBody2D
var _camera: Camera2D
var _probe: RayCast2D
var _camera_violations: int = 0
## 相机允许范围由注入后的房间尺寸与半屏宽推导（BUG-030：测试不复制关卡数值）。
var _min_camera_x: float = 0.0
var _max_camera_x: float = 0.0
var _camera_y: float = 0.0


func _ready() -> void:
	_level = LEVEL_SCENE.instantiate() as Node2D
	## RK-035：L1 现在有真实敌人；通行测试只测地形/机关，进关前关闭战斗，敌人保持 dormant。
	_level.set("combat_enabled", false)
	add_child(_level)
	await get_tree().physics_frame
	_player = _level.get_node("Player") as CharacterBody2D
	_camera = _level.get_node("Camera2D") as Camera2D
	_probe = RayCast2D.new()
	_probe.position = Vector2(6.0, -2.0)
	_probe.target_position = Vector2(0.0, 8.0)
	_probe.collision_mask = 1
	_probe.enabled = true
	_player.add_child(_probe)
	## 相机在关卡 _ready 里被 set(room_width/room_height/...) 注入，这里读回真实值推导边界。
	var zoom_x: float = absf(_camera.zoom.x)
	var half_width: float = get_viewport().get_visible_rect().size.x * 0.5
	if zoom_x > 0.001:
		half_width /= zoom_x
	var room_width: float = float(_camera.get("room_width"))
	_min_camera_x = half_width
	_max_camera_x = maxf(room_width - half_width, half_width)
	_camera_y = float(_camera.get("room_height")) * 0.5
	await _run()


func _run() -> void:
	var jump_hold: int = 0
	var frames: int = 0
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
		if _camera.global_position.x < _min_camera_x - 0.1 or _camera.global_position.x > _max_camera_x + 0.1 or absf(_camera.global_position.y - _camera_y) > 0.1:
			_camera_violations += 1
		if _level.is_goal_reached():
			break
	Input.action_release("move_right")
	Input.action_release("jump")
	var respawns: int = _level.respawn_count()
	var goal: bool = _level.is_goal_reached()
	var x: float = _player.global_position.x
	print("[test] L1 frames=%d x=%.1f goal=%s respawns=%d camera_violations=%d" % [frames, x, str(goal), respawns, _camera_violations])
	if goal and respawns == 0 and _camera_violations == 0:
		print("[test] L1 PASS")
		get_tree().quit(0)
	else:
		print("[test] L1 FAIL")
		get_tree().quit(1)
