extends CharacterBody2D
## 泣石像石弹（RK-032）：抛物线飞行，命中或 flight_s 到期回收（本批不检测地形）。
## 伤害/尺寸/速度/时长全部由 weeping_idol_enemy 从 .tres 传入，本脚本不写死 gameplay 数值。
signal finished

const HitboxRes = preload("res://scripts/components/hitbox.gd")
const StoneBulletTexture: Texture2D = preload("res://assets/sprites/fx/fx_stone_bullet_6x6.png")

## 水平/竖直速度（px/s，y 向下为正）与重力（px/s²）——探针只读校验弹道。
var vx: float = 0.0
var vy: float = 0.0
var gravity: float = 0.0
var flight_s: float = 0.0
var damage: int = 0
var kind: String = ""
var _elapsed: float = 0.0
var _finished: bool = false
var _hitbox: HitboxRes
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.texture = StoneBulletTexture
	_sprite.centered = true
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.z_index = 1
	add_child(_sprite)


## 装配：弹体本身不参与物理，伤害由子 Hitbox（projectile 层）转交玩家 Hurtbox。
func setup(
	p_damage: int,
	p_kind: String,
	p_size: Vector2i,
	p_flight_s: float,
	p_velocity: Vector2,
	p_gravity: float,
	p_attacker: Node,
) -> void:
	damage = p_damage
	kind = p_kind
	flight_s = p_flight_s
	vx = p_velocity.x
	vy = p_velocity.y
	gravity = p_gravity
	_hitbox = HitboxRes.new()
	_hitbox.name = "BulletHitbox"
	_hitbox.collision_layer = 32  # projectile 层（layer 6）
	_hitbox.collision_mask = 0  # 被动：由玩家 Hurtbox 检测
	_hitbox.damage = damage
	_hitbox.kind = kind
	_hitbox.knockback = 0.0  # 泣石像无击退：弹体不得把玩家推开
	_hitbox.once_per_swing = true
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.name = "Shape"
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(p_size)
	shape.shape = rect
	_hitbox.add_child(shape)
	add_child(_hitbox)
	_hitbox.attacker_path = _hitbox.get_path_to(p_attacker)
	_hitbox.hit_landed.connect(_on_hit_landed)


func _physics_process(delta: float) -> void:
	if _finished:
		return
	global_position += Vector2(vx, vy) * delta
	vy += gravity * delta
	_elapsed += delta
	if _elapsed >= flight_s:
		_retire()


func _on_hit_landed(_target: Node) -> void:
	_retire()


func _retire() -> void:
	if _finished:
		return
	_finished = true
	finished.emit()
	queue_free()
