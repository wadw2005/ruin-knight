extends Node
## C1 运行时探针（BUG-023 / 027 / 029）：headless 跑 L1 灰盒，退出码判定。
## 用法：godot --headless --path . --scene scenes/tests/c1_probe.tscn
## 每条先红后绿；断言只读状态与日志事实，不写 res://（无副作用）。

const EXPECTED_TAGS: Array[String] = ["023", "027", "029"]

var _fails: int = 0
var _ran: Array[String] = []
var _level: Node = null
var _player: Node2D = null


func _ready() -> void:
	_level = load("res://scenes/levels/l1_graybox.tscn").instantiate()
	add_child(_level)
	await _step(3)
	_player = _level.get_node("Player") as Node2D
	await _p_023()
	await _p_027()
	await _p_029()
	_report()


func _step(frames: int) -> void:
	for index: int in range(frames):
		await get_tree().physics_frame


func _check(tag: String, ok: bool, detail: String) -> void:
	_ran.append(tag)
	if not ok:
		_fails += 1
	print("[probe] check tag=%s ok=%s %s" % [tag, str(ok), detail])


## BUG-023：未过存档点掉出 fall_limit，必须回到关卡出生点（不是 (0,0)）。
func _p_023() -> void:
	var spawn: Vector2 = Vector2(_level.get("layout").player_spawn)
	var before: int = int(_level.get("_respawn_count"))
	_player.velocity = Vector2.ZERO
	_player.global_position = Vector2(520.0, 300.0)
	await _step(4)
	var pos: Vector2 = _player.global_position
	var checkpoint: Vector2 = _level.get("_checkpoint_position")
	var after: int = int(_level.get("_respawn_count"))
	var ok: bool = after == before + 1 and checkpoint.is_equal_approx(spawn) \
			and absf(pos.x - spawn.x) <= 1.0 and pos.y >= 100.0
	_check("023", ok, "checkpoint=%s spawn=%s player=%s respawns=%d" % [str(checkpoint), str(spawn), str(pos), after - before])
	_player.global_position = spawn
	_player.velocity = Vector2.ZERO
	await _step(2)


## BUG-027：离开区域要清零 _active_zone，回访要重新打 zone_enter。
func _p_027() -> void:
	_player.set_physics_process(false)
	_player.global_position = Vector2(500.0, 148.0)
	await _step(3)
	var first: String = String(_level.get("_active_zone"))
	_player.global_position = Vector2(-50.0, 148.0)
	await _step(3)
	var after_exit: String = String(_level.get("_active_zone"))
	_player.global_position = Vector2(500.0, 148.0)
	await _step(3)
	var revisit: String = String(_level.get("_active_zone"))
	_player.set_physics_process(true)
	var ok: bool = first == "S1_traverse" and after_exit == "" and revisit == "S1_traverse"
	_check("027", ok, "first=%s after_exit=%s revisit=%s" % [first, after_exit, revisit])


## BUG-029：先碰 2 号再回碰 1 号，重生点保持最高 id，但 1 号灯必须点亮（不许静默）。
func _p_029() -> void:
	var layout: Resource = _level.get("layout")
	var xs: Dictionary = {}
	var props: Array = layout.get("props")
	for placement: Resource in props:
		var prop: Resource = placement.get("prop")
		if prop != null and String(prop.get("behavior")) == "checkpoint":
			xs[int(placement.get("id"))] = float(placement.get("x"))
	if not (xs.has(1) and xs.has(2)):
		_check("029", false, "checkpoint_props_missing ids=%s" % str(xs.keys()))
		return
	_player.set_physics_process(false)
	var ground_y: float = 148.0
	_player.global_position = Vector2(float(xs[2]), ground_y)
	await _step(3)
	var count2: int = int(_level.get("_checkpoint_count"))
	var pos2: Vector2 = _level.get("_checkpoint_position")
	_player.global_position = Vector2(float(xs[1]), ground_y)
	await _step(3)
	var count1: int = int(_level.get("_checkpoint_count"))
	var pos1: Vector2 = _level.get("_checkpoint_position")
	var pillar: Node = _level.get_node_or_null("CheckpointPillar1")
	var lit: bool = false
	if pillar is AnimatedSprite2D:
		lit = String((pillar as AnimatedSprite2D).animation) == "light"
	elif pillar is Polygon2D:
		lit = (pillar as Polygon2D).color != Color(0.0, 0.0, 0.0, 0.0)
	_player.set_physics_process(true)
	var ok: bool = count2 == 2 and count1 == 2 and pos1.is_equal_approx(pos2) and lit
	_check("029", ok, "count2=%d count1=%d pos2=%s pos1=%s pillar1_lit=%s" % [count2, count1, str(pos2), str(pos1), str(lit)])


func _report() -> void:
	for tag: String in EXPECTED_TAGS:
		if not _ran.has(tag):
			_fails += 1
			print("[probe] not_run tag=%s" % tag)
	print("[probe] summary fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
