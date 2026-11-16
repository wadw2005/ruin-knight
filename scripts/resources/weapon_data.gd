extends Resource
## 一把武器的全部数值与素材引用：玩家攻击逻辑只读本资源，不写死任何攻击数值。
## 不使用 class_name：项目内跨文件引用统一走 preload（与 player_tuning.gd 一致）。
## 默认值故意留空（0 / 空），理由见 attack_step.gd 文件头。

const AttackStepRes = preload("res://scripts/resources/attack_step.gd")

## 显示名（用于日志与 UI）
## @required
@export var display_name: String = ""
## 连段窗口（s）：判定结束后仍可接下一段的时间
## @required
@export_range(0.0, 1.0, 0.01, "suffix:s") var combo_window: float = 0.0
## 攻击预输入缓冲（s）：后摇结束前的预输入保留时间
## @required
@export_range(0.0, 0.5, 0.005, "suffix:s") var attack_buffer: float = 0.0
## 三段攻击，数组顺序即连段顺序
## @required
@export var steps: Array[AttackStepRes] = []
