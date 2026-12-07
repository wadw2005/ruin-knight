extends Resource
## 场景道具 / 敌人的静态资产定义：画什么、多大、挡不挡人、触不触发。
## 行为（检查点点亮、门打开、角色播动画）由关卡脚本按 behavior 分支，数据只管形状与素材。
##
## 坐标系约定：摆放点的 y 是锚点，含义随 behavior 不同——
## 道具 / 检查点 / 门：y = 地面线，视觉按帧底贴地上排（左缘 = x - 宽/2，顶 = y - 高），
## 即「左缘 = x - 宽/2，顶 = y - 高」；角色：y = 节点位置，动画偏移交给 anim_offset
## （与原 _add_character_marker 一致），所以同一份资产在任何高度都摆得正。
##
## 默认值故意留空（0 / 空）：Godot 只序列化与默认值不同的字段，留空才能让「没填」
## 显形（BUG-015 的 16x16 / fps 10 曾把缺失伪装成合法值），缺失由 missing_fields() 按
## behavior 报出；标 ## @required 的字段由 tools/check_data_contract.py 判据 B 校验。

## 行为分支：none = 纯装饰 / 实体道具，character = 播动画，checkpoint = 可点亮存档点，goal = 终点门。
## 下面 @export_enum 的字面量只是编辑器下拉提示；真正的合法集合是 BEHAVIORS，
## 未知值不再静默降级成普通装饰（CAND-2-01），由 missing_fields() 报出。
@export_enum("none", "character", "checkpoint", "goal", "heal") var behavior: String = "none"
## @required
## 资产 id：静态道具节点名由 "Prop_<prop_id>_<x>" 生成，也用于日志。
@export var prop_id: String = ""
## 固定节点名（角色 WeepingIdol / MossCrow、门 GoalDoor 用）；
## 空则按 behavior 生成：none = "Prop_<贴图文件名>_<x>"，checkpoint = "CheckpointPillar<id>"。
@export var node_name: String = ""

@export_group("视觉")
## 单帧贴图，或条带图集（frames > 1 时按 frame_size 横向切帧）。
@export var texture: Texture2D
## 目标态贴图（门的开启形态）。
@export var open_texture: Texture2D
## 条带帧数；0 = 未配置（静态单帧写 1），checkpoint 必填。
@export var frames: int = 0
## 单帧尺寸（像素）；frames = 1 时忽略，checkpoint 必填。
@export var frame_size: Vector2i = Vector2i.ZERO
## 播放帧率（fps）；checkpoint 必填，0 = 未配置。
@export var fps: float = 0.0
## 单帧待机动画的播放速度（检查点的 off 用）；checkpoint 必填，0 = 未配置。
@export var idle_fps: float = 0.0
## 是否循环播放（检查点点亮停在末帧，不循环）。
@export var loop: bool = false
## art_skin = false 时的占位颜色；全透明 = 未配置（灰盒下会告警，不再默认白）。
@export var debug_color: Color = Color(0, 0, 0, 0)
## art_skin = false 时点亮后的颜色（检查点用；其余道具不用）。
@export var debug_color_on: Color = Color(0, 0, 0, 0)
## 被使用后的贴图色调（回血泉用）：压暗表示已空；全透明 = 未配置（heal 必填）。
@export var used_modulate: Color = Color(0, 0, 0, 0)

@export_group("角色")
## 帧表资源（data/sprite_frames/）；非空时用 AnimatedSprite2D 播动画。
@export var sprite_frames: SpriteFrames
## 初始动画名。
@export var default_anim: String = ""
## 动画锚点偏移（像素）。
@export var anim_offset: Vector2 = Vector2.ZERO
## 可选：非空时该 character 不再播静态 marker，而是实例化敌人脚本（RK-035）。
## 默认 null = 旧行为，保持动画 marker；不标 @required，避免所有 character .tres 被门禁强制带键。
@export var enemy_script: Script
## 敌人脚本的 stats 资源（mossguard_stats.tres / weeping_idol_stats.tres / moss_crow_stats.tres）。
## 仅当 enemy_script 非空时必填；由 missing_fields() 按组合报缺。
@export var enemy_stats: Resource

@export_group("碰撞与触发")
## 实体碰撞盒尺寸（像素）；零 = 不挡人，不建 StaticBody2D。
@export var collision_size: Vector2 = Vector2.ZERO
## 触发盒尺寸（像素）；零 = 不建 Area2D。
@export var trigger_size: Vector2 = Vector2.ZERO
## 触发盒中心相对摆放点的偏移（像素）。
@export var trigger_offset: Vector2 = Vector2.ZERO


## 合法 behavior 集合的唯一来源：@export_enum 只是编辑器下拉，序列化时不校验，
## 所以运行时与静态门禁都必须查这里（否则写错一个字母就静默变成纯装饰道具）。
const BEHAVIORS: Array[String] = ["none", "character", "checkpoint", "goal", "heal"]


## behavior 是否合法（静态门禁与运行时体检共用）。
func is_known_behavior() -> bool:
	return BEHAVIORS.has(behavior)


## 按 behavior 的必填字段（空数组 = 数据完整）。
## character 不吃贴图，checkpoint / goal 吃触发盒——用一条通用规则会误报（R3）。
func missing_fields() -> PackedStringArray:
	var missing: PackedStringArray = PackedStringArray()
	if not is_known_behavior():
		missing.append("behavior")
	match behavior:
		"character":
			if sprite_frames == null:
				missing.append("sprite_frames")
			if default_anim == "":
				missing.append("default_anim")
			if enemy_script != null and enemy_stats == null:
				missing.append("enemy_stats")
		"checkpoint":
			if texture == null:
				missing.append("texture")
			if frames <= 0:
				missing.append("frames")
			if frame_size.x <= 0 or frame_size.y <= 0:
				missing.append("frame_size")
			if fps <= 0.0:
				missing.append("fps")
			if idle_fps <= 0.0:
				missing.append("idle_fps")
			if trigger_size.x <= 0.0 or trigger_size.y <= 0.0:
				missing.append("trigger_size")
		"goal":
			if texture == null:
				missing.append("texture")
			if trigger_size.x <= 0.0 or trigger_size.y <= 0.0:
				missing.append("trigger_size")
		"heal":
			if texture == null:
				missing.append("texture")
			if trigger_size.x <= 0.0 or trigger_size.y <= 0.0:
				missing.append("trigger_size")
			if used_modulate.a <= 0.0:
				missing.append("used_modulate")
		_:
			if texture == null:
				missing.append("texture")
	if fps < 0.0:
		missing.append("fps<0")
	if idle_fps < 0.0:
		missing.append("idle_fps<0")
	return missing


## 视觉尺寸（像素）：条带用单帧尺寸，单帧用贴图尺寸。
func visual_size() -> Vector2:
	if frames > 1:
		return Vector2(frame_size)
	if texture != null:
		return texture.get_size()
	return Vector2.ZERO
