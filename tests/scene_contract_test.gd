extends Node
## RK-001/002/003 运行时契约检查：分辨率/拉伸/过滤、输入映射与碰撞层、玩家体型与碰撞盒。

var _fails: int = 0


func _ready() -> void:
	await get_tree().process_frame
	_check("RK001_viewport", int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 320 and int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 180, "viewport")
	_check("RK001_window", int(ProjectSettings.get_setting("display/window/size/window_width_override")) == 1280 and int(ProjectSettings.get_setting("display/window/size/window_height_override")) == 720, "window_override")
	_check("RK001_stretch", str(ProjectSettings.get_setting("display/window/stretch/mode")) == "canvas_items" and str(ProjectSettings.get_setting("display/window/stretch/scale_mode")) == "integer", "stretch")
	_check("RK001_filter", int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter")) == 0, "nearest")

	var actions: Array[String] = ["move_left", "move_right", "move_down", "jump", "attack", "block", "pause"]
	var all_mapped: bool = true
	var joypad_count: int = 0
	for action: String in actions:
		if not InputMap.has_action(action):
			all_mapped = false
			continue
		var has_key: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				has_key = true
			elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
				joypad_count += 1
		if not has_key:
			all_mapped = false
	_check("RK002_actions", all_mapped and joypad_count >= 7, "actions=%d joypad=%d" % [actions.size(), joypad_count])

	var layers: Array[String] = ["world", "player", "player_attack", "enemy", "enemy_attack", "projectile", "trigger", "one_way"]
	var layer_ok: bool = true
	for i: int in range(layers.size()):
		var value: String = str(ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % (i + 1)))
		if value != layers[i]:
			layer_ok = false
	_check("RK002_layers", layer_ok, "layer_names")

	var player_scene: PackedScene = preload("res://scenes/player.tscn")
	var player: CharacterBody2D = player_scene.instantiate() as CharacterBody2D
	add_child(player)
	await get_tree().physics_frame
	var shape_node: CollisionShape2D = player.get_node("CollisionShape2D") as CollisionShape2D
	var rect: RectangleShape2D = shape_node.shape as RectangleShape2D
	var body: Polygon2D = player.get_node("Body") as Polygon2D
	var body_rect: Rect2 = Rect2(body.polygon[0], Vector2.ZERO)
	for point: Vector2 in body.polygon:
		body_rect = body_rect.expand(point)
	var collision_bottom: float = shape_node.position.y + rect.size.y * 0.5
	_check("RK003_collision", rect.size == Vector2(8.0, 14.0) and absf(collision_bottom) <= 0.01, "size=%s bottom=%.2f" % [str(rect.size), collision_bottom])
	_check("RK003_body", body_rect.size == Vector2(16.0, 24.0) and absf(body_rect.end.y) <= 0.01, "body=%s" % str(body_rect))
	_check("RK003_layers", player.collision_layer == 2 and player.collision_mask == 129, "layer=%d mask=%d" % [player.collision_layer, player.collision_mask])

	print("[test] contract result fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _check(check_name: String, ok: bool, detail: String) -> void:
	if ok:
		print("[test] name=%s result=PASS detail=%s" % [check_name, detail])
	else:
		_fails += 1
		print("[test] name=%s result=FAIL detail=%s" % [check_name, detail])
