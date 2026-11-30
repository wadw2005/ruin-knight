extends GutTest
## M3-PREP A 冒烟用例：验证 GUT 能在 headless 下跑通并计数。

func test_smoke_passes() -> void:
	assert_eq(1 + 1, 2)
