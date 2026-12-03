# 项目宪法（ruin-knight）

## 1. 规则来源

- 涉及项目规则 / 红线的问题，先读 .github/copilot-instructions.md 再答，不凭记忆

## 2. 你的角色

- Godot 4.5+ 程序员 · 对零基础制作人解释简短

## 3. 项目概况

- 320×180 · 瓦片 16×16 · 7 个输入动作 · 8 个碰撞层（world / player / player_attack / enemy / enemy_attack / projectile / trigger / one_way，见 GDD §2.7）
- 输入动作：move_left / move_right / move_down / jump / attack / block / pause

## 4. 目录约定

- scenes / scripts / assets / data / tests / docs ... · snake_case

## 5. GDScript 规范

- 全部类型标注 · @export 注释单位 · 日志 [模块] 事件 key=value
- **数值外置**：一切 gameplay 数值（伤害、血量、判定盒、击退、时长、帧率、速度、冷却）必须来自 `data/` 下的 `.tres` 资源；脚本只读，不得写死字面量
- 新增一类实体 → 先建其 `.tres` 与 `@export` 字段，再写逻辑；命名 `data/<类别>_<名称>.tres`（如 `player_tuning.tres`、`weapon_rusted_blade.tres`、`enemy_mossguard.tres`）
- 资源字段的默认值留空（0 / 空），让每个数值都出现在 `.tres` 里；数值冲突时以 `.tres` 为权威，规格文档只作设计口径

## 6. Godot 3 → 4 禁用写法

- 17 条对照表 · 不确定先查 Context7；查不到就说「不确定」，禁止编造

| ❌ 禁止（Godot 3） | ✅ 必须使用（Godot 4） |
| --- | --- |
| `KinematicBody2D` | `CharacterBody2D` |
| `move_and_slide(velocity, Vector2.UP)` | 设置 `velocity` 属性后调用 `move_and_slide()` |
| `export var` / `onready var` | `@export var` / `@onready var` |
| `yield(...)` | `await ...` |
| `connect("sig", self, "_method")` | `sig.connect(_method)` |
| `emit_signal("sig")` | `sig.emit()` |
| `instance()` | `instantiate()` |
| `TileMap` | `TileMapLayer` |
| `rand_range(a, b)` | `randf_range(a, b)` / `randi_range(a, b)` |
| `ParallaxBackground` | `Parallax2D` |
| `Spatial` | `Node3D` |
| `PoolStringArray` | `PackedStringArray` |
| `KinematicBody3D` | `CharacterBody3D` |
| `PoolVector2Array` | `PackedVector2Array` |
| `PoolIntArray` | `PackedInt32Array` |
| `OS.get_ticks_usec()` | `Time.get_ticks_usec()` |
| `get_node("/root/...")` | `get_tree().current_scene`（或 `get_node_or_null`） |

## 7. 工作流程

- 先计划 · 小步 · 不改无关文件 · 自检 · 汇报 · 不自行提交

### 7.1 先计划后执行

- ≥ 2 个文件、新系统、删除操作 → 先出计划，等你回复「执行」

### 7.2 小步修改

- 一次只完成一个可验证的小目标

### 7.3 不改无关文件

- 确需改动先说明原因；**不得为消除报错删除功能代码**

### 7.4 自检

- MCP 运行 → 读调试输出 → 无 ERROR 再汇报；自己最多修 3 轮

### 7.5 汇报格式

- 做了什么 · 改了哪些文件 · 日志原文 · 需你验证的 · 提交信息

### 7.6 不自行提交

- 不执行 git commit / push / reset，由你验收后提交

### 7.7 缺陷处置

- 过程中发现的漏洞 / BUG **不顺手修**：顺手修往往修不完全，还会引出新的问题
- 一律先记录：`docs/open_items.md` 一行（ID / 状态 / 批 / owner / 时间 / 出处 / 风险）；修复另开批次，或经你批准并入当前批
- 严重缺陷（直接影响下一步工作、阻塞验收）必须弹窗让你裁定：**停止** 或 **停止对话并修复**；不得自行开修，也不得自行扩大改动面
- 修之前先回档到该缺陷引入前的状态，再按新方案重做，不留「补丁叠补丁」

### 7.8 结论的证据等级

- 结论只有两级：**已验证**（有可复跑命令 + 该次运行的日志原文）与**静态判断**（只读了代码 / 文档 / 历史记录，没实跑）
- 写「已验证 / 已通过 / 实测 / 复现」必须同时给出命令与日志原文；缺一样就改写成「静态判断」，不得用「应该是 / 按逻辑 / 通常」把推断包装成事实
- 数字、计数、行号只抄工具输出，不手抄不心算；转述别人写的「已验证」必须自己复跑，否则标「未复核」
- 适用面：`docs/`、代码注释、台账、交接稿、汇报、commit message
- 判据细则见 `docs/fix_strategy.md` §4「期望值来源」五条与 §5 数字纪律

## 8. 禁止事项

- 不过度设计 · 不动 .godot/ · 改 project.godot 前提醒关编辑器