extends Node
## RK-036 批 6B：L1 成品 S5–S8 独立验收探针（11 tag）。
## 直接实例化 l1_graybox，在真实关卡上断言地形/检查点/敌人/S5 空域/回血泉/重生/目标；
## 不模拟输入、不截图、不依赖像素；全局 MAXF=5400，fails>0 → exit 1。
const L1 = preload("res://scenes/levels/l1_graybox.tscn")
const MAXF: int = 5400

var dt: float = 0.0
var fails: int = 0
var seen: int = 0
var level: Node = null
var p: CharacterBody2D = null
var spring: Node = null


func _ready() -> void:
	dt = 1.0 / float(Engine.physics_ticks_per_second)
	await _build()
	if level == null:
		print("[probe] summary fails=%d" % fails)
		get_tree().quit(1)
		return
	if p == null:
		_check("LF_build", false, "player_missing")
		print("[probe] summary fails=%d" % fails)
		get_tree().quit(1)
		return
	_c_terrain()
	_c_cells()
	await _c_cp1()
	await _c_cp2()
	_c_enemy_count()
	await _c_enemy_dormant()
	await _c_s5_airspace()
	await _c_heal()
	await _c_respawn()
	await _c_respawn_death()
	await _c_goal()
	print("[probe] summary fails=%d" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func _build() -> void:
	level = L1.instantiate()
	if level == null:
		_check("LF_build", false, "instantiate_failed")
		return
	level.set("combat_enabled", false)
	add_child(level)
	p = level.get_node_or_null("Player") as CharacterBody2D
	await _step(2)
	if p == null:
		return
	spring = _find_spring()


func _find_spring() -> Node:
	for child: Node in level.get_children():
		if child is Area2D and child.has_method("is_used"):
			if absf((child as Area2D).position.x - 1184.0) <= 0.5:
				return child
	return null


func _step(n: int) -> void:
	for i: int in range(n):
		await get_tree().physics_frame
		seen += 1
		if seen > MAXF:
			_check("LF_MAXF", false, "guard seen=%d" % seen)
			get_tree().quit(1)
			return


func _check(tag: String, ok: bool, detail: String = "") -> void:
	if not ok:
		fails += 1
	print("[probe] check tag=%s ok=%s detail=(%s)" % [tag, str(ok), detail])


func _c_terrain() -> void:
	var node: Node = level.get_node_or_null("Terrain")
	var is_layer: bool = node is TileMapLayer
	var ok: bool = is_layer
	var tiles: int = 0
	var path: String = ""
	var pos_text: String = "?"
	var z: int = 0
	var collision_text: String = "?"
	if is_layer:
		var terrain: TileMapLayer = node as TileMapLayer
		tiles = terrain.get_used_cells().size()
		if terrain.tile_set != null:
			path = terrain.tile_set.resource_path
		pos_text = str(terrain.position)
		z = terrain.z_index
		collision_text = str(terrain.collision_enabled)
		ok = ok and path.ends_with("temple_tileset.tres")
		ok = ok and terrain.position.is_equal_approx(Vector2(0, 4))
		ok = ok and terrain.z_index == -2
		ok = ok and not terrain.collision_enabled
		ok = ok and tiles == 754
	for child: Node in level.get_children():
		if String(child.name).begins_with("Skin"):
			ok = false
	_check("LF_terrain", ok, "layer=%s path=%s pos=%s z=%d collision=%s cells=%d" % [str(is_layer), path, pos_text, z, collision_text, tiles])


func _c_cells() -> void:
	var node: Node = level.get_node_or_null("Terrain")
	var ok: bool = node is TileMapLayer
	var cells: int = 0
	var missing: int = 0
	var gap: int = 1
	if ok:
		var terrain: TileMapLayer = node as TileMapLayer
		var used: Array[Vector2i] = terrain.get_used_cells()
		cells = used.size()
		ok = ok and cells == 754
		var ids: Array[String] = []
		for cell: Vector2i in [Vector2i(0, 9), Vector2i(120, 7), Vector2i(120, 3), Vector2i(128, 3), Vector2i(176, 7), Vector2i(10, 10)]:
			var sid: int = terrain.get_cell_source_id(cell)
			ids.append("%s=%d" % [str(cell), sid])
			if sid < 0:
				missing += 1
		gap = terrain.get_cell_source_id(Vector2i(125, 3))
		ok = ok and missing == 0 and gap == -1
		var ids_text: String = " ".join(ids)
		_check("LF_cells", ok, "cells=%d missing=%d gap_source=%d %s" % [cells, missing, gap, ids_text])
		return
	_check("LF_cells", ok, "cells=%d missing=%d gap_source=%d" % [cells, missing, gap])


func _wait_checkpoint(target: int, maxf: int) -> int:
	for i: int in range(maxf):
		if int(level.get("_checkpoint_count")) >= target:
			return i
		await _step(1)
	return -1


func _c_cp1() -> void:
	p.global_position = Vector2(1080, 148)
	p.velocity = Vector2.ZERO
	var waited: int = await _wait_checkpoint(1, 60)
	var count: int = int(level.get("_checkpoint_count"))
	var pos: Vector2 = level.get("_checkpoint_position")
	var pillar: AnimatedSprite2D = level.get_node_or_null("CheckpointPillar1") as AnimatedSprite2D
	var light: bool = pillar != null and pillar.animation == "light"
	var ok: bool = waited >= 0 and count == 1 and pos.distance_to(Vector2(1056, 148)) <= 0.5 and light
	_check("LF_cp1", ok, "waited=%d count=%d pos=(%.1f,%.1f) light=%s" % [waited, count, pos.x, pos.y, str(light)])


func _c_cp2() -> void:
	p.global_position = Vector2(2206, 116)
	p.velocity = Vector2.ZERO
	var waited: int = await _wait_checkpoint(2, 60)
	var count: int = int(level.get("_checkpoint_count"))
	var pos: Vector2 = level.get("_checkpoint_position")
	var pillar: AnimatedSprite2D = level.get_node_or_null("CheckpointPillar2") as AnimatedSprite2D
	var light: bool = pillar != null and pillar.animation == "light"
	var ok: bool = waited >= 0 and count == 2 and pos.distance_to(Vector2(2184, 148)) <= 0.5 and light
	_check("LF_cp2", ok, "waited=%d count=%d pos=(%.1f,%.1f) light=%s" % [waited, count, pos.x, pos.y, str(light)])


func _c_enemy_count() -> void:
	var spawned: Array = level.get("_spawned_enemies")
	var names: Array[String] = []
	for e: Node in spawned:
		names.append(String(e.name))
	names.sort()
	var expected: Array[String] = ["MossCrow_2000", "MossCrow_2560", "MossGuard_1000", "MossGuard_2320", "MossGuard_2480", "MossGuard_2720", "MossGuard_800", "WeepingIdol_1584", "WeepingIdol_2832"]
	expected.sort()
	var group: int = get_tree().get_nodes_in_group("enemy").size()
	var ok: bool = spawned.size() == 9 and names == expected and group == 9
	_check("LF_enemy_count", ok, "spawned=%d group=%d names=%s" % [spawned.size(), group, str(names)])


func _c_enemy_dormant() -> void:
	var spawned: Array = level.get("_spawned_enemies")
	var ok: bool = spawned.size() == 9 and not bool(level.get("combat_enabled"))
	for e: Node in spawned:
		ok = ok and not bool(e.get("ai_enabled"))
		ok = ok and (e as CharacterBody2D).velocity == Vector2.ZERO
	p.global_position = Vector2(1000, 148)
	p.velocity = Vector2.ZERO
	await _step(12)
	var woke: int = 0
	for e: Node in spawned:
		if bool(e.get("ai_enabled")):
			woke += 1
		ok = ok and not bool(e.get("ai_enabled"))
		ok = ok and (e as CharacterBody2D).velocity == Vector2.ZERO
	_check("LF_enemy_dormant", ok, "combat=%s woke=%d" % [str(level.get("combat_enabled")), woke])


func _c_s5_airspace() -> void:
	var layout: Resource = level.get("layout")
	var segments: Array = layout.get("segments")
	var ceilings: Array[Rect2] = []
	for s: Resource in segments:
		var r: Rect2 = s.get("rect")
		if String(s.get("kind")) == "ceiling" and absf(r.position.y - 52.0) <= 0.01:
			ceilings.append(r)
	var ok: bool = ceilings.size() == 2
	var gap: float = -1.0
	var mid: float = -1.0
	if ceilings.size() == 2:
		gap = ceilings[1].position.x - (ceilings[0].position.x + ceilings[0].size.x)
		mid = (ceilings[0].position.x + ceilings[0].size.x + ceilings[1].position.x) * 0.5
		ok = ok and absf(gap - 64.0) <= 0.01 and absf(mid - 2000.0) <= 0.01
	var air: Rect2 = Rect2(1968, 52, 64, 64)
	for s: Resource in segments:
		if bool(s.get("hole")):
			continue
		var rect: Rect2 = s.get("rect")
		if rect.intersects(air, false):
			ok = false
	var crow: Node2D = level.get_node_or_null("MossCrow_2000") as Node2D
	var gy: float = -999.0
	var cy: float = -999.0
	if crow == null:
		ok = false
	else:
		ok = ok and crow.global_position.distance_to(Vector2(2000, 116)) <= 0.5
		crow.global_position = Vector2(2000, 115)
		crow.call("activate_ai")
		await _step(1)
		gy = float(crow.get("_ground_y"))
		cy = crow.global_position.y
		## 派生子句验悬停公式真读 hover_height；cy<=60 验数值已降到新悬停（60=(旧 68+新 52)/2）。
		## 两者互补；阈值 60 仅判别用，不参与玩法。
		ok = ok and absf(gy - 116.0) <= 0.5 and absf(cy - (116.0 - float(load("res://data/enemies/moss_crow_stats.tres").get("hover_height")))) <= 1.0 and cy <= 60.0
	_check("LF_s5_airspace", ok, "ceilings=%d gap=%.1f mid=%.1f ground=%.1f y=%.1f" % [ceilings.size(), gap, mid, gy, cy])


func _wait_spring(maxf: int) -> int:
	for i: int in range(maxf):
		if spring != null and bool(spring.call("is_used")):
			return i
		await _step(1)
	return -1


func _c_heal() -> void:
	var health: Node = p.get("_health")
	var hit: bool = bool(p.call("take_hit", 50, "horizontal", null))
	var hp_after_hit: int = int(health.call("current_hp"))
	p.global_position = Vector2(1184, 148)
	p.velocity = Vector2.ZERO
	var waited: int = await _wait_spring(30)
	var hp: int = int(health.call("current_hp"))
	var used: bool = spring != null and bool(spring.call("is_used"))
	var ok: bool = hit and hp_after_hit == 50 and waited >= 0 and used and hp == 100
	_check("LF_heal", ok, "hit=%s hp_hit=%d waited=%d used=%s hp=%d" % [str(hit), hp_after_hit, waited, str(used), hp])


func _wait_respawn(before: int, maxf: int) -> int:
	for i: int in range(maxf):
		if int(level.call("respawn_count")) > before:
			return i
		await _step(1)
	return -1


func _c_respawn() -> void:
	var before: int = int(level.call("respawn_count"))
	p.global_position = Vector2(p.global_position.x, 300.0)
	var waited: int = await _wait_respawn(before, 30)
	var after: int = int(level.call("respawn_count"))
	var pos: Vector2 = p.global_position
	var ok: bool = waited >= 0 and after == before + 1 and pos.distance_to(Vector2(2216, 148)) <= 1.0 and p.velocity == Vector2.ZERO and int(level.get("_checkpoint_count")) == 2
	_check("LF_respawn", ok, "waited=%d count=%d pos=(%.1f,%.1f) vel=%s cp=%d" % [waited, after, pos.x, pos.y, str(p.velocity), int(level.get("_checkpoint_count"))])


func _c_respawn_death() -> void:
	## RK-034 L1 集成：死亡→重生全链路。先打开战斗，确保 _reset_enemies 不被 combat_enabled=false 跳过。
	level.set("combat_enabled", true)
	var health: Node = p.get("_health")
	var body_sprite: AnimatedSprite2D = p.get("_body_sprite") as AnimatedSprite2D
	var inv_waited: int = -1
	for i: int in range(90):
		if not bool(health.call("is_invulnerable")):
			inv_waited = i
			break
		await _step(1)
	var inv_ok: bool = inv_waited >= 0
	var enemy: Node2D = level.get_node_or_null("MossGuard_2320") as Node2D
	var enemy_health: Node = enemy.get("_health") if enemy != null else null
	var enemy_spawn: Vector2 = enemy.call("spawn_position") if enemy != null else Vector2.ZERO
	var enemy_hit: bool = false
	var ehp_mid: int = -1
	if enemy_health != null:
		enemy_hit = bool(enemy.call("take_hit", 10, "horizontal", null))
		ehp_mid = int(enemy_health.call("current_hp"))
	var dead_ok: bool = bool(p.call("take_hit", 999, "horizontal", null))
	var before: int = int(level.call("respawn_count"))
	var min_alpha: float = 2.0
	var waited: int = -1
	for i: int in range(150):
		if body_sprite != null:
			min_alpha = minf(min_alpha, body_sprite.modulate.a)
		if int(level.call("respawn_count")) > before:
			waited = i
			break
		await _step(1)
	var pos: Vector2 = p.global_position
	var hp: int = int(health.call("current_hp")) if health != null else -1
	var max_hp: int = int(health.call("max_hp")) if health != null else -1
	var alpha: float = body_sprite.modulate.a if body_sprite != null else -1.0
	var vel_len: float = p.velocity.length()
	var combo: int = int(p.get("_attack_index"))
	var spring_used: bool = spring != null and bool(spring.call("is_used"))
	var cp: int = int(level.get("_checkpoint_count"))
	var ehp: int = int(enemy_health.call("current_hp")) if enemy_health != null else -1
	var epos: Vector2 = enemy.global_position if enemy != null else Vector2.ZERO
	var edist: float = epos.distance_to(enemy_spawn) if enemy != null else -1.0
	level.set("combat_enabled", false)
	var epos_ok: bool = edist >= 0.0 and edist <= 0.5
	var ok: bool = inv_ok and enemy != null and enemy_hit and ehp_mid == 30 and dead_ok and min_alpha < 0.9 and waited >= 0 and pos.distance_to(Vector2(2216, 148)) <= 1.0 and cp == 2 and hp == max_hp and absf(alpha - 1.0) <= 0.001 and vel_len <= 0.01 and combo == -1 and spring_used and ehp == 40 and epos_ok
	_check("LF_respawn_death", ok, "inv=%d ehp_mid=%d dead_ok=%s min_alpha=%.3f waited=%d pos=(%.1f,%.1f) hp=%d alpha=%.3f ehp=%d epos=(%.1f,%.1f) edist=%.2f spring=%s combo=%d" % [inv_waited, ehp_mid, str(dead_ok), min_alpha, waited, pos.x, pos.y, hp, alpha, ehp, epos.x, epos.y, edist, str(spring_used), combo])


func _wait_goal(maxf: int) -> int:
	for i: int in range(maxf):
		if bool(level.call("is_goal_reached")):
			return i
		await _step(1)
	return -1


func _c_goal() -> void:
	p.global_position = Vector2(3152, 148)
	p.velocity = Vector2.ZERO
	var waited: int = await _wait_goal(30)
	var goal: bool = bool(level.call("is_goal_reached"))
	var center: Vector2 = level.get("_goal_center")
	var door: Sprite2D = level.get_node_or_null("GoalDoor") as Sprite2D
	var path: String = door.texture.resource_path if door != null and door.texture != null else ""
	var locked: bool = bool(p.get("_control_locked"))
	var ok: bool = waited >= 0 and goal and center.distance_to(Vector2(3152, 148)) <= 0.5 and path.ends_with("props_gate_open_32x64.png") and locked
	_check("LF_goal", ok, "waited=%d goal=%s center=(%.1f,%.1f) door=%s locked=%s" % [waited, str(goal), center.x, center.y, path, str(locked)])