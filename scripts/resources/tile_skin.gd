extends Resource
## 地形皮肤：一套主题的瓦片 + 灰盒配色。换主题 = 换一个 .tres，不动代码。
## kind → 贴图 / 颜色的映射收在这里，关卡脚本只调 top_for() / color_for()。

@export_group("瓦片")
## 瓦片边长（像素）：瓦片平铺的对齐步长，相邻段落砖缝靠它对齐。
@export var tile_size: int = 16
## ground 材质的地表瓦片。
@export var ground_top: Texture2D
## step 材质的地表瓦片。
@export var step_top: Texture2D
## platform 材质的地表瓦片。
@export var platform_top: Texture2D
## ceiling 材质的地表瓦片。
@export var ceiling_top: Texture2D
## 地表以下的填充瓦片（所有材质共用）。
@export var fill: Texture2D

@export_group("灰盒配色")
## art_skin = false 时 ground 段的占位颜色。
@export var ground_color: Color = Color("4e5b6e")
## art_skin = false 时 step 段的占位颜色。
@export var step_color: Color = Color("6b7a8f")
## art_skin = false 时 platform 段的占位颜色。
@export var platform_color: Color = Color("8b9bb4")
## art_skin = false 时 ceiling 段的占位颜色。
@export var ceiling_color: Color = Color("2f3542")


## 指定材质的地表瓦片；未知材质回退 ground。
func top_for(kind: String) -> Texture2D:
	match kind:
		"step":
			return step_top
		"platform":
			return platform_top
		"ceiling":
			return ceiling_top
		_:
			return ground_top


## 指定材质的灰盒占位颜色；未知材质回退 ground。
func color_for(kind: String) -> Color:
	match kind:
		"step":
			return step_color
		"platform":
			return platform_color
		"ceiling":
			return ceiling_color
		_:
			return ground_color
