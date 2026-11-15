extends Resource
## 场景道具 / 敌人的静态资产定义：画什么、多大、挡不挡人、触不触发。
## 行为（检查点点亮、门打开、角色播动画）由关卡脚本按 behavior 分支，数据只管形状与素材。
##
## 坐标系约定：摆放点的 y 是锚点，含义随 behavior 不同——
## 道具 / 检查点 / 门：y = 地面线，视觉按帧底贴地上排（左缘 = x - 宽/2，顶 = y - 高），
## 即 visual_top_left() 的算法；角色：y = 节点位置，动画偏移交给 anim_offset
## （与原 _add_character_marker 一致），所以同一份资产在任何高度都摆得正。

## 行为分支：none = 纯装饰 / 实体道具，character = 播动画，checkpoint = 可点亮存档点，goal = 终点门。
@export_enum("none", "character", "checkpoint", "goal") var behavior: String = "none"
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
## 条带帧数；1 = 静态单帧。
@export var frames: int = 1
## 单帧尺寸（像素）；frames = 1 时忽略。
@export var frame_size: Vector2i = Vector2i(16, 16)
## 播放帧率（fps）。
@export var fps: float = 10.0
## 是否循环播放（检查点点亮停在末帧，不循环）。
@export var loop: bool = false
## art_skin = false 时的占位颜色。
@export var debug_color: Color = Color("ffffff")
## art_skin = false 时点亮后的颜色（检查点用；其余道具不用）。
@export var debug_color_on: Color = Color("ffffff")

@export_group("角色")
## 帧表资源（data/sprite_frames/）；非空时用 AnimatedSprite2D 播动画。
@export var sprite_frames: SpriteFrames
## 初始动画名。
@export var default_anim: String = ""
## 动画锚点偏移（像素）。
@export var anim_offset: Vector2 = Vector2.ZERO

@export_group("碰撞与触发")
## 实体碰撞盒尺寸（像素）；零 = 不挡人，不建 StaticBody2D。
@export var collision_size: Vector2 = Vector2.ZERO
## 触发盒尺寸（像素）；零 = 不建 Area2D。
@export var trigger_size: Vector2 = Vector2.ZERO
## 触发盒中心相对摆放点的偏移（像素）。
@export var trigger_offset: Vector2 = Vector2.ZERO


## 视觉尺寸（像素）：条带用单帧尺寸，单帧用贴图尺寸。
func visual_size() -> Vector2:
	if frames > 1:
		return Vector2(frame_size)
	if texture != null:
		return texture.get_size()
	return Vector2.ZERO


## 视觉左上角：以摆放点（x = 水平中心，y = 地面线）为基准，帧底贴地。
func visual_top_left(anchor: Vector2) -> Vector2:
	return Vector2(anchor.x - visual_size().x * 0.5, anchor.y - visual_size().y)
