extends Resource
## 道具摆放：把某份 PropDef 摆到关卡的某个坐标，带实例级参数（检查点序号）。
## 资产本体（贴图 / 帧率 / 碰撞盒）在 PropDef 里 —— 同一份资产摆多处只改这里。

const PropDefRes := preload("res://scripts/resources/prop_def.gd")

## 引用哪份资产定义（data/props/*.tres）。
@export var prop: PropDefRes
## 水平中心（像素）。
@export var x: float = 0.0
## 地面线（像素）：视觉图帧底贴地。
@export var y: float = 148.0
## 实例序号（检查点判断先后用；其余道具填 0）。
@export var id: int = 0
