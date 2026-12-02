extends Resource
## 灰盒地形段：一个矩形碰撞块 + 它的材质。坐标与尺寸都是像素，相对关卡原点。
## 不使用 class_name：项目内跨文件引用统一走 preload（同 scripts/resources/anim_table.gd）。
##
## 「材质」与「有没有碰撞」是两件事（BUG-100）：kind 决定贴哪张瓦片 / 取哪个灰盒色，
## hole 决定这一段是不是可坠落的竖井。坑不再是 kind 的一个值——那样会变成两个建造器
## 各自解释一遍（graybox 会把它建成实心陷阱），正是 BUG-100 的形态。

## 段矩形：position = 左上角，size = 宽 × 高（像素）。
## @required Rect2() = 未配置（漏写会得到零矩形而不是 16x16 的假地板，BUG-016）
@export var rect: Rect2 = Rect2()
## 材质：只影响视觉（瓦片 / 配色），不影响碰撞；决定用哪张地表瓦片。
## @required
@export_enum("ground", "step", "platform", "ceiling") var kind: String = "ground"
## 可坠落竖井：true 时不建碰撞体、不换皮，只画一块深色竖井；掉过 fall_limit 由关卡判重生。
## 默认 false = 实心（旧行为）。本字段不标 @required——false 本身就是合法取值（BUG-101 后，
## 只有行首 ## @required 才算标记，这句话里的 @required 不会把它变成必填）。
@export var hole: bool = false
## 单向平台：true 时建 one_way 碰撞条（layer 8、顶 4px）——从上方可站、下方可上跳穿过、
## 按住下 + 跳可穿下。与 kind 正交（BUG-100）：kind 只决定视觉材质，one_way 只决定碰撞形态。
## 默认 false = 实心（旧行为）。本字段不标 @required——false 本身就是合法取值。
@export var one_way: bool = false
