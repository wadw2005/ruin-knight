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

## AI 生成记录（style-bible §10.1）

每张生成图在 `prompts/` 留一份记录，字段照 [`prompts/_template.md`](prompts/_template.md)：模型名、版本、日期、完整提示词、种子、后处理步骤、最终入库文件名。

## 硬规则

- 源文件**不得**放 `assets/`；成品**不得**只留在本目录。
- 第三方素材（字体、音效）登记到 `docs/credits.md`（5 列：文件 / 类型 / 作者 / 许可证 / 来源 URL）。
- 禁止临摹、描图、直接取色现有商业游戏素材；AI 生成物须经「实质性修改」后才可入库。
