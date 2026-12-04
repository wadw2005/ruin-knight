extends GutTest
## M3 批 4：13 态迁移表纯函数 GUT（GDD §3.2）。D3 指定三例非法迁移必须判 false。

const PlayerScript = preload("res://scripts/player/player.gd")


func test_illegal_dead_to_run() -> void:
	assert_false(PlayerScript.is_transition_allowed("dead", "run"), "dead 不可迁出")


func test_illegal_hurt_to_attack() -> void:
	assert_false(PlayerScript.is_transition_allowed("hurt", "attack_1"), "hurt 不可迁入攻击")


func test_illegal_land_to_parry() -> void:
	assert_false(PlayerScript.is_transition_allowed("land", "parry"), "land 不可迁入弹反")


func test_illegal_dead_to_hurt() -> void:
	## dead 是终态（GDD:191）：hurt 特判不得把它放行
	assert_false(PlayerScript.is_transition_allowed("dead", "hurt"), "dead 不可迁入 hurt")


func test_dead_self_transition_idempotent() -> void:
	assert_true(PlayerScript.is_transition_allowed("dead", "dead"), "dead 自身幂等")


func test_air_attack_transitions_allowed() -> void:
	## GDD §3.2 表未列空中攻击；M3 现状允许（见 player.gd 迁移表注释）
	assert_true(PlayerScript.is_transition_allowed("jump_rise", "attack_1"), "上升段可起手")
	assert_true(PlayerScript.is_transition_allowed("jump_fall", "attack_1"), "下落段可起手")


func test_legal_transitions() -> void:
	assert_true(PlayerScript.is_transition_allowed("jump_fall", "land"), "jump_fall→land")
	assert_true(PlayerScript.is_transition_allowed("block", "parry"), "block→parry")
	assert_true(PlayerScript.is_transition_allowed("idle", "hurt"), "任意态→hurt")
	assert_true(PlayerScript.is_transition_allowed("hurt", "dead"), "任意态→dead")
