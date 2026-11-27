extends Node
## C2c 运行时探针（BUG-030）：三个测试脚本不再复制设计数值、物理帧内不再 free()。
## 用法：godot --headless --path . --scene scenes/tests/c2c_probe.tscn
## 纯静态读源码 + 读 data 资源，不实例化测试（三个测试本体由门禁实跑）。

const EXPECTED_TAGS: Array[String] = ["030"]
const JUMP_TEST: String = "res://tests/jump_height_test.gd"
const MOVE_TEST: String = "res://tests/movement_test.gd"
const L1_TEST: String = "res://tests/l1_traversal_test.gd"
const TUNING_PATH: String = "res://data/player_tuning.tres"

var _fails: int = 0
var _ran: Array[String] = []


func _ready() -> void:
	await _p_030()
	_report()


func _check(tag: String, ok: bool, detail: String) -> void:
	_ran.append(tag)
	if not ok:
		_fails += 1
	print("[probe] check tag=%s ok=%s %s" % [tag, str(ok), detail])


func _p_030() -> void:
	var jump: String = FileAccess.get_file_as_string(JUMP_TEST)
	var move: String = FileAccess.get_file_as_string(MOVE_TEST)
	var l1: String = FileAccess.get_file_as_string(L1_TEST)
	var tuning: Resource = load(TUNING_PATH)
	var violations: Array[String] = []
	if jump.contains("DESIGN_HEIGHT"):
		violations.append("jump_copy(DESIGN_HEIGHT)")
	if not jump.contains("jump_height"):
		violations.append("jump_not_derived")
	if jump.contains("56.0"):
		violations.append("jump_hardcoded_56.0")
	if move.contains("child.free()"):
		violations.append("move_free_in_frame")
	if not move.contains("queue_free()"):
		violations.append("move_no_queue_free")
	if move.contains("-56.0") or move.contains("56.0"):
		violations.append("move_hardcoded_56.0")
	if move.contains("absf(vx - 90.0)"):
		violations.append("move_hardcoded_vx90")
	if l1.contains("159.9") or l1.contains("3040.1"):
		violations.append("l1_hardcoded_camera_bounds")
	if not l1.contains("_min_camera_x"):
		violations.append("l1_not_derived")
	var jump_height: float = float(tuning.get("jump_height")) if tuning != null else -1.0
	var max_speed: float = float(tuning.get("max_speed")) if tuning != null else -1.0
	if tuning == null or jump_height <= 0.0 or max_speed <= 0.0:
		violations.append("tuning_unreadable")
	var ok: bool = violations.is_empty()
	_check("030", ok, "violations=%s jump_height=%.1f max_speed=%.1f" % [str(violations), jump_height, max_speed])


func _report() -> void:
	for tag: String in EXPECTED_TAGS:
		if not _ran.has(tag):
			_fails += 1
			print("[probe] not_run tag=%s" % tag)
	print("[probe] summary fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
