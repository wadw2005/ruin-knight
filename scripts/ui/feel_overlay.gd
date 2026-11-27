extends CanvasLayer
## 左上角手感叠加层：实测 / 目标；偏差 ≤2px、≤0.02s 显示绿色，否则红色。
## 仅调试版生效（OS.is_debug_build），F2 开关。

const TOLERANCE_PX: float = 2.0
const TOLERANCE_S: float = 0.02
const COLOR_PASS: Color = Color("a7f070")
const COLOR_FAIL: Color = Color("ff5a5f")
const COLOR_IDLE: Color = Color("94b0c2")

var _panel: PanelContainer
var _label: Label
var _meter: Node = null
var _last_serial: int = -1


func _ready() -> void:
	if not OS.is_debug_build():
		_shutdown_for_release()
		return
	_build_ui()
	_meter = get_tree().get_first_node_in_group("jump_meter")
	if _meter == null:
		print("[feel_overlay] meter_missing")
	else:
		print("[feel_overlay] ready meter=%s" % _meter.get_parent().name)
	_refresh()


## BUG-028：release 构建下整层退场。queue_free() 只是排进队列，本帧仍在树里；
## 先停掉回调，否则同帧的任何输入/process 访问都会碰到还没建的 UI。
## 抽成独立方法是为了让探针能动态跑到这条真实路径（验收强度：非 debug 分支不再只有静态断言）。
func _shutdown_for_release() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	queue_free()


func _process(_delta: float) -> void:
	if _meter == null:
		return
	var serial: int = int(_meter.get("result_serial"))
	if serial != _last_serial:
		_last_serial = serial
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F2 or key_event.physical_keycode == KEY_F2:
		## BUG-028：非 debug build / UI 未建时 _panel 恒 null，F2 必须先判空。
		if _panel == null:
			print("[feel_overlay] toggle_ignored reason=ui_missing")
			return
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(4.0, 4.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.1, 0.85)
	style.set_corner_radius_all(2)
	style.set_content_margin_all(3.0)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", COLOR_IDLE)
	_panel.add_child(_label)


func _refresh() -> void:
	if _meter == null:
		_label.text = "最高 --/-- px  到顶 --/-- s  滞空 --/-- s  x=--"
		return
	var target_apex: float = float(_meter.call("get_target_apex"))
	var target_t_apex: float = float(_meter.call("get_target_time_to_apex"))
	var target_air: float = float(_meter.call("get_target_air_time"))
	var has_result: bool = bool(_meter.get("has_result"))
	if not has_result:
		_label.text = "最高 --/%.0f px  到顶 --/%.2f s  滞空 --/%.2f s  x=--" % [target_apex, target_t_apex, target_air]
		_label.add_theme_color_override("font_color", COLOR_IDLE)
		return
	var apex: float = float(_meter.get("last_apex"))
	var t_apex: float = float(_meter.get("last_t_apex"))
	var air: float = float(_meter.get("last_air"))
	var dx: float = float(_meter.get("last_dx"))
	var passed: bool = absf(apex - target_apex) <= TOLERANCE_PX and absf(t_apex - target_t_apex) <= TOLERANCE_S and absf(air - target_air) <= TOLERANCE_S
	_label.text = "最高 %.1f/%.0f px  到顶 %.2f/%.2f s  滞空 %.2f/%.2f s  x=%.0f" % [apex, target_apex, t_apex, target_t_apex, air, target_air, dx]
	_label.add_theme_color_override("font_color", COLOR_PASS if passed else COLOR_FAIL)
