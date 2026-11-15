extends Node2D
## L1 苔痕前庭灰盒：3200px，S0-S8，运行时用 16x16 静态块搭建。

const LEVEL_WIDTH: float = 3200.0
const ROOM_HEIGHT: float = 180.0
const PLAYER_SPAWN: Vector2 = Vector2(24.0, 148.0)
const FALL_LIMIT: float = 260.0

## 终点门（32x64）锚点：左缘 3134 = 3150-16，顶 84 = 148-64（帧底贴地）
const GOAL_DOOR_X: float = 3134.0
const GOAL_DOOR_Y: float = 84.0

const COLOR_GROUND: Color = Color("4e5b6e")
const COLOR_STEP: Color = Color("6b7a8f")
const COLOR_PLATFORM: Color = Color("8b9bb4")
const COLOR_CEILING: Color = Color("2f3542")
const COLOR_CHECKPOINT: Color = Color("566c86")
const COLOR_CHECKPOINT_ON: Color = Color("ffcd75")
const COLOR_GOAL: Color = Color("38b764")
const COLOR_STELE: Color = Color("94b0c2")
const COLOR_SAVE: Color = Color("73eff7")

## 灰盒换皮（RK-023）：true 时用正式瓦片铺地形视觉，碰撞仍由灰盒 StaticBody2D 提供。
@export var art_skin: bool = false

## 换皮用瓦片（16x16，均取自 assets/tiles/temple/，导入为 Nearest + 无 mipmap）
const SKIN_TOP: Dictionary = {
	"ground": preload("res://assets/tiles/temple/temple_floor_top_a_16x16.png"),
	"step": preload("res://assets/tiles/temple/temple_floor_top_b_16x16.png"),
	"platform": preload("res://assets/tiles/temple/temple_platform_thin_16x16.png"),
	"ceiling": preload("res://assets/tiles/temple/temple_ceiling_under_16x16.png")
}
const SKIN_FILL: Texture2D = preload("res://assets/tiles/temple/temple_fill_stone_16x16.png")

## 场景道具（RK-059，assets/sprites/props/）：props 不走 offset.y，centered = false、position 即左上角。
const PROPS_CHECKPOINT: Texture2D = preload("res://assets/sprites/props/props_checkpoint_pillar_light_sheet_3f_16x40.png")
const PROPS_SAVE_MARKER: Texture2D = preload("res://assets/sprites/props/props_save_marker_8x16.png")
const PROPS_STELE: Texture2D = preload("res://assets/sprites/props/props_stele_12x28.png")
const PROPS_GATE_CLOSED: Texture2D = preload("res://assets/sprites/props/props_gate_closed_32x64.png")
const PROPS_GATE_OPEN: Texture2D = preload("res://assets/sprites/props/props_gate_open_32x64.png")

## 检查点柱：单帧 16x40，亮起 0.30s = 3f@10fps（style-bible §1.3）
const CHECKPOINT_W: int = 16
const CHECKPOINT_H: int = 40
const CHECKPOINT_FPS: float = 10.0
const CHECKPOINT_FRAMES: int = 3

## 灰盒换皮：方块 → 角色。帧数与帧率来自 data/anim_table.tres（经 build_sprite_frames 生成）。
const IdolFrames: SpriteFrames = preload("res://data/sprite_frames/weeping_idol_body_frames.tres")
const CrowFrames: SpriteFrames = preload("res://data/sprite_frames/moss_crow_body_frames.tres")

const SEGMENTS: Array[Dictionary] = [
	{"x": 0.0, "y": 148.0, "w": 336.0, "h": 16.0, "kind": "ground"},
	{"x": 336.0, "y": 132.0, "w": 64.0, "h": 16.0, "kind": "step"},
	{"x": 400.0, "y": 116.0, "w": 64.0, "h": 32.0, "kind": "step"},
	{"x": 512.0, "y": 116.0, "w": 88.0, "h": 32.0, "kind": "step"},
	{"x": 600.0, "y": 148.0, "w": 480.0, "h": 16.0, "kind": "ground"},
	{"x": 1080.0, "y": 148.0, "w": 720.0, "h": 16.0, "kind": "ground"},
	{"x": 1400.0, "y": 116.0, "w": 120.0, "h": 16.0, "kind": "platform"},
	{"x": 1520.0, "y": 84.0, "w": 120.0, "h": 16.0, "kind": "platform"},
	{"x": 1800.0, "y": 148.0, "w": 40.0, "h": 16.0, "kind": "ground"},
	{"x": 1840.0, "y": 116.0, "w": 360.0, "h": 32.0, "kind": "step"},
	{"x": 1840.0, "y": 52.0, "w": 360.0, "h": 16.0, "kind": "ceiling"},
	{"x": 2200.0, "y": 148.0, "w": 1000.0, "h": 16.0, "kind": "ground"},
	{"x": 2740.0, "y": 116.0, "w": 160.0, "h": 16.0, "kind": "platform"}
]

const ZONES: Array[Dictionary] = [
	{"name": "S0_start", "x": 0.0, "w": 320.0},
	{"name": "S1_traverse", "x": 320.0, "w": 440.0},
	{"name": "S2_combat_a", "x": 760.0, "w": 320.0},
	{"name": "S3_checkpoint_a", "x": 1080.0, "w": 320.0},
	{"name": "S4_high_platform", "x": 1400.0, "w": 400.0},
	{"name": "S5_low_ceiling", "x": 1800.0, "w": 400.0},
	{"name": "S6_combat_b", "x": 2200.0, "w": 400.0},
	{"name": "S7_combat_c", "x": 2600.0, "w": 400.0},
	{"name": "S8_goal", "x": 3000.0, "w": 200.0}
]

@onready var _player: CharacterBody2D = $Player
@onready var _camera: Camera2D = $Camera2D

var _checkpoint_position: Vector2 = PLAYER_SPAWN
var _checkpoint_count: int = 0
var _goal_reached: bool = false
var _active_zone: String = ""
var _respawn_count: int = 0


func _ready() -> void:
	_build_segments()
	_build_markers()
	_build_zones()
	_build_checkpoints()
	_build_goal()
	_player.global_position = PLAYER_SPAWN
	_camera.set("target", _player)
	_camera.set("room_width", LEVEL_WIDTH)
	_camera.set("room_height", ROOM_HEIGHT)
	_camera.global_position = Vector2(160.0, ROOM_HEIGHT * 0.5)
	print("[level] ready name=l1_graybox width=3200 segments=%d checkpoints=2 art_skin=%s"
		% [SEGMENTS.size(), "on" if art_skin else "off"])


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	if _player.global_position.y > FALL_LIMIT and not _goal_reached:
		_respawn_count += 1
		print("[player] fell respawn x=%.1f" % _checkpoint_position.x)
		_player.global_position = _checkpoint_position
		_player.velocity = Vector2.ZERO
		_camera.call("reset_look_ahead")


func is_goal_reached() -> bool:
	return _goal_reached


func respawn_count() -> int:
	return _respawn_count


func _build_segments() -> void:
	for segment: Dictionary in SEGMENTS:
		var x: float = segment["x"]
		var y: float = segment["y"]
		var w: float = segment["w"]
		var h: float = segment["h"]
		var kind: String = segment["kind"]
		var body: StaticBody2D = StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector2(x + w * 0.5, y + h * 0.5)
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(w, h)
		shape_node.shape = rect
		body.add_child(shape_node)
		body.add_child(_segment_visual(w, h, kind))
		add_child(body)
		if art_skin:
			_add_skin(x, y, w, h, kind)


## 段视觉：灰盒为纯色 Polygon2D，换皮时改为瓦片拼贴（由 _add_skin 负责，这里返回空节点占位）。
func _segment_visual(w: float, h: float, kind: String) -> Node2D:
	if art_skin:
		return Node2D.new()
	var visual: Polygon2D = Polygon2D.new()
	visual.color = _segment_color(kind)
	visual.polygon = PackedVector2Array([
		Vector2(-w * 0.5, -h * 0.5),
		Vector2(w * 0.5, -h * 0.5),
		Vector2(w * 0.5, h * 0.5),
		Vector2(-w * 0.5, h * 0.5)
	])
	return visual


## 换皮：按 16x16 瓦片平铺一个像素矩形（首行用表面瓦片，其余用填充瓦片）。
## 用 TextureRect 的 tile 拉伸模式精确裁切到段落尺寸，支持非 16 整数倍宽度而不溢出。
func _add_skin(x: float, y: float, w: float, h: float, kind: String) -> void:
	var top: Texture2D = SKIN_TOP.get(kind, SKIN_TOP["ground"])
	var cap: float = minf(16.0, h)
	_add_skin_rect("SkinTop_%s_%.0f_%.0f" % [kind, x, y], x, y, w, cap, top)
	if h > cap:
		_add_skin_rect("SkinFill_%s_%.0f_%.0f" % [kind, x, y], x, y + cap, w, h - cap, SKIN_FILL)


## 铺一块瓦片矩形：外层 Control 用 clip_contents 精确裁切到段落像素边界，
## 内层 TextureRect 按全局 16 网格相位平铺（相邻段落砖缝对齐，不会各自错半块）。
func _add_skin_rect(node_name: String, x: float, y: float, w: float, h: float,
		texture: Texture2D) -> void:
	var clip: Control = Control.new()
	clip.name = node_name
	clip.clip_contents = true
	clip.position = Vector2(x, y)
	clip.size = Vector2(w, h)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rect: TextureRect = TextureRect.new()
	rect.name = "Tiles"
	rect.texture = texture
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rect.stretch_mode = TextureRect.STRETCH_TILE
	rect.position = Vector2(-fmod(x, 16.0), -fmod(y, 16.0))
	rect.size = Vector2(w + 16.0, h + 16.0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(rect)
	add_child(clip)


func _segment_color(kind: String) -> Color:
	match kind:
		"step":
			return COLOR_STEP
		"platform":
			return COLOR_PLATFORM
		"ceiling":
			return COLOR_CEILING
		_:
			return COLOR_GROUND


func _build_markers() -> void:
	# 石碑是场景里的实体障碍：接触时玩家被挡住、水平速度归零（其余标记为装饰/占位，不参与碰撞）。
	_add_marker(900.0, 148.0, 12.0, 28.0, COLOR_STELE, true, PROPS_STELE)
	## 泣石像（S4 高台，脚底锚定 offset -16）与苔鸦（S5 低穹顶，帧中心锚定 offset 0）
	## 苔鸦是飞行单位：悬在离地 24 px（GDD §4.3 贴地 24–40 px），不是踩在地面上
	_add_character_marker("WeepingIdol", 1580.0, 84.0, IdolFrames, "idle", Vector2(0.0, -16.0))
	_add_character_marker("MossCrow", 2000.0, 92.0, CrowFrames, "hover", Vector2.ZERO)
	_add_marker(60.0, 148.0, 8.0, 16.0, COLOR_SAVE, false, PROPS_SAVE_MARKER)
	_add_marker(3060.0, 148.0, 8.0, 16.0, COLOR_SAVE, false, PROPS_SAVE_MARKER)


## 场景标记：换皮且给了贴图时画道具精灵（左缘对齐 x - w/2、帧底贴地），否则画灰盒色块。
func _add_marker(x: float, base_y: float, w: float, h: float, color: Color,
		solid: bool = false, texture: Texture2D = null) -> void:
	if art_skin and texture != null:
		var prop: Sprite2D = _add_prop_sprite(_prop_node_name(texture, x), texture,
			Vector2(x - w * 0.5, base_y - h))
		print("[level] prop name=%s x=%.0f w=%.0f h=%.0f" % [prop.name, x, w, h])
	else:
		var marker: Polygon2D = Polygon2D.new()
		marker.color = color
		marker.polygon = PackedVector2Array([
			Vector2(x - w * 0.5, base_y - h),
			Vector2(x + w * 0.5, base_y - h),
			Vector2(x + w * 0.5, base_y),
			Vector2(x - w * 0.5, base_y)
		])
		add_child(marker)
	if not solid:
		return
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(x, base_y - h * 0.5)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(w, h)
	shape_node.shape = rect
	body.add_child(shape_node)
	add_child(body)


## 道具精灵：centered = false，position 就是物件左上角、帧底行贴地（style-bible §1.3 props 锚点通则）。
func _add_prop_sprite(node_name: String, texture: Texture2D, top_left: Vector2) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.centered = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = top_left
	add_child(sprite)
	return sprite


## 节点名：贴图文件名（去 .png）+ 横坐标，保证同种道具摆多个时不撞名。
func _prop_node_name(texture: Texture2D, x: float) -> String:
	return "Prop_%s_%.0f" % [texture.resource_path.get_file().get_basename(), x]


## 从条带切第 index 帧：AtlasTexture 只改采样区域，不复制像素。
func _strip_frame(texture: Texture2D, index: int, frame_w: int, frame_h: int) -> AtlasTexture:
	var frame: AtlasTexture = AtlasTexture.new()
	frame.atlas = texture
	frame.region = Rect2(float(index * frame_w), 0.0, float(frame_w), float(frame_h))
	return frame


## 检查点柱 3 帧：off（灭）与 light（亮起 0.30s，3f@10fps，不循环、停在末帧）。
func _build_checkpoint_frames() -> SpriteFrames:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("off")
	frames.set_animation_loop("off", false)
	frames.set_animation_speed("off", 1.0)
	frames.add_frame("off", _strip_frame(PROPS_CHECKPOINT, 0, CHECKPOINT_W, CHECKPOINT_H))
	frames.add_animation("light")
	frames.set_animation_loop("light", false)
	frames.set_animation_speed("light", CHECKPOINT_FPS)
	for i: int in CHECKPOINT_FRAMES:
		frames.add_frame("light", _strip_frame(PROPS_CHECKPOINT, i, CHECKPOINT_W, CHECKPOINT_H))
	return frames


## 灰盒换皮：把原来的纯色方块换成一个播放指定动画的角色（不参与碰撞、不参与 AI）。
func _add_character_marker(node_name: String, x: float, base_y: float,
		frames: SpriteFrames, state: String, offset: Vector2) -> void:
	var sprite: AnimatedSprite2D = AnimatedSprite2D.new()
	sprite.name = node_name
	sprite.sprite_frames = frames
	sprite.offset = offset
	sprite.global_position = Vector2(x, base_y)
	add_child(sprite)
	if frames != null and frames.has_animation(state):
		sprite.play(state)
	else:
		push_error("[level] character_anim_missing name=%s state=%s" % [node_name, state])
	print("[level] character name=%s state=%s x=%.0f y=%.0f" % [node_name, state, x, base_y])


func _build_zones() -> void:
	for zone: Dictionary in ZONES:
		var zone_name: String = zone["name"]
		var x: float = zone["x"]
		var w: float = zone["w"]
		var area: Area2D = Area2D.new()
		area.collision_layer = 64
		area.collision_mask = 2
		area.position = Vector2(x + w * 0.5, ROOM_HEIGHT * 0.5)
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(w, ROOM_HEIGHT)
		shape_node.shape = rect
		area.add_child(shape_node)
		area.body_entered.connect(_on_zone_body_entered.bind(zone_name))
		add_child(area)


func _on_zone_body_entered(body: Node2D, zone_name: String) -> void:
	if body != _player:
		return
	if _active_zone == zone_name:
		return
	_active_zone = zone_name
	print("[level] zone_enter name=%s" % zone_name)


func _build_checkpoints() -> void:
	_add_checkpoint(1, 1080.0, 148.0)
	_add_checkpoint(2, 2200.0, 148.0)


func _add_checkpoint(id: int, x: float, floor_y: float) -> void:
	var area: Area2D = Area2D.new()
	area.collision_layer = 64
	area.collision_mask = 2
	area.position = Vector2(x + 24.0, floor_y - 32.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(48.0, 64.0)
	shape_node.shape = rect
	area.add_child(shape_node)
	area.body_entered.connect(_on_checkpoint_body_entered.bind(id, x, floor_y))
	add_child(area)

	if art_skin:
		var pillar_sprite: AnimatedSprite2D = AnimatedSprite2D.new()
		pillar_sprite.name = "CheckpointPillar%d" % id
		pillar_sprite.sprite_frames = _build_checkpoint_frames()
		pillar_sprite.centered = false
		pillar_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pillar_sprite.position = Vector2(x - CHECKPOINT_W * 0.5, floor_y - CHECKPOINT_H)
		add_child(pillar_sprite)
		pillar_sprite.play("off")
		print("[level] prop name=checkpoint_pillar id=%d frames=%d fps=%.0f x=%.0f"
			% [id, CHECKPOINT_FRAMES, CHECKPOINT_FPS, x])
		return
	var pillar: Polygon2D = Polygon2D.new()
	pillar.name = "CheckpointPillar%d" % id
	pillar.color = COLOR_CHECKPOINT
	pillar.polygon = PackedVector2Array([
		Vector2(x - 8.0, floor_y - 40.0),
		Vector2(x + 8.0, floor_y - 40.0),
		Vector2(x + 8.0, floor_y),
		Vector2(x - 8.0, floor_y)
	])
	add_child(pillar)


func _on_checkpoint_body_entered(body: Node2D, id: int, x: float, floor_y: float) -> void:
	if body != _player:
		return
	if _checkpoint_count >= id:
		return
	_checkpoint_count = id
	_checkpoint_position = Vector2(x - 24.0, floor_y)
	var pillar: Node = get_node_or_null("CheckpointPillar%d" % id)
	if pillar is AnimatedSprite2D:
		var pillar_sprite: AnimatedSprite2D = pillar
		if pillar_sprite.sprite_frames != null and pillar_sprite.sprite_frames.has_animation("light"):
			pillar_sprite.play("light")
		print("[level] checkpoint_light id=%d frames=%d fps=%.0f dur=%.2fs"
			% [id, CHECKPOINT_FRAMES, CHECKPOINT_FPS, float(CHECKPOINT_FRAMES) / CHECKPOINT_FPS])
	elif pillar is Polygon2D:
		(pillar as Polygon2D).color = COLOR_CHECKPOINT_ON
	print("[level] checkpoint id=%d x=%.0f active=true" % [id, x])


func _build_goal() -> void:
	var area: Area2D = Area2D.new()
	area.collision_layer = 64
	area.collision_mask = 2
	area.position = Vector2(3150.0, 116.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(32.0, 64.0)
	shape_node.shape = rect
	area.add_child(shape_node)
	area.body_entered.connect(_on_goal_body_entered)
	add_child(area)

	if art_skin:
		_add_prop_sprite("GoalDoor", PROPS_GATE_CLOSED, Vector2(GOAL_DOOR_X, GOAL_DOOR_Y))
		print("[level] prop name=goal_gate state=closed x=3150")
		return
	var door: Polygon2D = Polygon2D.new()
	door.color = COLOR_GOAL
	door.polygon = PackedVector2Array([
		Vector2(3134.0, 84.0),
		Vector2(3166.0, 84.0),
		Vector2(3166.0, 148.0),
		Vector2(3134.0, 148.0)
	])
	add_child(door)


func _on_goal_body_entered(body: Node2D) -> void:
	if body != _player or _goal_reached:
		return
	_goal_reached = true
	var door: Node = get_node_or_null("GoalDoor")
	if door is Sprite2D:
		(door as Sprite2D).texture = PROPS_GATE_OPEN
		print("[level] prop name=goal_gate state=open")
	print("[level] goal_reached x=3150")
