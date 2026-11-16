extends Resource
## RK-022 帧表：项目全部动画条带的 Entry 列表（data/anim_table.tres）。
## 用途：①给 tools/build_sprite_frames.gd 生成 SpriteFrames；②给 tests/anim_contract_test.gd
## 交叉校验帧数/帧率；③M3 状态机按 state 名索引动画。
## 不使用 class_name（同 weapon_data.gd）。

const AnimEntryRes = preload("res://scripts/resources/anim_entry.gd")

## 动画条目，顺序即生成顺序
## @required
@export var entries: Array[AnimEntryRes] = []
