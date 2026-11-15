extends Resource
## 灰盒地形段：一个矩形碰撞块 + 它的材质。坐标与尺寸都是像素，相对关卡原点。
## 不使用 class_name：项目内跨文件引用统一走 preload（同 scripts/resources/anim_table.gd）。

## 段矩形：position = 左上角，size = 宽 × 高（像素）。
@export var rect: Rect2 = Rect2(0.0, 0.0, 16.0, 16.0)
## 材质：只影响视觉（瓦片 / 配色），不影响碰撞；决定用哪张地表瓦片。
@export_enum("ground", "step", "platform", "ceiling") var kind: String = "ground"
