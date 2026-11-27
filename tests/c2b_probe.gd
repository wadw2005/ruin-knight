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


## BUG-028：非 debug build 的 _ready 提前 queue_free 后 _panel 恒 null，F2 不许崩；
## 同时 queue_free 后必须停掉 _process / _unhandled_input，不能当帧继续被访问。
func _p_028() -> void:
	var source: String = FileAccess.get_file_as_string("res://scripts/ui/feel_overlay.gd")
	var free_at: int = source.find("queue_free()")
	var stop_at: int = source.find("set_process(false)", free_at)
	var stops_ok: bool = free_at >= 0 and stop_at > free_at
	var overlay: CanvasLayer = (load("res://scripts/ui/feel_overlay.gd") as GDScript).new()
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_F2
	event.physical_keycode = KEY_F2
	event.pressed = true
	overlay.call("_unhandled_input", event)
	await _step(1)
	var panel_null: bool = overlay.get("_panel") == null
	overlay.free()
	_check("028", stops_ok and panel_null, "guarded=%s panel_null=%s" % [str(stops_ok), str(panel_null)])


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
