extends Node2D
## Root script for the hello test scene.

const GREETING: String = "Hello from Godot 4!"
const TOGGLE_INTERVAL: float = 0.5
## 批 5 t73：hello golden 数值指标真源（只读不改玩法）。
const PLAYER_TUNING_PATH: String = "res://data/player_tuning.tres"

@onready var hello_label: Label = $HelloLabel

var _toggle_timer: Timer = null


func _ready() -> void:
	print("[hello] greeting=", GREETING)
	if hello_label != null:
		print("[hello] label_text=", hello_label.text, " position=", hello_label.position)
	_print_tuning_metrics()
	_setup_toggle_timer()


func _setup_toggle_timer() -> void:
	_toggle_timer = Timer.new()
	_toggle_timer.wait_time = TOGGLE_INTERVAL
	_toggle_timer.autostart = true
	_toggle_timer.timeout.connect(_on_toggle_timeout)
	add_child(_toggle_timer)


func _on_toggle_timeout() -> void:
	hello_label.visible = not hello_label.visible
	print("[hello] label_visible=", hello_label.visible, " t_ms=", Time.get_ticks_msec())


## 批 5 t73：打印玩家 tuning 关键数值（golden 数值指标，值全部来自 data/player_tuning.tres）。
## 只在自身作为主场景运行时打印（防实例化泄漏，同 anim_preview 口径）。
func _print_tuning_metrics() -> void:
	if get_tree().current_scene != self:
		return
	var tuning: Resource = load(PLAYER_TUNING_PATH)
	if tuning == null:
		push_error("[hello] tuning_missing")
		return
	print("[hello] subject=player max_speed=%.1f jump_height=%.1f time_to_apex=%.2f coyote_time=%.2f" % [
		float(tuning.get("max_speed")),
		float(tuning.get("jump_height")),
		float(tuning.get("time_to_apex")),
		float(tuning.get("coyote_time")),
	])
