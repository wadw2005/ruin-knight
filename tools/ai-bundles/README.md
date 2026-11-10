# AI 素材 MCP bundle

这里放两个**独立的** DSH bundle，各自只挂一个 MCP 服务器：

| 目录 | serverName | 供应商 | 用途 | 阶段 |
|---|---|---|---|---|
| `pixellab-mcp/` | `pixellab` | PixelLab（远程 HTTP） | 像素美术：角色帧、瓦片、VFX、背景 | **M2 现在用** |
| `elevenlabs-mcp/` | `elevenlabs` | ElevenLabs（本地 stdio） | 音效 18 条 + BGM 4 首 | M5 / RK-047·048 |

## 为什么是两个而不是一个

1. **上下文成本**：MCP 工具描述按“已启用”进上下文。PixelLab 107 个工具、ElevenLabs 约 24 个。合并成一个 bundle，M2 期间每轮都要为 24 个用不上的音频工具付费；分开就能做到“M2 只付视觉、M5 只付音频”。
2. **生命周期差四个月**：M2 是第 07 课，音频是第 12 课。分开装，M2 期间不存在空 key 和启动报错。
3. **故障隔离**：两家服务、两套额度、两条网络路径。分开装，出问题是哪一家一眼可辨。
4. **计费周期不同**：PixelLab $12/月按 gen 计，ElevenLabs 可能免费档就够。分开才能单独停。

**真正该“合”的是规范层，不是插件层**：提示词卡 `art_source/prompts/_template.md`、入库登记 `docs/credits.md`、验收脚本的退出码约定，两个供应商共用。

## 安装

DSH 的规矩：**不要手改主 profile 的 `cordis.patch.yml`**，走插件管理器。每次安装都要 danger-full-access 审批。

```
plugin_manager(action="install_bundle", target="<绝对路径>\tools\ai-bundles\pixellab-mcp")
plugin_manager(action="install_bundle", target="<绝对路径>\tools\ai-bundles\elevenlabs-mcp")
plugin_manager(action="set_bundle", target="@ruin-knight/elevenlabs-mcp", enabled=false)   # 装完立刻关
```

`target` 用绝对路径、不要用相对路径。安装后工具名形如 `mcp__pixellab__create_character`。

## 令牌

- 仓库里这两份 `cordis.patch.yml` 永远保持占位符 `<PIXELLAB_API_TOKEN>` / `<ELEVENLABS_API_KEY>`。
- **填了真 key 的版本不要 `git add`**。最稳的做法是填在系统环境变量里，patch 里用 `!!js` 表达式读（`!!js` 在 DSH 的 patch 层是允许的；具体写法见 `pixellab-mcp/cordis.patch.yml` 里的注释，尚未实测）。
- key 泄漏了就重置：PixelLab 控制台和 ElevenLabs 控制台都能单独吊销。

## M2 期间的使用纪律

- 先跑通 **RK-013**（`tools/check_palette.py` 还没写）+ `tools/pixelize.py` 的后处理链，再开始批量生成。验收口径是 `bad=0`。
- 玩家 36 帧先做——它是后面所有敌人的 `style_image` 锚点。顺序错了后面全部返工。
- 每次生成都要落一条 `art_source/prompts/` 记录（参数、种子、日期、后处理命令），RK-023 会查。
- PixelLab **不产出 `.aseprite`**。`docs/style-bible.md:323` 的命名表里有一条「源文件 → `art_source/{subject}_{state}.aseprite`」，但**它不进入库门槛**——附录 A「单张图 12 问」第 12 条只要求"来源已记录"，没有要求源文件格式。所以可以只留 PNG 源 + `prompts/` 记录；想让 `art_source/` 里真有 `.aseprite`，需人工在 Aseprite 里重描一遍。

## 这些东西 MCP 也替不了人工

审美判断、纯侧视抽卡、`offset.y` / 脚底对齐（可脚本化但需人验）、像素级验收、命名与入库、`docs/credits.md` 登记、Boss 43 帧拼装。

## M5 启用 ElevenLabs 前的清单

1. `art_source/audio/` 目录建好；
2. `winget install astral-sh.uv` 装好 uvx（或改用 `python -m elevenlabs_mcp`，见该目录注释）；
3. 填 key、`set_bundle enabled=true`；
4. 先只做 **2 条音效 + 1 首 90 s loop**，验证循环点能接受再批量；
5. RK-054 要求逐条登记来源，AI 生成的也要记（平台 + 档位 + 日期）。
