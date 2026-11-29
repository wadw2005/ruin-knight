extends Node
## CAND-2-03 / CAND-3-01 常驻探针：检查点重生点落在实体段里时必须回退到可站立点。
## 判定分两层——静态几何层（LevelGeometry）与运行时层（graybox_level 的坠落重生），
## 两层都要过：只测静态会漏掉运行时接线，只测运行时会掩盖判据本身写错。
## 门禁入口：tools/run_checks.py 的 runtime_probes（要求本场景输出 "[probe] summary fails=0"）。

const LEVEL_SCENE: String = "res://scenes/levels/l1_graybox.tscn"
const LevelGeometry := preload("res://scripts/shared/level_geometry.gd")

var _fails: int = 0
var _level: Node = null
var _player: Node2D = null
var _layout: Resource = null


func _ready() -> void:
	_level = load(LEVEL_SCENE).instantiate()
	add_child(_level)
	await _step(3)
	_player = _level.get_node("Player") as Node2D
	_layout = _level.get("layout") as Resource
	if _layout == null:
		_check("layout_loaded", false, "layout=null")
		_report()
		return
	_p_player_sync()
	_p_static_cp2()
	_p_static_spawn()
	await _p_respawn_cp2()
	await _p_respawn_cp1()
	_report()


func _step(frames: int) -> void:
	for index: int in range(frames):
		await get_tree().physics_frame


func _check(check_name: String, ok: bool, detail: String) -> void:
	if not ok:
		_fails += 1
	print("[probe] check name=%s ok=%s %s" % [check_name, str(ok), detail])


## 从摆放数据推导检查点的「名义重生点」：x - trigger_offset.x、y = 摆放点地面线。
## 与 graybox_level.gd 的 _on_checkpoint_body_entered 保持同一公式（本探针不改公式）。
func _checkpoint_nominal(id: int) -> Vector2:
	for placement: Resource in _layout.get("props"):
		var prop: Resource = placement.get("prop")
		if prop == null or String(prop.get("behavior")) != "checkpoint":
			continue
		if int(placement.get("id")) != id:
			continue
		var offset: Vector2 = prop.get("trigger_offset")
		return Vector2(float(placement.get("x")) - offset.x, float(placement.get("y")))
	return Vector2.ZERO


## 同步层：LevelGeometry 的玩家包围盒常量必须与真实玩家场景一致。
## level_geometry.gd 声称「改 player.tscn 尺寸时这里必须同步，探针会判」——这四条就是那份判据，
## 否则注释只是承诺（2026-11-29 复查 R5-02）。
func _p_player_sync() -> void:
	var body: CharacterBody2D = _player as CharacterBody2D
	var collision: CollisionShape2D = _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	_check("player_body", body != null, "node=Player")
	_check("player_collision", collision != null, "node=CollisionShape2D")
	if body == null or collision == null or not collision.shape is RectangleShape2D:
		return
	var size: Vector2 = (collision.shape as RectangleShape2D).size
	_check("player_half_width_sync",
			is_equal_approx(size.x * 0.5, LevelGeometry.PLAYER_HALF_WIDTH),
			"shape_w=%.1f expect_w=%.1f" % [size.x, LevelGeometry.PLAYER_HALF_WIDTH * 2.0])
	_check("player_height_sync", is_equal_approx(size.y, LevelGeometry.PLAYER_HEIGHT),
			"shape_h=%.1f expect_h=%.1f" % [size.y, LevelGeometry.PLAYER_HEIGHT])
	_check("player_shape_offset_sync",
			is_equal_approx(collision.position.y, -size.y * 0.5) \
					and is_equal_approx(collision.position.x, 0.0),
			"offset=%s expect_y=%.1f" % [str(collision.position), -size.y * 0.5])
	_check("player_floor_snap_sync",
			is_equal_approx(body.floor_snap_length, LevelGeometry.FLOOR_SNAP),
			"floor_snap=%.1f expect=%.1f" % [body.floor_snap_length, LevelGeometry.FLOOR_SNAP])


## 静态层：cp2 的名义重生点落在台阶内部，必须判不可站立，且回退点可站立、同高度。
func _p_static_cp2() -> void:
	var nominal: Vector2 = _checkpoint_nominal(2)
	var resolved: Vector2 = LevelGeometry.resolve_respawn(_layout, nominal)
	_check("cp2_nominal_data", nominal != Vector2.ZERO, "nominal=%s" % str(nominal))
	_check("cp2_nominal_unstandable", not LevelGeometry.can_stand(_layout, nominal),
			"nominal=%s can_stand=false" % str(nominal))
	_check("cp2_resolved_changed", not resolved.is_equal_approx(nominal),
			"nominal=%s resolved=%s" % [str(nominal), str(resolved)])
	_check("cp2_resolved_standable", LevelGeometry.can_stand(_layout, resolved),
			"resolved=%s" % str(resolved))
	_check("cp2_resolved_same_floor", is_equal_approx(resolved.y, nominal.y),
			"y=%.2f expect=%.2f" % [resolved.y, nominal.y])


## 静态层：关卡出生点与 cp1 名义点必须本来就站得住（回退不改变正常路径）。
func _p_static_spawn() -> void:
	var spawn: Vector2 = _layout.get("player_spawn")
	var cp1: Vector2 = _checkpoint_nominal(1)
	_check("spawn_standable", LevelGeometry.can_stand(_layout, spawn), "spawn=%s" % str(spawn))
	_check("spawn_identity", LevelGeometry.resolve_respawn(_layout, spawn).is_equal_approx(spawn),
			"spawn=%s" % str(spawn))
	_check("cp1_standable", LevelGeometry.can_stand(_layout, cp1), "cp1=%s" % str(cp1))
	_check("cp1_identity", LevelGeometry.resolve_respawn(_layout, cp1).is_equal_approx(cp1),
			"cp1=%s" % str(cp1))


## 运行时层：真实触发 cp2 → 掉出 fall_limit → 必须落在回退点且只计一次重生。
func _p_respawn_cp2() -> void:
	var nominal: Vector2 = _checkpoint_nominal(2)
	var expect: Vector2 = LevelGeometry.resolve_respawn(_layout, nominal)
	_player.set_physics_process(false)
	_player.global_position = Vector2(nominal.x + 24.0, nominal.y)
	await _step(3)
	var count: int = int(_level.get("_checkpoint_count"))
	var kept: Vector2 = _level.get("_checkpoint_position")
	_check("cp2_activated", count == 2 and kept.is_equal_approx(nominal),
			"count=%d checkpoint=%s nominal=%s" % [count, str(kept), str(nominal)])
	_player.set_physics_process(true)
	var before: int = int(_level.get("_respawn_count"))
	_player.global_position = Vector2(600.0, float(_layout.get("fall_limit")) + 40.0)
	_player.velocity = Vector2.ZERO
	await _step(10)
	var pos: Vector2 = _player.global_position
	var after: int = int(_level.get("_respawn_count"))
	_check("cp2_respawn_once", after == before + 1, "respawns=%d expect=%d" % [after - before, 1])
	_check("cp2_respawn_standable", LevelGeometry.can_stand(_layout, pos),
			"pos=%s" % str(pos))
	_check("cp2_respawn_at_fallback", absf(pos.x - expect.x) <= 1.5 and absf(pos.y - expect.y) <= 2.0,
			"pos=%s expect=%s" % [str(pos), str(expect)])
	_check("cp2_respawn_on_floor", bool(_player.call("is_on_floor")), "pos=%s" % str(pos))


## 运行时层反向：cp1 名义点本来就站得住，重生必须原位、不回退。
func _p_respawn_cp1() -> void:
	var cp1: Vector2 = _checkpoint_nominal(1)
	_level.set("_checkpoint_position", cp1)
	_player.set_physics_process(true)
	var before: int = int(_level.get("_respawn_count"))
	_player.global_position = Vector2(600.0, float(_layout.get("fall_limit")) + 40.0)
	_player.velocity = Vector2.ZERO
	await _step(10)
	var pos: Vector2 = _player.global_position
	var after: int = int(_level.get("_respawn_count"))
	_check("cp1_respawn_once", after == before + 1, "respawns=%d expect=%d" % [after - before, 1])
	_check("cp1_respawn_no_fallback", absf(pos.x - cp1.x) <= 1.5 and absf(pos.y - cp1.y) <= 2.0,
			"pos=%s expect=%s" % [str(pos), str(cp1)])


func _report() -> void:
	print("[probe] summary fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
