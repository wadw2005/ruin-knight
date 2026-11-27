extends CanvasLayer
## 游戏内调参面板：F1 开关；滑块由玩家 tuning 资源的 @export_range 自动生成，
## 拖动即时写入运行时资源（下一条起跳立即生效）；「保存」另存带时间戳的 .tres 到
## user://tuning/，绝不写 res://data（BUG-089：仓库里不许出现运行期快照），也不覆盖
## data/player_tuning.tres；
## 「重置」回到面板创建时的初始值。不新增输入动作，不改 project.godot。

const TUNING_PATH: String = "res://data/player_tuning.tres"
const COLOR_TEXT: Color = Color("cbdbfc")
const COLOR_DIM: Color = Color("94b0c2")
const COLOR_ACCENT: Color = Color("a7f070")
const COLOR_FAIL: Color = Color("ff5a5f")

const LABELS: Dictionary = {
	"max_speed": "最大速度",
	"acceleration": "加速度",
	"friction": "摩擦",
	"air_acceleration": "空中加速",
	"max_fall_speed": "最大下落",
	"jump_height": "跳跃高度",
	"time_to_apex": "到顶时间",
	"fall_gravity_multiplier": "下落倍率",
	"coyote_time": "土狼时间",
	"jump_buffer_time": "跳跃缓冲",
	"corner_correction": "拐角修正",
	"denial_reason_grace": "拒绝宽限",
	"block_enter_delay": "格挡延迟",
	"block_move_mult": "格挡移速",
}

const ORDER: Array[String] = [
	"max_speed", "acceleration",
	"friction", "air_acceleration",
	"max_fall_speed", "jump_height",
	"time_to_apex", "fall_gravity_multiplier",
	"coyote_time", "jump_buffer_time",
	"corner_correction", "denial_reason_grace",
	"block_enter_delay", "block_move_mult",
]

var _panel: PanelContainer
var _derived: Label
var _status: Label
var _grid: GridContainer
var _rows: Dictionary = {}
var _defaults: Dictionary = {}
var _props: Array[Dictionary] = []
var _tuning: Resource = null
var _building: bool = false
## 最近一次保存的落点（user://），供探针与排障取事实；空串表示还没保存过。
var _last_save_path: String = ""


func _ready() -> void:
	var player: Node = _find_player()
	if player == null:
		print("[tune] player_missing")
		return
	_tuning = player.get("tuning") as Resource
	if _tuning == null:
		print("[tune] tuning_missing")
		return
	var prop_list: Array = _tuning.get_property_list()
	for entry: Dictionary in prop_list:
		if (int(entry["usage"]) & PROPERTY_USAGE_EDITOR) == 0:
			continue
		if int(entry["hint"]) != PROPERTY_HINT_RANGE:
			continue
		_props.append(entry)
	_build_ui()
	print("[tune] ready player=%s props=%d" % [player.name, _rows.size()])


func _find_player() -> Node:
	var meter: Node = get_tree().get_first_node_in_group("jump_meter")
	if meter != null:
		return meter.get_parent()
	return get_parent().get_node_or_null("Player")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F1 or key_event.physical_keycode == KEY_F1:
		## BUG-024：_ready 因 player_missing / tuning_missing 提前 return 时 _panel 恒 null；
		## F1 是全局输入回调，必须先判空，否则一次按键就把整局打崩。
		if _panel == null:
			print("[tune] toggle_ignored reason=ui_missing")
			return
		_panel.visible = not _panel.visible
		print("[tune] panel visible=%s" % str(_panel.visible))
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(2.0, 24.0)
	_panel.custom_minimum_size = Vector2(300.0, 0.0)
	_panel.visible = false
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.1, 0.92)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(3.0)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	_panel.add_child(box)

	box.add_child(_make_label("调参面板  F1 开关", COLOR_ACCENT))
	_derived = _make_label("v0=--  上升g=--  下落g=--", COLOR_DIM)
	box.add_child(_derived)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 0)
	box.add_child(_grid)

	for prop_name: String in _ordered_props():
		_add_row(prop_name)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 4)
	box.add_child(buttons)
	var save_button: Button = _make_button("保存")
	save_button.pressed.connect(_on_save_pressed)
	buttons.add_child(save_button)
	var reset_button: Button = _make_button("重置")
	reset_button.pressed.connect(_on_reset_pressed)
	buttons.add_child(reset_button)

	_status = _make_label("另存 .tres · 不覆盖原卡", COLOR_DIM)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.clip_text = true
	buttons.add_child(_status)
	_refresh_derived()


func _ordered_props() -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in _props:
		found.append(String(entry["name"]))
	var ordered: Array[String] = []
	for prop_name: String in ORDER:
		if found.has(prop_name):
			ordered.append(prop_name)
	for prop_name: String in found:
		if not ordered.has(prop_name):
			ordered.append(prop_name)
	return ordered


func _add_row(prop_name: String) -> void:
	var info: Dictionary = _parse_range(prop_name)
	if info.is_empty():
		return
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	_grid.add_child(row)

	var name_label: Label = _make_label(String(LABELS.get(prop_name, prop_name)), COLOR_TEXT)
	name_label.custom_minimum_size = Vector2(46.0, 0.0)
	row.add_child(name_label)

	var slider: HSlider = HSlider.new()
	slider.min_value = float(info["min"])
	slider.max_value = float(info["max"])
	slider.step = float(info["step"])
	slider.custom_minimum_size = Vector2(52.0, 10.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_NONE
	var current: float = float(_tuning.get(prop_name))
	slider.value = current
	row.add_child(slider)

	var value_label: Label = _make_label(_format_value(current, info), COLOR_DIM)
	value_label.custom_minimum_size = Vector2(34.0, 0.0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value_label)

	_defaults[prop_name] = current
	_rows[prop_name] = {
		"slider": slider,
		"value": value_label,
		"fmt": String(info["fmt"]),
		"suffix": String(info["suffix"]),
	}
	slider.value_changed.connect(_on_slider_changed.bind(prop_name))


func _parse_range(prop_name: String) -> Dictionary:
	for entry: Dictionary in _props:
		if String(entry["name"]) != prop_name:
			continue
		var parts: PackedStringArray = String(entry["hint_string"]).split(",")
		if parts.size() < 3:
			return {}
		var step: float = float(parts[2])
		var suffix: String = ""
		for index: int in range(3, parts.size()):
			if parts[index].begins_with("suffix:"):
				suffix = parts[index].substr(7)
		var fmt: String = "%.0f"
		if step < 0.01:
			fmt = "%.3f"
		elif step < 0.1:
			fmt = "%.2f"
		elif step < 1.0:
			fmt = "%.1f"
		return {
			"min": float(parts[0]),
			"max": float(parts[1]),
			"step": step,
			"suffix": suffix,
			"fmt": fmt,
		}
	return {}


func _on_slider_changed(value: float, prop_name: String) -> void:
	if _building or _tuning == null:
		return
	_tuning.set(prop_name, value)
	var entry: Dictionary = _rows[prop_name]
	var value_label: Label = entry["value"] as Label
	value_label.text = String(entry["fmt"]) % value + String(entry["suffix"])
	_refresh_derived()


func _refresh_derived() -> void:
	if _tuning == null or _derived == null:
		return
	_derived.text = "v0=%.0f  上升g=%.0f  下落g=%.0f" % [
		float(_tuning.call("get_jump_velocity")),
		float(_tuning.call("get_jump_gravity")),
		float(_tuning.call("get_fall_gravity")),
	]


func _on_save_pressed() -> void:
	if _tuning == null:
		return
	var stamp: String = Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "-")
	## BUG-089：固定写 user://tuning/——res://data 是仓库内容，运行期快照会把工作区弄脏。
	var dir: String = "user://tuning"
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var path: String = "%s/player_tuning_%s.tres" % [dir, stamp]
	var copy: Resource = _tuning.duplicate()
	var err: int = ResourceSaver.save(copy, path)
	_last_save_path = path if err == OK else ""
	print("[tune] save path=%s result=%d" % [path, err])
	if err == OK:
		_status.text = "已保存 %s" % path.get_file()
		_status.add_theme_color_override("font_color", COLOR_ACCENT)
	else:
		_status.text = "保存失败 err=%d" % err
		_status.add_theme_color_override("font_color", COLOR_FAIL)


func _on_reset_pressed() -> void:
	if _tuning == null:
		return
	_building = true
	for key: Variant in _rows.keys():
		var prop_name: String = String(key)
		var entry: Dictionary = _rows[prop_name]
		var value: float = float(_defaults[prop_name])
		_tuning.set(prop_name, value)
		var slider: HSlider = entry["slider"] as HSlider
		slider.value = value
		var value_label: Label = entry["value"] as Label
		value_label.text = String(entry["fmt"]) % value + String(entry["suffix"])
	_building = false
	_refresh_derived()
	print("[tune] reset")
	_status.text = "已重置为初始值"
	_status.add_theme_color_override("font_color", COLOR_DIM)


func _format_value(value: float, info: Dictionary) -> String:
	return String(info["fmt"]) % value + String(info["suffix"])


func _make_label(text: String, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 8)
	button.focus_mode = Control.FOCUS_NONE
	button.flat = true
	button.custom_minimum_size = Vector2(36.0, 12.0)
	return button
