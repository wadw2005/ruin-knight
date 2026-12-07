extends Node
## RK-038 批 8A：L2 成品灰盒 S0–S4 区段验收探针。
## 只读场景状态，不模拟输入；每 case 有独立帧上限，末尾自 quit。

const L2: PackedScene = preload("res://scenes/levels/l2_ruin.tscn")
const MAXF: int = 5400

var _dt: float = 1.0 / 60.0
var _fails: int = 0
var _seen: int = 0
var _level: Node = null
var _player: CharacterBody2D = null


func _ready() -> void:
	_dt = 1.0 / float(Engine.physics_ticks_per_second)
	await _build()
	if _level == null or _player == null:
		_summary()
		get_tree().quit(1)
		return
	await _c_bg()
	await _c_terrain()
	await _c_hole()
	await _c_spike_pit()
	await _c_collapse()
	await _c_cp1()
	await _c_s2()
	await _c_s3()
	await _c_s4()
	await _c_enemy_count()
	await _c_enemy_zones()
	_summary()
	get_tree().quit(1 if _fails > 0 else 0)


func _build() -> void:
	_level = L2.instantiate()
	if _level == null:
		return
	_level.set("combat_enabled", false)
	add_child(_level)
	_player = _level.get_node_or_null("Player") as CharacterBody2D
	await _step(2)


func _step(frames: int) -> void:
	for _i: int in range(frames):
		if _seen >= MAXF:
			_check("L2_MAXF", false, "seen=%d" % _seen)
			_summary()
			get_tree().quit(1)
			return
		await get_tree().physics_frame
		_seen += 1


func _check(tag: String, ok: bool, detail: String) -> void:
	if not ok:
		_fails += 1
	print("[probe] check tag=%s ok=%s detail=(%s)" % [tag, str(ok), detail])


func _summary() -> void:
	print("[probe] summary fails=%d" % _fails)


func _layout() -> Resource:
	return _level.get("layout") as Resource


func _segments() -> Array:
	var layout: Resource = _layout()
	return layout.get("segments")


func _platforms() -> Array:
	return _level.get("_collapse_platforms")


func _spawned() -> Array:
	return _level.get("_spawned_enemies")


func _find_enemy(target: String) -> Node2D:
	var spawned: Array = _spawned()
	for enemy in spawned:
		if enemy is Node2D and String(enemy.name) == target:
			return enemy as Node2D
	return null


func _find_spring() -> Node:
	for child in _level.get_children():
		if child is Area2D and child.has_method("is_used"):
			return child
	return null


func _c_bg() -> void:
	var bg: Node = _level.get_node_or_null("Background")
	var key: String = ""
	var z: int = 0
	if bg != null:
		key = String(bg.get("scene_key"))
		var bg2: Node2D = bg as Node2D
		if bg2 != null:
			z = bg2.z_index
	var far_ok: bool = false
	var mid_ok: bool = false
	var near_ok: bool = false
	if bg != null:
		far_ok = _scroll_ok(bg, "BgFar", 0.2)
		mid_ok = _scroll_ok(bg, "BgMid", 0.5)
		near_ok = _scroll_ok(bg, "BgNear", 0.8)
	var ok: bool = bg != null and key == "l2_ruin" and z == -10 and far_ok and mid_ok and near_ok
	_check("L2_bg", ok, "key=%s z=%d far=%s mid=%s near=%s" % [key, z, str(far_ok), str(mid_ok), str(near_ok)])


func _scroll_ok(bg: Node, layer_name: String, want: float) -> bool:
	var node: Node = bg.get_node_or_null(layer_name)
	if node is Parallax2D:
		var s: Vector2 = (node as Parallax2D).scroll_scale
		return absf(s.x - want) <= 0.001 and absf(s.y - 1.0) <= 0.001
	return false


func _c_terrain() -> void:
	var terrain: TileMapLayer = _level.get_node_or_null("Terrain") as TileMapLayer
	var path: String = ""
	var cells: int = 0
	var pos: Vector2 = Vector2.ZERO
	var z: int = 0
	var collision: bool = true
	var skins: int = 0
	if terrain != null:
		if terrain.tile_set != null:
			path = terrain.tile_set.resource_path
		cells = terrain.get_used_cells().size()
		pos = terrain.position
		z = terrain.z_index
		collision = terrain.collision_enabled
		for child in terrain.get_children():
			if String(child.name).begins_with("Skin"):
				skins += 1
	var ok: bool = terrain != null and path.ends_with("temple_tileset.tres") and absf(pos.x) <= 0.01 and absf(pos.y - 4.0) <= 0.01 and z == -2 and not collision and cells == 977 and skins == 0
	_check("L2_terrain", ok, "cells=%d pos=(%.1f,%.1f) z=%d collision=%s skins=%d path=%s" % [cells, pos.x, pos.y, z, str(collision), skins, path])


func _c_hole() -> void:
	var segments: Array = _segments()
	var hole: Rect2 = Rect2()
	var hole_found: bool = false
	var bank_x: float = -1.0
	for seg in segments:
		if bool(seg.get("hole")):
			hole = seg.get("rect")
			hole_found = true
		elif hole_found and String(seg.get("kind")) == "ground":
			var r: Rect2 = seg.get("rect")
			if absf(r.position.x - hole.end.x) <= 0.01 and bank_x < 0.0:
				bank_x = r.position.x
	var platforms: Array = _platforms()
	var expected_x: Array[float] = [328.0, 376.0, 424.0, 472.0]
	var geom_ok: bool = platforms.size() == 4
	var detail: String = ""
	for i: int in range(platforms.size()):
		var pl: Node2D = platforms[i] as Node2D
		var shape_node: CollisionShape2D = pl.get_node_or_null("Collision") as CollisionShape2D
		var size: Vector2 = Vector2.ZERO
		if shape_node != null and shape_node.shape is RectangleShape2D:
			size = (shape_node.shape as RectangleShape2D).size
		var visual: CanvasItem = pl.get_node_or_null("Visual") as CanvasItem
		var one_ok: bool = absf(pl.global_position.x - expected_x[i]) <= 0.5 and absf(pl.global_position.y - 124.0) <= 0.5 and absf(size.x - 16.0) <= 0.01 and absf(size.y - 16.0) <= 0.01 and visual != null and visual.visible and not bool(pl.call("is_collapsed"))
		geom_ok = geom_ok and one_ok
		detail += "%d:(%.1f,%.1f,%.0fx%.0f,%s) " % [i, pl.global_position.x, pl.global_position.y, size.x, size.y, str(one_ok)]
	var ok: bool = hole_found and absf(hole.position.x - 320.0) <= 0.01 and absf(hole.position.y - 148.0) <= 0.01 and absf(hole.size.x - 192.0) <= 0.01 and absf(hole.size.y - 16.0) <= 0.01 and absf(bank_x - 512.0) <= 0.01 and geom_ok
	_check("L2_hole", ok, "hole=%s bank=%.1f platforms=%d %s" % [str(hole), bank_x, platforms.size(), detail])


func _c_spike_pit() -> void:
	var segments: Array = _segments()
	var hole: Rect2 = Rect2()
	var found_hole: bool = false
	for seg in segments:
		if bool(seg.get("hole")):
			hole = seg.get("rect")
			found_hole = true
	var platforms: Array = _platforms()
	var top: float = 0.0
	if platforms.size() > 0:
		var pl: Node2D = platforms[0] as Node2D
		var shape_node: CollisionShape2D = pl.get_node_or_null("Collision") as CollisionShape2D
		if shape_node != null and shape_node.shape is RectangleShape2D:
			top = pl.global_position.y - (shape_node.shape as RectangleShape2D).size.y * 0.5
	var fall_limit: float = float(_layout().get("fall_limit"))
	var overlap: int = 0
	for seg in segments:
		if bool(seg.get("hole")) or bool(seg.get("collapse")):
			continue
		var r: Rect2 = seg.get("rect")
		if r.position.x < hole.end.x and r.end.x > hole.position.x and absf(r.position.y - 148.0) <= 0.01:
			overlap += 1
	var ok: bool = found_hole and absf(hole.size.x - 192.0) <= 0.01 and absf(hole.end.y - 164.0) <= 0.01 and absf(top - 116.0) <= 0.01 and fall_limit > hole.end.y and overlap == 0
	_check("L2_spike_pit", ok, "hole_w=%.1f bottom=%.1f top=%.1f fall=%.1f overlap=%d" % [hole.size.x, hole.end.y, top, fall_limit, overlap])


func _c_collapse() -> void:
	var platforms: Array = _platforms()
	if platforms.size() < 1:
		_check("L2_collapse", false, "no_platforms")
		return
	var platform: Node = platforms[0]
	_player.set_physics_process(false)
	_player.global_position = Vector2(328.0, 116.0)
	_player.velocity = Vector2.ZERO
	var drop_start: int = _seen
	await _step(1)
	var wait_drop: int = 0
	while not bool(platform.call("is_collapsed")) and wait_drop < 60:
		await _step(1)
		wait_drop += 1
	var drop_frames: int = _seen - drop_start
	var dropped: bool = bool(platform.call("is_collapsed"))
	await _step(2)
	var visual: CanvasItem = platform.get_node_or_null("Visual") as CanvasItem
	var layer_off: bool = platform.collision_layer == 0
	var hidden: bool = visual != null and not visual.visible
	_player.global_position = Vector2(600.0, 148.0)
	await _step(2)
	var reset_start: int = _seen
	var wait_reset: int = 0
	while bool(platform.call("is_collapsed")) and wait_reset < 150:
		await _step(1)
		wait_reset += 1
	var reset_frames: int = _seen - reset_start
	var restored: bool = not bool(platform.call("is_collapsed"))
	await _step(2)
	var layer_on: bool = platform.collision_layer == 1
	var shown: bool = visual != null and visual.visible
	## 第二次塌落后触发坠落重生，验证重生路径调用 reset_now（R2）。
	var before_respawn: int = int(_level.call("respawn_count"))
	_player.global_position = Vector2(328.0, 116.0)
	await _step(1)
	var wait_drop2: int = 0
	while not bool(platform.call("is_collapsed")) and wait_drop2 < 60:
		await _step(1)
		wait_drop2 += 1
	_player.global_position = Vector2(600.0, 148.0)
	await _step(2)
	_player.global_position = Vector2(600.0, 300.0)
	var wait_respawn: int = 0
	while int(_level.call("respawn_count")) <= before_respawn and wait_respawn < 30:
		await _step(1)
		wait_respawn += 1
	var respawn_reset: bool = not bool(platform.call("is_collapsed")) and platform.collision_layer == 1 and int(_level.call("respawn_count")) == before_respawn + 1
	_player.set_physics_process(true)
	var ok: bool = dropped and drop_frames >= 34 and drop_frames <= 40 and layer_off and hidden and restored and reset_frames >= 116 and reset_frames <= 124 and layer_on and shown and respawn_reset
	_check("L2_collapse", ok, "drop_frames=%d layer_off=%s hidden=%s reset_frames=%d layer_on=%s shown=%s respawn_reset=%s" % [drop_frames, str(layer_off), str(hidden), reset_frames, str(layer_on), str(shown), str(respawn_reset)])


func _c_cp1() -> void:
	_player.global_position = Vector2(1300.0, 148.0)
	await _step(2)
	var start: int = _seen
	var waited: int = 0
	while int(_level.get("_checkpoint_count")) < 1 and waited < 60:
		await _step(1)
		waited += 1
	var count: int = int(_level.get("_checkpoint_count"))
	var pos: Vector2 = _level.get("_checkpoint_position")
	var pillar: Node = _level.get_node_or_null("CheckpointPillar1")
	var anim: String = ""
	if pillar is AnimatedSprite2D:
		anim = (pillar as AnimatedSprite2D).animation
	var ok: bool = count == 1 and pos.distance_to(Vector2(1276.0, 148.0)) <= 0.5 and anim == "light" and waited <= 60
	_check("L2_cp1", ok, "count=%d pos=(%.1f,%.1f) anim=%s waited=%d" % [count, pos.x, pos.y, anim, waited])


func _enemy_ok(target: String, want_x: float, want_y: float) -> bool:
	var enemy: Node2D = _find_enemy(target)
	if enemy == null:
		return false
	return absf(enemy.global_position.x - want_x) <= 0.5 and absf(enemy.global_position.y - want_y) <= 0.5


func _c_s2() -> void:
	var ok: bool = _enemy_ok("MossGuard_1000", 1000.0, 148.0) and _enemy_ok("MossGuard_1200", 1200.0, 148.0) and _enemy_ok("WeepingIdol_1160", 1160.0, 116.0)
	_check("L2_s2", ok, "guards=1000/1200 idol=1160")


func _c_s3() -> void:
	var spring: Node = _find_spring()
	var spring_x: float = -1.0
	if spring is Node2D:
		spring_x = (spring as Node2D).global_position.x
	var used: bool = spring != null and bool(spring.call("is_used"))
	var count: int = int(_level.get("_checkpoint_count"))
	var pillar: Node = _level.get_node_or_null("CheckpointPillar1")
	var ok: bool = spring != null and absf(spring_x - 1408.0) <= 0.5 and not used and count == 1 and pillar != null
	_check("L2_s3", ok, "spring_x=%.1f used=%s cp=%d pillar=%s" % [spring_x, str(used), count, str(pillar != null)])


func _c_s4() -> void:
	var segments: Array = _segments()
	var ceilings: Array[Rect2] = []
	for seg in segments:
		if String(seg.get("kind")) == "ceiling":
			ceilings.append(seg.get("rect"))
	var ceil_ok: bool = ceilings.size() == 2
	if ceilings.size() == 2:
		ceil_ok = ceil_ok and absf(ceilings[0].position.x - 1648.0) <= 0.01 and absf(ceilings[1].position.x - 1808.0) <= 0.01
		ceil_ok = ceil_ok and absf(ceilings[0].position.y - 84.0) <= 0.01 and absf(ceilings[1].position.y - 84.0) <= 0.01
		ceil_ok = ceil_ok and absf(ceilings[0].size.x - 64.0) <= 0.01 and absf(ceilings[1].size.x - 64.0) <= 0.01
	var ok: bool = ceil_ok and _enemy_ok("MossCrow_1680", 1680.0, 116.0) and _enemy_ok("MossCrow_1840", 1840.0, 116.0) and _enemy_ok("MossGuard_1880", 1880.0, 148.0) and _enemy_ok("MossGuard_2040", 2040.0, 148.0)
	_check("L2_s4", ok, "ceilings=%d crows=1680/1840 guards=1880/2040" % ceilings.size())


func _c_enemy_count() -> void:
	var spawned: Array = _spawned()
	var names: Array = []
	for enemy in spawned:
		names.append(String(enemy.name))
	var expected: Array = [
		"MossGuard_1000", "MossGuard_1200", "WeepingIdol_1160",
		"MossCrow_1680", "MossCrow_1840", "MossGuard_1880", "MossGuard_2040",
		"WeepingIdol_2250", "WeepingIdol_2450",
		"MossGuard_2700", "MossGuard_2820", "MossGuard_2940",
		"MossGuard_3060", "WeepingIdol_3180", "WeepingIdol_3320", "MossCrow_3240", "MossCrow_3420"]
	names.sort()
	expected.sort()
	var group_count: int = get_tree().get_nodes_in_group("enemy").size()
	var ok: bool = spawned.size() == 17 and group_count == 17 and names == expected
	_check("L2_enemy_count", ok, "spawned=%d group=%d names_match=%s" % [spawned.size(), group_count, str(names == expected)])


func _c_enemy_zones() -> void:
	var spawned: Array = _spawned()
	var s2: Array = []
	var s4: Array = []
	for enemy in spawned:
		var n: String = String(enemy.name)
		var x: float = (enemy as Node2D).global_position.x
		if x >= 900.0 and x < 1300.0:
			s2.append(n)
		elif x >= 1600.0 and x < 2200.0:
			s4.append(n)
	var s2_ok: bool = s2.size() == 3 and s2.has("MossGuard_1000") and s2.has("MossGuard_1200") and s2.has("WeepingIdol_1160")
	var s4_ok: bool = s4.size() == 4 and s4.has("MossCrow_1680") and s4.has("MossCrow_1840") and s4.has("MossGuard_1880") and s4.has("MossGuard_2040")
	var ok: bool = spawned.size() == 17 and s2_ok and s4_ok
	_check("L2_enemy_zones", ok, "s2=%d s4=%d" % [s2.size(), s4.size()])
