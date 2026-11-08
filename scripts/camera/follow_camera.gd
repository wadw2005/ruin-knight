extends Camera2D
## 水平跟随 + 死区 ±16px，垂直锁定房间中心；相机边缘不越出房间。

@export var deadzone_x: float = 16.0
@export var room_width: float = 3200.0
@export var room_height: float = 180.0

var target: Node2D = null


func _ready() -> void:
	enabled = true


func _physics_process(_delta: float) -> void:
	if target == null:
		return
	var center_x: float = global_position.x
	var target_x: float = target.global_position.x
	if target_x > center_x + deadzone_x:
		center_x = target_x - deadzone_x
	elif target_x < center_x - deadzone_x:
		center_x = target_x + deadzone_x
	var half_width: float = 160.0
	var min_center: float = half_width
	var max_center: float = maxf(room_width - half_width, half_width)
	center_x = clampf(center_x, min_center, max_center)
	global_position = Vector2(center_x, room_height * 0.5)
