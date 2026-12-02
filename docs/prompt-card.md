<!-- 打印：A4 纵向 · 页边距 15 mm · 缩放到 1 页 -->

# 🎲 我的 AI 指挥卡片（《遗迹骑士》）

> 每次和 AI 说话前先扫一遍：先把话说清楚，再让 AI 动手。
> 规则依据：[宪法](../.github/copilot-instructions.md)（唯一权威来源）

## 1. 六步循环

**想清楚 → 写清楚 → 让 AI 做 → 跑起来看 → 验收与反馈 → Git 存档点**

| 步 | 一句话 | 落在哪 |
| --- | --- | --- |
| 想清楚 | 这次只解决哪一件事？成功长什么样？ | 心里 / 草稿 |
| 写清楚 | 按下面「六要素」写，缺一项就别发 | 对话 |
| 让 AI 做 | 先要计划，回「执行」才允许改文件 | 对话 |
| 跑起来看 | 通过 Godot MCP 真跑，不靠猜 | 游戏窗口 + 调试输出 |
| 验收与反馈 | 对着 GIVEN/WHEN/THEN 逐条勾，贴日志原文 | `docs/specs/` |
| Git 存档点 | 一次通过就提交一次，留好回滚点 | git（由你执行） |

## 2. 六要素（写清楚的标准）

**角色 / 目标（只一件事）/ 上下文 / 约束 / 验收标准 / 输出形式（先计划）**

- **角色**：Godot 4.5 程序员，对零基础制作人解释简短。
- **目标**：一次只做一件事，例：让跳跃高度达到 56 px（不顺手重构）。
- **上下文**：涉及哪些文件、现在是什么状态、参考哪份文档。
- **约束**：宪法 §4–§8；不改无关文件；不动 `.godot/`；不自行 commit。
- **验收标准**：GIVEN/WHEN/THEN + 容差 + 可观测证据（日志原文）。
- **输出形式**：**先计划、后动手**；计划里写明要改的文件清单。

## 3. 四个常用开头

**新功能**

```text
先不要修改文件，只输出计划：涉及哪些文件、改动点、验证方式、风险。等我回复「执行」再动手。
```

**修 Bug**

```text
修 Bug。期望：…… ；实际：…… ；证据（日志原文）：…… ；复现步骤：1) …… 2) ……
先定位原因并给最小改动方案，不要顺手改别的。
```

**调参数**

```text
只改 <文件> 中的 <参数>，A → B。其余一律不动；改完贴出改动前后的值和调试输出。
```

**问 API**

```text
use context7 查 Godot 4.5 的 <接口>；查不到就说「不确定」，禁止编造，禁止用 Godot 3 写法。
```

## 4. 每次都要追加的一句

```text
改完通过 Godot MCP 运行并读取调试输出，贴出原文；无 ERROR 再汇报。
```

## 5. 规格写法

**GIVEN 前提 → WHEN 触发（动作名）→ THEN 可观测结果**

- 动作名必须是项目里真实存在的输入动作：`move_left` / `move_right` / `move_down` / `jump` / `attack` / `block` / `pause`。
- 结果必须可观测：数值 + 容差 + 一行日志（`[模块] 事件 key=value`）。
- 反例要有：写成「【不该发生】……」的场景，才算真验收。

示例：

```text
GIVEN 角色平地静止
WHEN  按住 move_right 持续 0.1 s
THEN  velocity.x = 90 px/s（±2 %）；日志 [player] accel_to_max speed=90.0
```

## 6. 三条红线

1. **同一问题修 3 轮不好 → 回滚**（不硬刚，回到能跑的存档点）。
2. **改了无关文件 / 看不懂它改了什么 → 回滚**（看不懂就等于没通过）。
3. **对话太长、又开始出现 Godot 3 写法 → 交接摘要 + 新对话**（上下文脏了要换新）。

## 7. Godot 4 速查（本项目，完整 17 条以宪法 §6 为准）

```text
CharacterBody2D | @export / @onready | await | sig.connect(_m) | sig.emit()
instantiate() | randf_range() | TileMapLayer | Parallax2D
```

| ❌ 禁止（Godot 3） | ✅ 必须使用（Godot 4） |
| --- | --- |
| `KinematicBody2D` | `CharacterBody2D` |
| `move_and_slide(velocity, Vector2.UP)` | 设 `velocity` 后调 `move_and_slide()` |
| `export var` / `onready var` | `@export var` / `@onready var` |
| `yield(...)` | `await ...` |
| `connect("sig", self, "_m")` | `sig.connect(_m)` |
| `emit_signal("sig")` | `sig.emit()` |
| `instance()` | `instantiate()` |
| `TileMap` | `TileMapLayer` |
| `rand_range(a, b)` | `randf_range(a, b)` / `randi_range(a, b)` |
| `ParallaxBackground` | `Parallax2D` |
| `Spatial` | `Node3D` |
| `PoolStringArray` | `PackedStringArray` |

## 8. 项目常量（粘贴用）

```text
分辨率 320×180 · 瓦片 16×16 · 物理 60 Hz · 7 个输入动作 · 8 个碰撞层
目录 snake_case：scenes / scripts / assets / data / tests / docs
GDScript：全部类型标注 · @export 注释单位 · 日志 [模块] 事件 key=value
```

---

<sub>存档：一份卡片 · 一个存档点 · 一条红线也不破。</sub>
