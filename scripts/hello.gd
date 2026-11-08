extends Node2D
## Root script for the hello test scene.

const GREETING: String = "Hello from Godot 4!"
const TOGGLE_INTERVAL: float = 0.5

@onready var hello_label: Label = $HelloLabel

var _toggle_timer: Timer = null


func _ready() -> void:
	print("[Hello] greeting=", GREETING)
	if hello_label != null:
		print("[Hello] label text = ", hello_label.text, " / position = ", hello_label.position)
	_setup_toggle_timer()


func _setup_toggle_timer() -> void:
	_toggle_timer = Timer.new()
	_toggle_timer.wait_time = TOGGLE_INTERVAL
	_toggle_timer.autostart = true
	_toggle_timer.timeout.connect(_on_toggle_timeout)
	add_child(_toggle_timer)


func _on_toggle_timeout() -> void:
	hello_label.visible = not hello_label.visible
	print("[Hello] label_visible=", hello_label.visible, " t_ms=", Time.get_ticks_msec())
