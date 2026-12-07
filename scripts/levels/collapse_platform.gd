extends StaticBody2D
## 崩塌石台（RK-038）：一段可站立的 StaticBody2D，玩家踩上 collapse_delay 秒后塌落，
## 塌落后 reset_delay 秒且玩家离开传感器才恢复；死亡/坠落重生由关卡调 reset_now() 立即复位。
##
## 所有时序与几何都来自 LevelSegment（data/levels/*.tres），本脚本不写 0.60/2.00 这类
## gameplay 数值。传感器盒直接由段尺寸推导：宽=段宽、高=段高、中心=段顶边，
## 覆盖站在平台顶上的玩家身体；不写 20x24/+12 这类孤立魔术数。
## 日志保持纯字符串（event=drop/restore/reset），不带数字 key=value。

var _collapse_delay: float = 0.0
var _reset_delay: float = 0.0
var _timer: float = 0.0
var _reset_timer: float = 0.0
var _collapsed: bool = false
var _player_inside: bool = false
var _shape: CollisionShape2D = null
var _visual: CanvasItem = null


## 由关卡在 add_child 前调用：size=段尺寸（像素），texture 为空时用 debug_color 画灰盒。
func setup(size: Vector2, delay: float, reset_delay: float, texture: Texture2D,
		debug_color: Color) -> void:
	_collapse_delay = delay
	_reset_delay = reset_delay
	collision_layer = 1
	collision_mask = 0

	_shape = CollisionShape2D.new()
	_shape.name = "Collision"
	var body_rect: RectangleShape2D = RectangleShape2D.new()
	body_rect.size = size
	_shape.shape = body_rect
	add_child(_shape)

	var sensor: Area2D = Area2D.new()
	sensor.name = "Sensor"
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	sensor.monitoring = true
	sensor.monitorable = false
	sensor.position = Vector2(0.0, -size.y * 0.5)
	var sensor_shape: CollisionShape2D = CollisionShape2D.new()
	var sensor_rect: RectangleShape2D = RectangleShape2D.new()
	sensor_rect.size = size
	sensor_shape.shape = sensor_rect
	sensor.add_child(sensor_shape)
	sensor.body_entered.connect(_on_body_entered)
	sensor.body_exited.connect(_on_body_exited)
	add_child(sensor)

	if texture != null:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.name = "Visual"
		sprite.texture = texture
		sprite.centered = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var tex_size: Vector2 = texture.get_size()
		if tex_size.x > 0.0 and tex_size.y > 0.0:
			sprite.scale = Vector2(size.x / tex_size.x, size.y / tex_size.y)
		add_child(sprite)
		_visual = sprite
	else:
		var poly: Polygon2D = Polygon2D.new()
		poly.name = "Visual"
		poly.color = debug_color
		poly.polygon = PackedVector2Array([
			Vector2(-size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, -size.y * 0.5),
			Vector2(size.x * 0.5, size.y * 0.5),
			Vector2(-size.x * 0.5, size.y * 0.5)
		])
		add_child(poly)
		_visual = poly


func _physics_process(delta: float) -> void:
	if _collapsed:
		if _reset_timer > 0.0:
			_reset_timer = maxf(_reset_timer - delta, 0.0)
		if _reset_timer <= 0.0 and not _player_inside:
			_restore()
		return
	if not _player_inside:
		return
	_timer = maxf(_timer - delta, 0.0)
	if _timer <= 0.0:
		_drop()


func is_collapsed() -> bool:
	return _collapsed


## 立即恢复：死亡/坠落重生的关卡级兜底，避免玩家回到空坑上连续坠落。
func reset_now() -> void:
	var was_collapsed: bool = _collapsed
	_collapsed = false
	_timer = 0.0
	_reset_timer = 0.0
	_set_collision(true)
	if _visual != null:
		_visual.visible = true
	if was_collapsed:
		print("[level] collapse event=reset")


func _on_body_entered(body: Node2D) -> void:
	if body == null:
		return
	_player_inside = true
	if _collapsed:
		return
	_timer = _collapse_delay


func _on_body_exited(body: Node2D) -> void:
	if body == null:
		return
	_player_inside = false
	if not _collapsed:
		_timer = 0.0


func _drop() -> void:
	_collapsed = true
	_timer = 0.0
	_reset_timer = _reset_delay
	_set_collision(false)
	if _visual != null:
		_visual.visible = false
	print("[level] collapse event=drop")


func _restore() -> void:
	_collapsed = false
	_timer = 0.0
	_reset_timer = 0.0
	_set_collision(true)
	if _visual != null:
		_visual.visible = true
	print("[level] collapse event=restore")


func _set_collision(enabled: bool) -> void:
	set_deferred("collision_layer", 1 if enabled else 0)
	if _shape != null:
		_shape.set_deferred("disabled", not enabled)
