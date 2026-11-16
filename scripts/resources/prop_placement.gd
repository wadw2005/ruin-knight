extends Resource
## 道具摆放：把某份 PropDef 摆到关卡的某个坐标，带实例级参数（检查点序号）。
## 资产本体（贴图 / 帧率 / 碰撞盒）在 PropDef 里 —— 同一份资产摆多处只改这里。

const PropDefRes := preload("res://scripts/resources/prop_def.gd")

## 引用哪份资产定义（data/props/*.tres）。
## @required
@export var prop: PropDefRes
## 水平中心（像素）。
## @required
@export var x: float = 0.0
## 锚点纵坐标（像素）：道具 / 检查点 / 门填地面线（视觉帧底贴地，左上 = (x - w/2, y - h)）；
## character 填节点位置（帧中心，再叠加 prop_def.anim_offset），不是地面线。
## 默认 0 = 房间顶部，是明显的错位，提醒必须显式填（不要默认成某一关的地面线）。
## @required
@export var y: float = 0.0
## 实例序号（检查点判断先后用；其余道具填 0）。
@export var id: int = 0
