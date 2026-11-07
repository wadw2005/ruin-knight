extends Node2D
## Root script for the hello test scene.

const GREETING: String = "[Hello] Hello from Godot 4!"

@onready var hello_label: Label = $HelloLabel


func _ready() -> void:
	print(GREETING)
	if hello_label != null:
		print("[Hello] label text = ", hello_label.text, " / position = ", hello_label.position)
