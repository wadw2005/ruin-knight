extends Resource
## 关卡区域（S0–S8 这种分段）：玩家进入时打日志，后续给战斗 / 演出分段用。
## 碰撞层固定 layer 64 / mask 2（区域层约定），属于引擎语义，不放进数据。

## 区域名（日志与状态用，如 "S0_start"）。
@export var zone_name: String = ""
## 区域矩形：position.x + size.x 是水平范围；size.y <= 0 表示满高（由关卡的 room_height 补齐），
## 避免把房间高度逐条抄进数据、改房间高度时两者脱节。
@export var rect: Rect2 = Rect2(0.0, 0.0, 320.0, 0.0)
