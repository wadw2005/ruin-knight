# 案例：BUG-100 —— 共享词汇新增一个值，修复策略为什么没拦住

> **用途**：交给「写修复策略」的对话，作为 `docs/fix_strategy.md` 修订的输入。
> **纪律**：全文只写实测事实；每条断言带命令或工具输出原文。没有实测依据的推论不进第 1–3 节。
> **落地状态**：2026-11-17 已按本方案拆字段修完（`level_segment.hole` + 两建造器统一 + P4 六项断言），实测与三类断言见档案 §3.13；本文保留为「为什么这么拆」的记录。
> **性质（2026-11-29 标注）**：案例记录（2026-11-17），结论已并入 `docs/fix_strategy.md` §11；正文是当时的分析，不回溯修改，状态以 `docs/bugs.md` §2 为准。

> **一句话结论**：现有策略管的是「每条 BUG 有没有三类断言」，不管「每个**共享值**有几个消费者、每个消费者的预期行为是什么」——BUG-100 正好落在这个空档。

---

## 1. 事实（可复跑；下表代码行号为 2026-11-17 修复前版本，修复后已偏移）

`level_segment.kind` 是所有关卡共用的枚举。B 组给它新增第 5 个值 `"pit"`，两个建造器对它的实现**方向相反**：

| 消费者 | 对 `kind` 为 `"pit"` 的行为 | 代码位置 |
|---|---|---|
| `test_room.gd` | 只画深色竖井、**不建碰撞**（真洞），玩家越过 `fall_limit` 后重生 | `scripts/levels/test_room.gd:30` |
| `graybox_level.gd` | **无条件**建 `StaticBody2D` + `CollisionShape2D`（实心块），完全不看 kind | `scripts/levels/graybox_level.gd:176-193` |
| 同上（换皮路径） | `_skin_top_texture("pit")` 落入默认分支，返回 `SKIN_CEILING` | `scripts/levels/graybox_level.gd:238-239` |

实测探针（在真实 L1 场景上只调用一次 `_add_segment`，不构造假场景；临时探针文件已删，源码见第 7 节）：

```
[level] ready id=l1 width=3200 segments=13 checkpoints=2 art_skin=on
[probe] static_body delta=1 collision_shape delta=1
[probe] pit_body pos=(1624.0, 164.0) layer=1 children=2
[probe] skin_top_pit_is_ceiling=true
```

含义：只要有人往任何一个 graybox 关卡写一个 `kind = "pit"` 段，就得到一个 `layer=1` 的实心碰撞块——**精确复刻 BUG-085 的症状**（坑是实心的，重生分支不可达），而 `test_room` 里同样的数据是洞。

同一原因的第二面：`debug_pit` 与 `debug_backdrop` 被标成 `## @required`（每个 layout 都必须填），但全仓只有 `scripts/levels/test_room.gd:58` 与 `scripts/levels/test_room.gd:92` 读它们，于是 `data/levels/l1_layout.tres` 的 184–185 行必须写两个永远不会被渲染的颜色。

## 2. 引入点：S2 的一个「顺手」条目

计划稿 `docs/fix_plan_b_group.md` 的原文：

| 位置 | 原文要点 |
|---|---|
| `:112`（S2 字段映射） | `kind` 默认值不改；备注写「枚举扩为 ground/step/platform/ceiling/pit」——即新增一个共享值 |
| `:124-125`（S2 字段映射） | `debug_pit` 与 `debug_backdrop` 新增，默认 `Color(0,0,0,0)`，标 `## @required` |
| `:139-140`（S3 数据落盘） | L1 补 6 色，备注直写「L1 无 pit 段，只为满足必填」 |
| `:151`（S6） | `test_room` 的 pit 段改为 `Rect2(160,148,48,152)`：无碰撞、`z_index=-1` |
| `:251-259`（S8 复验） | 7 条：8 项门禁 / DOC / 19 场景 / golden / L1 实机 4 图 / test_room 掉坑 / F1 面板 |

即：**S2 在同一张表里做了两件事**——给共享枚举加一个值（`:112`）、给字段加全局必填（`:124-125`）；而唯一实现该值语义的地方是 S6 的 `test_room`。S2 的改动清单口径是「这 10 个资源脚本」，`graybox_level.gd` 只被要求同步两个调用点（`_config_ok` 与 `_check_prop_data`），没有任何一条要求它处理新值。

## 3. 技术根因

1. **枚举只是编辑器提示**：`@export_enum` 在 GDScript 里生成下拉框，运行时任意 String 合法，且没有 match 穷尽检查。少一个分支不会报错。
2. **新值是第一个「语义非实心」的值**：过去 4 个 kind（ground、step、platform、ceiling）全是实心，所以「不判断 kind」曾经是**正确实现**。加第 5 个值时这个隐含前提失效，但失效点不在被改动的文件里。
3. **「必填」被当成全局策略**：为了让 `test_room` 删掉写死的颜色常量，两个新色被标 `@required`；而 `@required` 是「所有 layout」级别的，于是 L1 被迫携带死数据。门禁为了整齐，反过来生产了噪声。
4. **计划的自检轴里没有「共享值」**：四类轴是「资源脚本 / 数据 / 测试 / 文档」，没有「这个值有几个消费者」这一轴。

## 4. 为什么现有策略没拦住（逐条）

| 条款 | 失效原因 |
|---|---|
| H1 三类断言（正向 / 反向 / 引用） | 断言**按 BUG 条**写，不按**字段或枚举值**写。BUG-017 的断言是「缺色会报」，BUG-019 与 BUG-085 的断言是「test_room 的坑能掉下去」；没有任何一条 BUG 认领「`"pit"` 在两个建造器里语义一致」，于是没人给它写反向用例 |
| 步4：改后 `git grep` 旧串 | 对**新增值**天然失效（没有旧串可查）。S2 之后跑 `git grep` 搜 pit，只会命中枚举声明那一行——graybox 里根本没有这个字符串，它缺的是判断分支。**grep 只能证明存在，不能证明不存在** |
| §4 三条防自欺 | 防的是「门禁静默放过」，前提是问题落在门禁扫描的字段集合内。本条落在判据语义之外：判据 B 只核「键存在，写 0 算填」 |
| 判据 A / B 的定义 | 判据 A 看默认值是否为空（`kind` 默认 `"ground"` 已列入白名单哨兵），判据 B 看必填键是否存在。两者都不看「值的行为」 |
| `--self-test` 6 例（B-2a 补；BUG-101 加 S6 后为 7 例） | 全打在「字段缺失 / 悬空 script / 空目录 / 非空默认」四类，没有一例是「字段齐全但语义分叉」 |
| S8 复验 7 条 | 全是「跑现有场景不崩 + golden 不变」。graybox 场景里没有 pit 段，`test_room` 里 pit 是对的，19 场景因此全绿——**绿得没有信息量**，因为没有任何输入同时到达两个建造器 |
| 运行时探针（B-2b 补） | P1 灯 / P2 test_room 坑 / P3 sprite_frames parity，三个都只在单一消费者上取证 |
| 上一轮 12 条派生的对照表 | 12 条全是「改了引用没跟」的形态，没有「新增共享值只改一个消费者」的模板，因此这次没有对应措施 |

**一句话根因**：断言粒度是「一条 BUG 一组断言」，风险粒度是「**一个共享值 × N 个消费者**」。两者不是同一张网格，后者没有归属人。

## 5. 建议写进 `fix_strategy` 的条款（可直接抄）

| 编号 | 条款（建议措辞） | 最小可执行形态 |
|---|---|---|
| R1 | **新增共享值必须登记消费者清单**：任何给 `@export_enum`、共享资源字段、全局常量表**增加新值或新字段**的改动，计划里先列「值 / 消费者文件与函数 / 该消费者对这个值的预期行为」，清单不全不许动手 | 计划模板加一节「共享值登记表」三列；S2 类步骤的验收含「登记表已写且每个消费者都有处理决定」 |
| R2 | **值级三类断言**：H1 的断言粒度补一档——新增共享值要有「A 消费者 = 洞，B 消费者 = 洞或显式报错」的正向各一条，外加「把这个值塞进另一个消费者会怎样」的反向一条 | 反向用例默认形态：对另一建造器注入该值，断言碰撞体增量为 0，或断言报错文本命中 |
| R3 | **grep 的三类失效必须显式声明**：新增值、不存在的分支、否定断言，grep 都证不了 | 步4 从「`git grep` 旧串」升级为「旧串 + 新值消费者 + 显式说明哪些分支不存在」 |
| R4 | **`@required` 按消费者粒度**：一个字段若要求所有实例必填，必须能回答「每个实例都会用它吗」；跨建造器的字段改用特性开关（例如 `supports_pit`），不用全局必填 | 加字段前写一句「谁读它」，写不出就不加 `## @required` |
| R5 | **复验加「交叉输入」位**：S8 类复验除跑现有场景，必须有固定一条「把新数据放进另一个消费者」的行为位 | 复验清单固定末尾一条：新值 × 另一消费者，红/绿都要贴输出 |
| R6 | **判据必须自述盲区**：每条门禁在 `docs/bugs.md` §9 登记寿命时同时写「我不覆盖什么」 | 例如判据 B 登记「只核键存在，不核值语义」 |
| R7 | **派生根因表补一类**：`docs/derived_bugs.md` §6 增加「⑧ 新增共享词汇只改一个消费者」，并给检索词 | 下次复查照表逐类扫，检索词 = 枚举值与字段名 |

## 6. 工具化落点（可选，成本递增）

1. **判据 C（静态，成本低）**：要求每个 `@export_enum` 的 match 必须有显式默认分支且分支内 `push_error`。撰写时（2026-11-17）`graybox_level.gd` 的默认分支是静默回落，正好不合格；BUG-100 修完后该 match 改为 `push_warning` + 回退 `ground`，仍不是 `push_error`，判据 C 的提案本身仍有效。GDScript 静态解析 match 有难度，但「默认分支存在且为报错」可用正则判定。
2. **运行时 P4（行为，证据最硬）**：在 `tests/data_contract_runtime_test.gd` 增加一条——对 L1 建造器调 `_add_segment` 注入 pit，断言碰撞体增量为 0；反向把 graybox 的 pit 处理删掉，该断言必须红。场景 `scenes/tests/data_contract_runtime_test.tscn` 已入库，加一条代价很小。
3. **必填粒度（数据层）**：`scripts/resources/level_layout.gd` 加 `supports_pit` 布尔，`missing_debug_colors()` 仅在其为真时要求 `debug_pit`；L1 因此不必写死颜色。
4. **最小修（不动策略也能做）**：`graybox_level._add_segment` 对 `"pit"` 直接报错并返回，把静默错误变成显式错误，成本约 3 行。

## 7. 复现步骤

探针源码（存成 `res://` 下任意 `.gd`，用 `godot_run_headless --script` 跑；本文用过的临时文件已删）：

```gdscript
extends SceneTree

func _initialize() -> void:
	var level: Node = load("res://scenes/levels/l1_graybox.tscn").instantiate()
	root.add_child(level)
	await process_frame
	await process_frame
	var before_body: int = _count(level, "body")
	var before_shape: int = _count(level, "shape")
	var before_children: int = level.get_child_count()
	level.call("_add_segment", Vector2(1600.0, 148.0), Vector2(48.0, 32.0), "pit")
	await process_frame
	print("[probe] static_body delta=%d collision_shape delta=%d" % [_count(level, "body") - before_body, _count(level, "shape") - before_shape])
	for index: int in range(before_children, level.get_child_count()):
		var node: Node = level.get_child(index)
		if node is StaticBody2D:
			print("[probe] pit_body pos=%s layer=%d children=%d" % [str(node.position), node.collision_layer, node.get_child_count()])
	print("[probe] skin_top_pit_is_ceiling=%s" % str(level.call("_skin_top_texture", "pit") == level.get("SKIN_CEILING")))
	quit(0)

func _count(node: Node, kind: String) -> int:
	var total: int = 0
	for child: Node in node.get_children():
		if kind == "body" and child is StaticBody2D:
			total += 1
		elif kind == "shape" and child is CollisionShape2D:
			total += 1
		total += _count(child, kind)
	return total
```

撰写时（2026-11-17）的实现下期望输出：碰撞体增量均为 1，换皮判定为 true。BUG-100 修好之后期望：增量为 0（或报错命中），且不再询问换皮结果。

静态侧复核：`py -3.12 tools/check_data_contract.py` 只输出「判据 A 默认值 10 个资源脚本 / 85 个 @export，豁免 5 条」与「判据 B 必填 19 个 .tres / 106 个资源块，核 106 个」，对本文的问题**完全无感**——这就是「门禁全绿不等于语义正确」的实证。（2026-11-17 出具时 `@export` 为 84；2026-11-28 全仓审计实测 85。）

## 8. 反例边界（避免过度反应）

- **不是禁止新增枚举值**：B 组给枚举加 `"pit"` 本身是对的（`test_room` 需要数据化）。要求的是「加值时登记消费者」。
- **不是要求所有字段都按消费者必填**：同构字段（例如 4 个地形色）全局必填是合理的；本条的靶子是「只有一个消费者」的字段。
- **不是否定 grep**：grep 对「改名 / 删参数 / 移目录 / 改默认值」仍然有效（上一轮 12 条派生它都抓到了），失效的只是「新增值」与「不存在的分支」。
- **不算运行时回归**：BUG-100 至今没有触发过崩溃或场景失败（graybox 关卡里没人写 pit 段），它是**潜伏**的数据契约缺陷，台账按 P3 定级。

## 9. 关联登记

- 台账：BUG-100 组 B，已修 `00f5d8d`（2026-11-17），见 `docs/bugs.md` §2.2；不再属 F 批范围。
- 派生总账：`docs/derived_bugs.md` §5e；根因归类在「判据只覆盖一部分」类。
- 计划稿原文：`docs/fix_plan_b_group.md` 的 `:112`、`:124-125`、`:139-140`、`:151`、`:251-259`。
- B 组修复记录：`docs/history/bugs-archive-2026-11-16.md` §3.11。
---

## 附录：§11.3 登记表落地实例（BUG-100）

> 这是 `docs/fix_strategy.md` §11.3 要求的那张表的人工形态（每个消费者 decision 非空）；机器形态 `shared_contracts.json` + `check_shared_contracts.py` 归对话 7，不在本批。

| 值 / 字段 | 消费者（`文件:函数`） | 决定与行为 | 验法 |
|---|---|---|---|
| `level_segment.hole`（新字段） | `scripts/levels/graybox_level.gd:_add_segment` | `handles`：`hole=true` 只画 `_hole_visual` 后 return，不建 `StaticBody2D`、不换皮 | `P4_hole_is_hole`、`P4_hole_no_shape`、`P4_hole_no_skin` |
| 同上 | `scripts/levels/graybox_level.gd:_segment_visual` | `irrelevant`：洞在 `_add_segment` 首行就 return，到不了这里 | `P4_hole_visual`（洞的颜色来自 `_hole_visual`，不是这里） |
| 同上 | `scripts/levels/graybox_level.gd:_skin_top_texture` | `irrelevant`：同上，`hole` 段不换皮；4 个 kind 之外的未知 kind 改为 `push_warning` 后回退 ceiling（不再静默） | `P4_hole_no_skin`（`hole_skin=0`） |
| 同上 | `scripts/levels/test_room.gd:_build_segments` | `handles`：`segment.hole` → `_build_pit`（Polygon2D、`z_index=-1`、无碰撞） | `P2_pit_is_hole`、`P2_respawn` |
| 同上 | `tests/data_contract_runtime_test.gd:_probe_test_room_pit` | `handles`：定位坑段改读 `hole`（不再猜 `kind`） | `P2_layout` |
| 同上 | `tools/level_data_check.gd`（dump） | `irrelevant`：只打印 `seg.kind`，不认 `hole` | 无（已登记为缺口 `G-09`，等下批动 dump 时补） |
| `level_layout.debug_pit`（改条件必填） | `scripts/resources/level_layout.gd:missing_debug_colors` | `handles`：布局含 `hole` 段才要求该色；不含则跳过（L1 已删死色） | `P4_base_solid`（L1 副本不含坑时不报缺色） |
| 同上 | `scripts/resources/level_layout.gd:debug_color_for_hole` | `handles`：洞色唯一取值入口 | `P4_hole_visual` |
| 同上 | `scripts/levels/graybox_level.gd:_hole_visual` | `handles`：读 `debug_color_for_hole()` | `P4_hole_visual` |
| 同上 | `scripts/levels/test_room.gd:_build_pit` | `handles`：同上 | `P2_pit_is_hole` |
| 同上 | `data/levels/l1_layout.tres` | `irrelevant`：L1 无 `hole` 段，故不写该色（B 组为过门禁写的死色已删） | 无（数据侧由 `missing_debug_colors` 的条件必填保证） |
| `level_segment.kind`（值集合回到 4 值） | `scripts/resources/level_layout.gd:debug_color_for` | `handles` 4 值；未知 kind → 告警一次并回退 ground（`pit` 分支已删） | `P4_solid_visual` |
| 同上 | `scripts/levels/graybox_level.gd:_skin_top_texture` | `handles` 4 值；未知 kind → `push_warning` + 回退 ceiling（旧行为是静默） | `P4_hole_no_skin`（洞不进换皮） |
| 同上 | `scripts/levels/test_room.gd:_build_block` | `handles`：按 kind 取灰盒色 | `P2_respawn` 的落点像素 |
