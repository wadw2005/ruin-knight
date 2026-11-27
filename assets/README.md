# assets/ 素材目录说明

> 上级依据：[`docs/style-bible.md`](../docs/style-bible.md) v0.5（像素规则）、[`docs/GDD.md`](../docs/GDD.md) v1.4（玩法数值）。
> 本文件只说明「东西放哪、叫什么」，**像素规则一律以 style-bible 为准**。

## 1. 目录与内容

| 目录 | 放什么 | 命名示例 |
| --- | --- | --- |
| `sprites/player/` | 玩家身体动画条带（32×32 画布，身体 16×24） | `player_run_sheet_6f_32x32.png` |
| `sprites/enemies/mossguard/` | 苔甲卫（32×32 画布，身体 24×24） | `mossguard_sweep_sheet_2f_32x32.png` |
| `sprites/enemies/weeping_idol/` | 泣石像（32×32 画布，身体 16×20） | `weeping_idol_charge_sheet_4f_32x32.png` |
| `sprites/enemies/moss_crow/` | 苔鸦（32×32 画布，身体 16×12） | `moss_crow_dive_sheet_2f_32x32.png` |
| `sprites/enemies/boss/` | Boss 身体动画条带（64×64 画布，身体 48×64） | `boss_phase_shift_sheet_8f_64x64.png` |
| `sprites/fx/` | 刀光、落点虚影、弹丸、落石、命中火花（独立精灵） | `fx_hit_spark_sheet_4f_16x16.png` |
| `sprites/weapon/` | 独立武器/锤头/剑刃，**不并入身体帧** | `weapon_mossguard_hammer_sheet_3f_56x32.png` |
| `sprites/props/` | 非 16×16 的场景物件（**前缀必须 `props_`**）：检查点柱 16×40、SAVE 标记 8×16、石碑 12×28、终点门 32×64、石柱 24×64、碎石平台 48×8、回血泉 24×24、崩塌石台 16×8 | `props_checkpoint_pillar_light_sheet_3f_16x40.png` |
| `tiles/temple/` | L1 神殿瓦片（16×16、无描边、顶行 1 px 高光） | `temple_wall_moss_a_16x16.png` |
| `backgrounds/l1_temple/` | L1 三层视差背景，每层 320×180 可平铺（0.2/0.5/0.8） | `bg_l1_far_320x180.png` |
| `backgrounds/l2_ruin/` | L2 三层视差背景 | `bg_l2_mid_320x180.png` |
| `backgrounds/boss/` | Boss 场地三层视差背景 | `bg_boss_near_320x180.png` |
| `ui/` | 血条 60×4 / 200×5、8×8 字模、菜单框、图标 | `ui_heart_full_8x8.png` |
| `fonts/` | 像素字体文件与授权说明（来源登记到 `docs/credits.md`） | `ui_font_8x8.png` |
| `audio/sfx/` | 18 条音效（GDD §9.3） | `sfx_parry_success.ogg` |
| `audio/music/` | 4 首 BGM（GDD §9.4） | `bgm_l1_temple.ogg` |

## 2. 命名公式（style-bible §7.2）

```text
动画条带  {subject}_{state}_sheet_{帧数}f_{帧宽}x{帧高}.png
单帧/静物 {subject}_{variant}_{宽}x{高}.png
瓦片      {区域}_{材质}_{变体}_{宽}x{高}.png
特效条带  fx_{效果}_sheet_{帧数}f_{宽}x{高}.png
武器条带  weapon_{subject}_{state}_sheet_{帧数}f_{宽}x{高}.png
```

硬规则：全小写 ASCII snake_case；文件名必须带 `_{w}x{h}`；条带必须带 `_sheet_{n}f_`；禁止空格、中文、大写、版本号、日期、作者、`final`、`v2`、`copy`；朝左不另画（运行时 `flip_h`）。

## 3. 尺寸与锚点速查（style-bible §1.2）

| 对象 | 帧画布 | 身体可见框 | `Sprite2D offset.y` |
| --- | --- | --- | --- |
| 玩家 | 32×32 | 16×24 | -16 |
| 苔甲卫 | 32×32 | 24×24 | -16 |
| 泣石像 | 32×32 | 16×20 | -16 |
| 苔鸦 | 32×32 | 16×12 | 0（帧中心） |
| Boss | 64×64 | 48×64 | -32 |

固定小件：弹丸 6×6、Boss 落石 12×12、落点虚影 16/48/26 px、玩家血条 60×4、Boss 血条 200×5、石柱 24×64、碎石平台 48×8、检查点柱 16×40、SAVE 标记 8×16、石碑 12×28、终点门 32×64、回血泉 24×24、崩塌石台 16×8、尖刺 16×16。

`sprites/props/` 的物件不走 `offset.y`：一律 `centered = false`，节点 `position` 就是物件左上角、帧底行贴地（style-bible §1.3）。

已交付的场景道具与 FX（RK-059，全程序化 0 gen；1 px `#181425` 闭合描边，尖刺按 §4.10 无描边）：

| 文件 | 尺寸 | 说明 |
| --- | --- | --- |
| `props/props_checkpoint_pillar_light_sheet_3f_16x40.png` | 48×40（3 帧 16×40） | 检查点柱：灭 / 亮一档 / 亮两档，亮起 3f@10fps = 0.30s |
| `props/props_save_marker_8x16.png` | 8×16 | SAVE 标记（存档点标识） |
| `props/props_stele_12x28.png` | 12×28 | 石碑（教学提示，实体障碍） |
| `props/props_gate_closed_32x64.png` | 32×64 | 终点门·关 |
| `props/props_gate_open_32x64.png` | 32×64 | 终点门·开（暖光锥 + 地面光斑） |
| `props/props_boss_pillar_24x64.png` | 24×64 | Boss 场地石柱（左右各一） |
| `props/props_rubble_platform_48x8.png` | 48×8 | Boss 阶段二碎石平台 |
| `props/props_heal_fountain_24x24.png` | 24×24 | 回血泉（一次性回满） |
| `props/props_slab_crumble_sheet_3f_16x8.png` | 48×8（3 帧 16×8） | L2 崩塌石台：完整 → 开裂 → 已断（0.60s 塌，位移归代码） |
| `../tiles/temple/temple_spikes_16x16.png` | 16×16 | L2 尖刺坑瓦片（184 px，无描边） |
| `fx/fx_telegraph_mark_48x48.png` | 48×48 | Boss 跃击落点虚影 |
| `fx/fx_telegraph_mark_24x24.png` | 24×24 | 碎冠投掷落点虚影 |
| `fx/fx_shockwave_16x10.png` | 16×10 | 践踏双向震波 |
| `fx/fx_stomp_crack_48x8.png` | 48×8 | 践踏地面裂纹 |
| `fx/fx_crown_shard_8x8.png` | 8×8 | 碎冠投掷碎片 |

## 4. 导入设置（style-bible §1.9）

- 格式：PNG RGBA；素材 alpha 只有 0/255。
- Filter=**Nearest**、Mipmaps=**Off**、Compress=**Lossless**；`.import` 与 PNG 成对提交。
- 全屏 320×180、4× 整数放大；位置按整数 `round()`。

## 5. 色板与入库检查

- 唯一色板：`docs/palette/endesga-32.hex`（Endesga 32）；禁纯黑，描边 `#181425`。
- 入库前跑 style-bible 附录 A「单张图 12 问」，12 个「是」才允许入库；机器可判项与命名一律用脚本，不要手抄 PowerShell 片段：

  ```bash
  py -3.12 tools/check_appendix_a.py --quiet   # 附录 A 十二问（人工项读 tools/human_signoff.txt）
  py -3.12 tools/check_asset_names.py          # 命名 / 条带帧宽 / 尺寸后缀 / 前缀（扫全部 assets/）
  py -3.12 tools/run_checks.py                 # 提交前全量，exit 0 才可提交（CI 的 runtime_probes 无 Godot 时会 SKIP，见 docs/bugs.md 的 BUG-102）
  ```

  退出码 `0` 通过、`1` 不合规、`2` 参数或环境错误（扫描集为空也算 2）。
- 占位色块不得混入本目录成品；源文件（`.aseprite`/`.psd`）一律放 `../art_source/`。

## 6. 对应待办

素材制作进度见 `docs/backlog.md`：RK-013 管线、RK-014~RK-021（玩家/敌人/Boss/瓦片/FX/UI）、RK-022 接入、RK-023 入库检查、RK-059 场景道具 props 全套（15 个文件已入库，S1–S7 全部通过；props 的正式关卡接入属 M3/M4 范围）。
