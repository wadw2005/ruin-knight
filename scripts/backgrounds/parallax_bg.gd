extends Node2D
## RK-020 背景接入点：在关卡场景里挂本节点即可获得三层视差背景。
## 用法：在关卡 .tscn 里实例化 res://scenes/backgrounds/parallax_bg.tscn，改 scene_key。
## 三层固定 far/mid/near，滚动比 0.2/0.5/0.8（style-bible §1.13 / §3.7），不随关卡变化。
## 每层 320x180 可平铺：Parallax2D.repeat_size=(320,0) 负责横向无限循环，
## 因此 3200 px 的长关卡也只需要每层一张图，不要按关卡宽度平铺多份。
## 注意：关卡不要在自己脚下画整屏不透明背景（z_index 会盖住本节点），见 docs/background_integration.md。

const W: int = 320
const H: int = 180

## 层名与滚动比：数值来自 style-bible §1.13 / §3.7，改这里等于改美术规范
const LAYERS: Array[String] = ["far", "mid", "near"]
const SCROLL: Dictionary = {"far": 0.2, "mid": 0.5, "near": 0.8}
## 横向重复份数：320 px 视口 + 320 px 层，3 份足以覆盖最大滚动偏移
const REPEAT_TIMES: int = 3

## 场景键 -> 背景图目录与文件名前缀（assets/backgrounds/<dir>/<prefix>_<layer>_320x180.png）
const SETS: Dictionary = {
	"l1_temple": {"dir": "l1_temple", "prefix": "bg_l1"},
	"l2_ruin": {"dir": "l2_ruin", "prefix": "bg_l2"},
	"boss": {"dir": "boss", "prefix": "bg_boss"},
}

## 选哪一套背景：l1_temple / l2_ruin / boss
@export_enum("l1_temple", "l2_ruin", "boss") var scene_key: String = "l1_temple"
## 关掉后本节点不建任何层（调试关卡用）
@export var enabled: bool = true


func _ready() -> void:
	if not enabled:
		visible = false
		return
	if not SETS.has(scene_key):
		push_error("[bg] unknown scene_key=%s" % scene_key)
		return
	var cfg: Dictionary = SETS[scene_key]
	var ok_count: int = 0
	for layer in LAYERS:
		var path: String = "res://assets/backgrounds/%s/%s_%s_%dx%d.png" % [
			cfg["dir"], cfg["prefix"], layer, W, H]
		var tex: Texture2D = _texture(path)
		if tex == null:
			push_error("[bg] texture_missing path=%s" % path)
			continue
		var p: Parallax2D = Parallax2D.new()
		p.name = "Bg%s" % layer.capitalize()
		p.scroll_scale = Vector2(float(SCROLL[layer]), 1.0)
		p.repeat_size = Vector2(float(W), 0.0)
		p.repeat_times = REPEAT_TIMES
		var art: Sprite2D = Sprite2D.new()
		art.name = "Art"
		art.texture = tex
		art.centered = false
		p.add_child(art)
		add_child(p)
		ok_count += 1
		print("[bg] layer=%s scroll=%.2f size=%dx%d texture=ok" % [
			layer, float(SCROLL[layer]), tex.get_width(), tex.get_height()])
	# z_index 写在父节点上，子层随父节点同层（z_as_relative 默认 true）
	z_index = -10
	print("[bg] ready scene_key=%s layers=%d" % [scene_key, ok_count])


## 取层节点（验收脚本/工具用）：layer = far / mid / near
func layer_node(layer: String) -> Parallax2D:
	var node: Node = get_node_or_null("Bg%s" % layer.capitalize())
	if node is Parallax2D:
		return node as Parallax2D
	return null


## 先走资源加载（.import/.ctex 存在时），否则直接读 PNG（新入库、尚未导入时）
func _texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Texture2D = load(path) as Texture2D
		if res != null:
			return res
	var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return null
	return ImageTexture.create_from_image(img)
