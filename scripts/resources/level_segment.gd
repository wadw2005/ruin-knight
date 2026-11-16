extends Resource
## 灰盒地形段：一个矩形碰撞块 + 它的材质。坐标与尺寸都是像素，相对关卡原点。
## 不使用 class_name：项目内跨文件引用统一走 preload（同 scripts/resources/anim_table.gd）。

## 段矩形：position = 左上角，size = 宽 × 高（像素）。
## @required Rect2() = 未配置（漏写会得到零矩形而不是 16x16 的假地板，BUG-016）
@export var rect: Rect2 = Rect2()
## 材质：只影响视觉（瓦片 / 配色），不影响碰撞；决定用哪张地表瓦片。
## @required pit = 可坠落竖井（无碰撞，深色），test_room / 关卡里的坑用它
@export_enum("ground", "step", "platform", "ceiling", "pit") var kind: String = "ground"
