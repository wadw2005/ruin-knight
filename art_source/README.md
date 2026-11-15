# art_source/ 美术源文件目录

> 本目录带 `.gdignore`，Godot **不会导入**，也不会进导出包（backlog RK-054）。
> 运行时成品一律放 `../assets/`，命名与尺寸规则见 [`../assets/README.md`](../assets/README.md)。

## 目录

| 目录 | 放什么 |
| --- | --- |
| `sprites/player/` | 玩家 `.aseprite` / `.psd` 源文件，如 `player_run.aseprite` |
| `sprites/enemies/{mossguard,weeping_idol,moss_crow}/` | 三种敌人的源文件 |
| `sprites/boss/` | Boss 源文件 |
| `sprites/fx/` | 刀光、虚影、弹丸、火花源文件 |
| `sprites/weapon/` | 独立武器源文件 |
| `sprites/props/` | 石柱、碎石平台源文件 |
| `tiles/temple/` | 瓦片源文件 |
| `backgrounds/{l1_temple,l2_ruin,boss}/` | 三层视差背景源文件 |
| `ui/` | 血条、字模、菜单源文件 |
| `prompts/` | 每张 AI 生成图的记录（见下） |

## 原始图命名

原图也要名字，否则三个月后分不清哪张是哪次抽的。

```
<日期>_<工具>_<对象>_<动作>_v<版本>.png
```

| 字段 | 取值 | 说明 |
| --- | --- | --- |
| `日期` | `YYYYMMDD` | 生成当天，8 位不加分隔 |
| `工具` | `pixellab` / `chatgpt` / `aseprite` / … | 小写，不带版本号与空格 |
| `对象` | `player` / `mossguard` / `weeping_idol` / `moss_crow` / `boss` / `temple` / … | **沿用 style-bible §7.2 的 subject 词表**，别自成一套 |
| `动作` | `idle` / `run` / `attack` / `gameover` / `concept` / `parallax_l1` / … | 小写 snake_case |
| `版本` | `v1` / `v2` / … | 同参数重抽 +1；换提示词也 +1，不覆盖旧图 |

例：`20261020_chatgpt_knight_concept_v1.png`、`20261112_pixellab_player_run_v1.png`

这套只约束 `art_source/` 里的原图。`assets/` 成品仍走 style-bible §7.2 公式（`{subject}_{state}_sheet_{帧数}f_{帧宽}x{帧高}.png`），两套不要混用。

## 两段式交付（2026-11-15 用户裁定）

| 阶段 | 落盘位置 | 规则 |
| --- | --- | --- |
| ① 生成 | 本目录（`art_source/`，原始生成区） | 全部新资产先落这里，命名按下面「原始图命名」 |
| ② 人工验收 | — | 用户逐张过目；未通过就继续在本目录改或重生成 |
| ③ 入库 | `../assets/`（成品区） | **只放验收通过的、可直接进游戏的图**，命名按 style-bible §7.2 |

- 程序化生成器同样遵守：`tools/prop_gen/build_props.py` 默认 `--stage` 写本目录，验收后 `--promote` 复制成 assets 入库名，再跑 `tools/mkimport.py`。
- 未验收的生成物**不得**出现在 `assets/`；`assets/` 里现有文件均视为已验收。

## 原图 → 成品

```
art_source/sprites/player/20261112_pixellab_player_run_v1.png      ← 原图，未加工，名字按上表
art_source/prompts/player_run_sheet_6f_32x32.md                    ← 记录按「成品名」建，正文引用原图文件名
        ↓  python tools/pixelize.py … --target 16x24 --canvas 32x32
assets/sprites/player/player_run_sheet_6f_32x32.png                ← 成品，进 SpriteFrames
```

- 记录文件名用**成品名**（`prompts/{入库文件名去掉 .png}.md`，见 `prompts/_template.md`）；原图文件名写在记录的「原图」一行，一张成品可以对应多张原图。
- 原图**不删**：重生成要花额度，它是“当时抽中了什么”的唯一证据。
- 没跑过 `pixelize.py` 的原图**不得**进 `assets/`——抗锯齿边缘与板外色会让 `bad≠0`。
- 机械自检：`python tools/check_art_source.py`（退出码 0 才提交）。

## AI 生成记录（style-bible §10.1）

每张生成图在 `prompts/` 留一份记录，字段照 [`prompts/_template.md`](prompts/_template.md)：模型名、版本、日期、完整提示词、种子、后处理步骤、最终入库文件名。2026-11-12 起还须填「开工六问」并写「报废版本与原因」小节（`tools/check_art_source.py --strict` 逐项校验，旧记录不追溯）。

## 硬规则

- 源文件**不得**放 `assets/`；成品**不得**只留在本目录。
- 未经人工验收的生成物**不得**进 `assets/`（两段式交付，见上）。
- 第三方素材（字体、音效）登记到 `docs/credits.md`（5 列：文件 / 类型 / 作者 / 许可证 / 来源 URL）。
- 禁止临摹、描图、直接取色现有商业游戏素材；AI 生成物须经「实质性修改」后才可入库。
