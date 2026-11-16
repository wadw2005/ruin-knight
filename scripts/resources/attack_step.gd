extends Resource
## 一段近战攻击的数值与素材引用：由 WeaponData.steps 持有，实例写在 data/<武器>.tres。
## 不使用 class_name：项目内跨文件引用统一走 preload（与 player_tuning.gd 一致）。
## **本资源实例是数值的唯一权威来源**；docs/specs/player-combat.md 的表只作设计口径。
## 默认值故意全部留空（0 / 空）：Godot 只序列化与默认值不同的字段，留空才能让每个数值
## 都出现在 .tres 里，避免"改了脚本默认值、资源跟着变"的隐藏行为。
## 标 ## @required 的字段由 tools/check_data_contract.py 判据 B 校验「键真的写进了 .tres」。

## 状态名（对应玩家 13 状态机，如 attack_1）
## @required
@export var state_name: String = ""
## 本段伤害（点）
## @required
@export_range(0, 999, 1) var damage: int = 0
## 判定盒尺寸（px，宽 x 高）
## @required
@export var hitbox_size: Vector2i = Vector2i.ZERO
## 判定盒中心相对脚底原点的偏移（px，x 向右、y 向上为负）
## @required
@export var hitbox_offset: Vector2i = Vector2i.ZERO
## 命中击退速度（px/s）
## @required
@export_range(0.0, 600.0, 1.0, "suffix:px/s") var knockback: float = 0.0
## 前摇（s）
## @required
@export_range(0.0, 2.0, 0.01, "suffix:s") var windup_s: float = 0.0
## 判定持续（s）
## @required
@export_range(0.0, 2.0, 0.01, "suffix:s") var active_s: float = 0.0
## 后摇（s）
## @required
@export_range(0.0, 2.0, 0.01, "suffix:s") var recover_s: float = 0.0
## 身体条带（每帧 frame_size，宽 = 帧数 x frame_size.x）
## @required
@export var body_strip: Texture2D
## 身体帧数
## @required
@export_range(0, 16) var body_frames: int = 0
## 身体播放帧率（只允许 4 / 6 / 8 / 10 / 12，style-bible §6.1）
## @required
@export_range(0.0, 12.0, 2.0, "suffix:fps") var body_fps: float = 0.0
## 单帧尺寸（px），用于与条带宽度互校
## @required
@export var frame_size: Vector2i = Vector2i.ZERO
## 刀光条带（可为空；帧宽 48，帧中心 x=24 即身体中心）
## @required
@export var fx_strip: Texture2D
## 刀光帧数（与身体同帧序，style-bible §6.7）
## @required
@export_range(0, 16) var fx_frames: int = 0
