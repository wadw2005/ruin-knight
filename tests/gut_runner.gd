extends Node
## M3-PREP A：GUT headless runner。
## 先 connect end_run 再启动 test_scripts，退出码由 pass/fail 计数决定（fail>0 或 0 用例 → 1）。

const GUT_SCRIPT_PATH: String = "res://addons/gut/gut.gd"
const TEST_DIR: String = "res://tests/gut"

var _gut: Node = null

func _ready() -> void:
	if not ResourceLoader.exists(GUT_SCRIPT_PATH):
		push_error("[gut] missing addons/gut at %s; vendor it before running" % GUT_SCRIPT_PATH)
		get_tree().quit(1)
		return
	var gut_script: Script = load(GUT_SCRIPT_PATH) as Script
	if gut_script == null:
		push_error("[gut] failed to load %s" % GUT_SCRIPT_PATH)
		get_tree().quit(1)
		return
	_gut = gut_script.new() as Node
	if _gut == null:
		push_error("[gut] failed to instantiate %s" % GUT_SCRIPT_PATH)
		get_tree().quit(1)
		return
	add_child(_gut)
	var end_signal: Signal = _gut.get("end_run")
	end_signal.connect(Callable(self, "_on_gut_end_run"))
	_gut.call("add_directory", TEST_DIR)
	_gut.call("test_scripts")

func _on_gut_end_run() -> void:
	var pass_count: int = int(_gut.call("get_pass_count"))
	var fail_count: int = int(_gut.call("get_fail_count"))
	print("[gut] pass=%d fail=%d" % [pass_count, fail_count])
	if fail_count > 0 or pass_count == 0:
		get_tree().quit(1)
		return
	get_tree().quit(0)
