extends Node
## C2a 运行时探针（BUG-024 / 088 / 089）：调参面板守卫、字段覆盖与保存目录。
## 用法：godot --headless --path . --scene scenes/tests/c2a_probe.tscn
## 089 先做无副作用静态判定，静态不过就不执行保存（红跑不得污染 res://data，见缺陷单 D3）。

const EXPECTED_TAGS: Array[String] = ["024", "088", "089"]
const PANEL_SCRIPT: String = "res://scripts/ui/tuning_panel.gd"
const VIEWPORT_LIMIT: float = 320.0

var _fails: int = 0
var _ran: Array[String] = []


func _ready() -> void:
	await _p_024()
	await _p_088()
	await _p_089()
	_report()


func _step(frames: int) -> void:
	for index: int in range(frames):
		await get_tree().physics_frame
		await get_tree().process_frame


func _check(tag: String, ok: bool, detail: String) -> void:
	_ran.append(tag)
	if not ok:
		_fails += 1
	print("[probe] check tag=%s ok=%s %s" % [tag, str(ok), detail])


func _make_panel(with_player: bool) -> CanvasLayer:
	var host: Node = Node.new()
	host.name = "ProbeHost"
	add_child(host)
	if with_player:
		var player: Node = load("res://scenes/player.tscn").instantiate()
		player.name = "Player"
		host.add_child(player)
	var panel: CanvasLayer = (load(PANEL_SCRIPT) as GDScript).new()
	panel.name = "TuningPanel"
	host.add_child(panel)
	return panel


func _f1_event() -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_F1
	event.physical_keycode = KEY_F1
	event.pressed = true
	return event


## BUG-024：无 Player / tuning_missing 时 _panel 恒 null，F1 不许崩。
func _p_024() -> void:
	var source: String = FileAccess.get_file_as_string(PANEL_SCRIPT)
	var use_at: int = source.find("_panel.visible = not _panel.visible")
	var guard_at: int = source.find("if _panel == null")
	var guard_ok: bool = guard_at >= 0 and use_at >= 0 and guard_at < use_at
	var panel: CanvasLayer = _make_panel(false)
	await _step(2)
	var panel_null: bool = panel.get("_panel") == null
	panel.call("_unhandled_input", _f1_event())
	await _step(1)
	_check("024", guard_ok and panel_null, "no_player=<%s> guard_at=%d use_at=%d guarded=%s" % ["null" if panel_null else "built", guard_at, use_at, str(guard_ok)])
	panel.get_parent().queue_free()
	await _step(2)


## BUG-088：14 个可调字段都要有中文名、都在排序表里，且 320x180 下不被右边缘裁掉。
func _p_088() -> void:
	var panel: CanvasLayer = _make_panel(true)
	await _step(4)
	var consts: Dictionary = (load(PANEL_SCRIPT) as GDScript).get_script_constant_map()
	var labels: Dictionary = consts.get("LABELS", {})
	var order: Array = consts.get("ORDER", [])
	var rows: Dictionary = panel.get("_rows")
	var props: Array = []
	for key: Variant in rows.keys():
		props.append(String(key))
	var missing: Array[String] = []
	var unordered: Array[String] = []
	for prop_name: String in props:
		if not labels.has(prop_name):
			missing.append(prop_name)
		if not order.has(prop_name):
			unordered.append(prop_name)
	if props.is_empty():
		_check("088", false, "panel_not_built rows=0")
		panel.get_parent().queue_free()
		return
	var panel_node: PanelContainer = panel.get("_panel") as PanelContainer
	panel_node.visible = true
	panel_node.reset_size()
	await _step(4)
	var viewport_width: float = get_viewport().get_visible_rect().size.x
	var limit: float = minf(VIEWPORT_LIMIT, viewport_width)
	var clipped: Array[String] = []
	var worst_right: float = 0.0
	for prop_name: String in props:
		var entry: Dictionary = rows[prop_name]
		var value_label: Label = entry["value"] as Label
		var right: float = value_label.get_global_rect().end.x
		worst_right = maxf(worst_right, right)
		if right > limit:
			clipped.append(prop_name)
	worst_right = maxf(worst_right, panel_node.get_global_rect().end.x)
	var ok: bool = missing.is_empty() and unordered.is_empty() and clipped.is_empty() and worst_right <= limit
	_check("088", ok, "rows=%d missing=%s unordered=%s clipped=%s worst_right=%.1f limit=%.1f viewport=%.1f" % [props.size(), str(missing), str(unordered), str(clipped), worst_right, limit, viewport_width])
	panel.get_parent().queue_free()
	await _step(2)


## BUG-089：保存只能落 user://，不许往仓库 data/ 写时间戳快照。
func _p_089() -> void:
	var source: String = FileAccess.get_file_as_string(PANEL_SCRIPT)
	var static_ok: bool = source.contains("user://tuning") and not source.contains("\"res://data\" if OS.has_feature")
	if not static_ok:
		## 红跑不执行保存，避免在 res://data 留下快照（缺陷单 D3）。
		_check("089", false, "static_ok=false save_skipped=true static_reason=res_data_editor_branch_or_missing_user_tuning")
		return
	var before: Array = DirAccess.get_files_at("res://data")
	var panel: CanvasLayer = _make_panel(true)
	await _step(4)
	panel.call("_on_save_pressed")
	await _step(1)
	var saved: String = String(panel.get("_last_save_path"))
	var after: Array = DirAccess.get_files_at("res://data")
	var delta: int = after.size() - before.size()
	var exists: bool = saved != "" and FileAccess.file_exists(saved)
	var loadable: bool = exists and load(saved) != null
	var user_ok: bool = saved.begins_with("user://tuning/")
	var ok: bool = user_ok and exists and delta == 0 and loadable
	_check("089", ok, "static_ok=true saved=%s exists=%s res_data_delta=%d loadable=%s" % [saved if saved != "" else "<missing>", str(exists), delta, str(loadable)])
	if exists:
		DirAccess.remove_absolute(saved)
	panel.get_parent().queue_free()
	await _step(2)


func _report() -> void:
	for tag: String in EXPECTED_TAGS:
		if not _ran.has(tag):
			_fails += 1
			print("[probe] not_run tag=%s" % tag)
	print("[probe] summary fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
