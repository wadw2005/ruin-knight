extends Node
## RK-023 换皮回归：L1 的表层与填充都从 temple 图集取格（与 L2 的 TileMapLayer 同源像素）。
## 同一份 layout 改成 "warm" 时必须回到暖色图集（Boss 关保留橙色地形的路径）；
## 未知取值必须告警回退 warm；地面段 1 格高时必须有地基填充。

const LEVEL_SCENE := preload("res://scenes/levels/l1_graybox.tscn")
const LAYOUT := preload("res://data/levels/l1_layout.tres")

const ATLAS_GROUND_WARM := "res://assets/tiles/temple/temple_ground_atlas_4x4_64x64.png"
const ATLAS_GROUND_COLD := "res://assets/tiles/temple/temple_ground_atlas_4x4_cold_64x64.png"
const ATLAS_NAMED_WARM := "res://assets/tiles/temple/temple_named_atlas_4x2_64x32.png"
const ATLAS_NAMED_COLD := "res://assets/tiles/temple/temple_named_atlas_4x2_cold_64x32.png"
const SKIN_CEILING := "res://assets/tiles/temple/temple_ceiling_under_16x16.png"
## 天花板来自单张图（图集里没有底面格），不计入冷/暖统计。
const CEILING_TAG := "_ceiling_"

var _fails: int = 0


func _ready() -> void:
	await get_tree().process_frame

	var cold: Node = await _spawn(LAYOUT, "cold", false)
	var cold_stats: Dictionary = _palette_stats(cold)
	_check("palette_cold", cold_stats["cold"] > 0 and cold_stats["warm"] == 0,
		"cold_skin=%d warm_skin=%d" % [cold_stats["cold"], cold_stats["warm"]])
	_check("skin_uses_atlas", cold_stats["single"] == 0,
		"single_image_skin=%d ceiling=%d" % [cold_stats["single"], cold_stats["ceiling"]])
	_check("foundation_present", cold_stats["foundation"] > 0,
		"foundation_nodes=%d" % cold_stats["foundation"])

	var warm_layout: Resource = LAYOUT.duplicate()
	warm_layout.set("tile_palette", "warm")
	var warm: Node = await _spawn(warm_layout, "warm", false)
	var warm_stats: Dictionary = _palette_stats(warm)
	_check("palette_warm", warm_stats["warm"] > 0 and warm_stats["cold"] == 0,
		"cold_skin=%d warm_skin=%d" % [warm_stats["cold"], warm_stats["warm"]])

	var bad_layout: Resource = LAYOUT.duplicate()
	bad_layout.set("tile_palette", "sepia")
	var bad: Node = await _spawn(bad_layout, "unknown", false)
	var bad_stats: Dictionary = _palette_stats(bad)
	_check("palette_unknown_fallback", bad_stats["warm"] > 0 and bad_stats["cold"] == 0,
		"cold_skin=%d warm_skin=%d" % [bad_stats["cold"], bad_stats["warm"]])

	_check("tileset_cold", _l2_uses_cold_tileset(), "l2_temple tile_set")

	## RK-035：L1 主路径改为运行时 Terrain 整块刷；旧 Skin* 节点在 use_terrain=true 时必须一个都不出现。
	var terrain: Node = await _spawn(LAYOUT, "terrain", true)
	var terrain_layer: TileMapLayer = terrain.get_node_or_null("Terrain") as TileMapLayer
	var terrain_cells: int = terrain_layer.get_used_cells().size() if terrain_layer != null else 0
	var skin_nodes: int = _count_skin_nodes(terrain)
	_check("terrain_layer", terrain_layer != null and terrain_layer.tile_set != null
		and terrain_cells > 0 and skin_nodes == 0,
		"layer=%s cells=%d skin=%d" % [str(terrain_layer != null), terrain_cells, skin_nodes])

	print("[verify] tile_palette fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


## 按给定 layout 起一份关卡实例，等一帧让它建完 Skin* 节点。
func _spawn(layout: Resource, tag: String, use_terrain: bool = false) -> Node:
	var inst: Node = LEVEL_SCENE.instantiate()
	inst.set("layout", layout)
	inst.set("use_terrain", use_terrain)
	inst.name = "Probe_" + tag
	add_child(inst)
	await get_tree().process_frame
	return inst


## 统计换皮节点的纹理来源：冷色图集 / 暖色图集 / 天花板单图 / 其它单图（应为 0）。
func _palette_stats(level: Node) -> Dictionary:
	var stats: Dictionary = {"cold": 0, "warm": 0, "single": 0, "ceiling": 0, "foundation": 0}
	for child: Node in level.get_children():
		var node_name: String = String(child.name)
		if not (node_name.begins_with("SkinTop_") or node_name.begins_with("SkinFill_")
				or node_name.begins_with("SkinFoundation_")):
			continue
		if node_name.begins_with("SkinFoundation_"):
			stats["foundation"] += 1
		var tiles: TextureRect = child.get_node_or_null("Tiles") as TextureRect
		if tiles == null or tiles.texture == null:
			stats["single"] += 1
			continue
		var atlas_tex: AtlasTexture = tiles.texture as AtlasTexture
		if atlas_tex != null:
			var atlas_path: String = atlas_tex.atlas.resource_path
			if atlas_path == ATLAS_GROUND_COLD or atlas_path == ATLAS_NAMED_COLD:
				stats["cold"] += 1
			elif atlas_path == ATLAS_GROUND_WARM or atlas_path == ATLAS_NAMED_WARM:
				stats["warm"] += 1
			else:
				stats["single"] += 1
			continue
		if tiles.texture.resource_path == SKIN_CEILING and node_name.find(CEILING_TAG) != -1:
			stats["ceiling"] += 1
			continue
		stats["single"] += 1
	return stats


## Terrain 路径下不应再出现任何旧 Skin* 视觉节点。
func _count_skin_nodes(level: Node) -> int:
	var count: int = 0
	for child: Node in level.get_children():
		var node_name: String = String(child.name)
		if node_name.begins_with("SkinTop_") or node_name.begins_with("SkinFill_") or node_name.begins_with("SkinFoundation_"):
			count += 1
	return count


## L2 是纯 TileMapLayer 场景：断言它挂的是冷色 TileSet（同一套暖色原件仍是 Boss 关的备选）。
func _l2_uses_cold_tileset() -> bool:
	var scene: PackedScene = load("res://scenes/levels/l2_temple.tscn")
	if scene == null:
		return false
	var inst: Node = scene.instantiate()
	var layer: TileMapLayer = inst.get_node_or_null("Ground") as TileMapLayer
	var ok: bool = layer != null and layer.tile_set != null and layer.tile_set.resource_path.ends_with("temple_cold_tileset.tres")
	inst.free()
	return ok


func _check(name_id: String, ok: bool, detail: String) -> void:
	if not ok:
		_fails += 1
	print("[verify] check=%s result=%s detail=(%s)" % [name_id, "ok" if ok else "FAIL", detail])
