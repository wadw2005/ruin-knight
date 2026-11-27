extends Node
## C2b 运行时探针（BUG-025 / 028 / 083 / 026）：朝向、调试层守卫、整数像素、房间尺寸注入。
## 用法：godot --headless --path . --scene scenes/tests/c2b_probe.tscn
## 顺序有意：083 先注入房间尺寸，026 用未注入的新实例判定「缺省 = 未注入」。
## 注意（缺陷单 D8）：083 与 026 同文件，083 必须自己注入尺寸，不能吃 026 的静止假绿。

const EXPECTED_TAGS: Array[String] = ["025", "028", "083", "026"]

var _fails: int = 0
var _ran: Array[String] = []


func _ready() -> void:
	await _p_025()
	await _p_028()
	await _p_083()
	await _p_026()
	_report()


func _step(frames: int) -> void:
	for index: int in range(frames):
		await get_tree().physics_frame


func _check(tag: String, ok: bool, detail: String) -> void:
	_ran.append(tag)
	if not ok:
		_fails += 1
	print("[probe] check tag=%s ok=%s %s" % [tag, str(ok), detail])


## BUG-025：武器层缺资源（sprite_frames = null）时，身体朝向也必须翻转。
func _p_025() -> void:
	var player: CharacterBody2D = load("res://scenes/player.tscn").instantiate()
	add_child(player)
	await _step(3)
	var body: AnimatedSprite2D = player.get_node("Sprite") as AnimatedSprite2D
	var weapon: AnimatedSprite2D = player.get_node("WeaponSprite") as AnimatedSprite2D
	weapon.sprite_frames = null
	Input.action_press("move_left")
	await _step(3)
	var left_flip: bool = body.flip_h
	Input.action_release("move_left")
	Input.action_press("move_right")
	await _step(3)
	var right_flip: bool = body.flip_h
	Input.action_release("move_right")
	_check("025", left_flip and not right_flip, "no_weapon_left=%s right=%s" % [str(left_flip), str(right_flip)])
	player.queue_free()
	await _step(2)


## BUG-028：release 构建下 _ready 走 _shutdown_for_release()。queue_free() 当帧仍在树里，
## 必须已停掉 _process / _unhandled_input。静态钉住「_ready 调该方法、方法里先停后 free」，
## 动态把这条真实退场路径跑一遍：停用标志、仍在树、已排队、下一帧真的消失。
func _p_028() -> void:
	var source: String = FileAccess.get_file_as_string("res://scripts/ui/feel_overlay.gd")
	var guard_at: int = source.find("if not OS.is_debug_build():")
	var call_at: int = source.find("_shutdown_for_release()", guard_at)
	var stop_at: int = source.find("\tset_process(false)", call_at)
	var free_at: int = source.find("\tqueue_free()", call_at)
	var static_ok: bool = guard_at >= 0 and call_at > guard_at and stop_at > call_at and free_at > stop_at
	var overlay: CanvasLayer = (load("res://scripts/ui/feel_overlay.gd") as GDScript).new() as CanvasLayer
	add_child(overlay)
	await _step(1)
	var panel_built: bool = overlay.get("_panel") != null
	overlay.call("_shutdown_for_release")
	var in_tree: bool = overlay.is_inside_tree()
	var stops_ok: bool = (not overlay.is_processing()) and (not overlay.is_processing_unhandled_input())
	var queued: bool = overlay.is_queued_for_deletion()
	var alive: WeakRef = weakref(overlay)
	await _step(2)
	var gone: bool = alive.get_ref() == null
	_check("028", static_ok and panel_built and in_tree and stops_ok and queued and gone,
		"static_ok=%s panel_built=%s in_tree=%s stops=%s queued=%s gone=%s" % [
			str(static_ok), str(panel_built), str(in_tree), str(stops_ok), str(queued), str(gone)])


## BUG-083：抖动偏移必须参与取整，最终位置是整数像素。
func _p_083() -> void:
	var target: Node2D = Node2D.new()
	target.position = Vector2(200.0, 148.0)
	add_child(target)
	var camera: Camera2D = (load("res://scripts/camera/follow_camera.gd") as GDScript).new() as Camera2D
	camera.set("room_width", 3200.0)
	camera.set("room_height", 180.0)
	camera.set("target", target)
	add_child(camera)
	await _step(3)
	camera.set("shake_offset", Vector2(0.5, 0.5))
	await _step(1)
	var pos: Vector2 = camera.global_position
	var ok: bool = pos.is_equal_approx(pos.round())
	_check("083", ok, "pos=%s rounded=%s" % [str(pos), str(pos.round())])
	camera.queue_free()
	target.queue_free()
	await _step(2)


## BUG-026：缺省 room_width / room_height 必须是「未注入」，不许静默套用 L1 的 3200x180。
func _p_026() -> void:
	var camera: Camera2D = (load("res://scripts/camera/follow_camera.gd") as GDScript).new() as Camera2D
	var target: Node2D = Node2D.new()
	target.position = Vector2(900.0, 148.0)
	add_child(target)
	camera.set("target", target)
	add_child(camera)
	await _step(4)
	var before_valid: Variant = camera.get("_room_valid")
	var before_pos: Vector2 = camera.global_position
	camera.set("room_width", 3200.0)
	camera.set("room_height", 180.0)
	await _step(4)
	var after_valid: Variant = camera.get("_room_valid")
	var after_pos: Vector2 = camera.global_position
	var ok: bool = before_valid == false and before_pos == Vector2.ZERO \
			and after_valid == true and after_pos != Vector2.ZERO
	_check("026", ok, "before_valid=%s before_pos=%s after_valid=%s after_pos=%s" % [str(before_valid), str(before_pos), str(after_valid), str(after_pos)])
	camera.queue_free()
	target.queue_free()
	await _step(2)


func _report() -> void:
	for tag: String in EXPECTED_TAGS:
		if not _ran.has(tag):
			_fails += 1
			print("[probe] not_run tag=%s" % tag)
	print("[probe] summary fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
