extends Resource
## RK-022：一条动画条目，是 data/anim_table.tres 的元素。
## **动画的帧数 / 帧率 / 循环标记的唯一权威来源**就是这张表；tools/build_sprite_frames.gd
## 从表生成 SpriteFrames，运行时不手改生成的 .tres（改了会在下次生成时被覆盖）。
## 不使用 class_name：项目内跨文件引用统一走 preload（与 weapon_data.gd 一致）。
## 默认值故意留空，理由同 attack_step.gd 文件头。
## 标 ## @required 的字段由 tools/check_data_contract.py 判据 B 校验「键真的写进了 .tres」。

## 主体名（player / mossguard / weeping_idol / moss_crow / boss），与 layer 一起决定输出到哪个 SpriteFrames
## @required
@export var subject: String = ""
## 层：body = 身体帧，weapon = 独立武器帧（style-bible §1.18）
@export var layer: String = "body"
## 动画名（= 资产状态名；死亡用 death 而非状态机的 dead，见 docs/audit-2026-11-12.md AUD-09）
## @required
@export var state: String = ""
## 横向条带：每帧等宽、无间隔、透明背景
## @required
@export var strip: Texture2D
## 帧数，必须等于 条带宽 / frame_size.x
## @required
@export_range(0, 32, 1) var frames: int = 0
## 播放帧率，只允许 4 / 6 / 8 / 10 / 12（style-bible §6.1）
## @required
@export_range(0.0, 12.0, 2.0, "suffix:fps") var fps: float = 0.0
## 是否循环（style-bible §6.3：循环动画循环播放，攻击等非循环动画不循环）
@export var loop: bool = false
## 单帧尺寸（px），用于切 AtlasTexture 并与条带互校
## @required
@export var frame_size: Vector2i = Vector2i.ZERO
## 锚点类型：feet = 脚底贴帧底（落地角色），center = 帧中心（飞行单位，如苔鸦）
## 由它决定 offset 的合法取值，tools/sprite_frames_builder.gd 会校验两者一致
## @required
@export_enum("feet", "center") var anchor: String = "feet"
## 锚点偏移（AnimatedSprite2D centered=true；style-bible §1.20 通式）
## feet → (0, -帧高/2)；center → (0, 0)。必须与上方 anchor 自洽
## @required
@export var offset: Vector2 = Vector2.ZERO
## 口径与来源备注（帧率依据、单帧占位说明、AUD 映射等）
@export_multiline var note: String = ""
