# player idle 冒烟基准图

> 用途：验证 PixelLab 能否产出过得了 style-bible 的侧视小图；同时作为 12 帧玩家动画的构图基准。
> 尚未入库，`assets/sprites/player/` 里没有对应成品。

- 入库文件名：`player_idle_1f_32x32.png`（冒烟基准，未入库）
- 原图：`20261110_pixellab_player_smoke_v1.png`
- 生成日期：2026-11-10
- 工具 / 模型 / 版本：PixelLab MCP `create_image_pixflux`（服务端未暴露模型版本号）
- 种子：1234
- 提示词：

```text
a single armored knight standing idle, pure side view profile facing right,
full body head to feet, feet touching bottom edge, crisp 1px dark outline,
flat colors, no floor shadow, no text
```

参数：`width=32 height=32 no_background=true view=side direction=east
outline="single color black outline" shading="basic shading"
detail="low detail" text_guidance_scale=9.5 seed=1234`
色板约束：`color_image_base64` = `docs/palette/endesga-32.hex` 渲染的 8×4 色块图（forced_palette: yes）。

- 后处理（§9.3 六步）：
  1. Nearest 缩放到目标像素尺寸 — 未做，生成即 32×32
  2. 量化到 Endesga 32 — 由服务端强制色板完成，实测 12 色全部命中
  3. alpha 清成 0/255 — 服务端已满足，实测只有 0 与 255
  4. 修 1 px 描边与左上高光、去投影 — **待做**，原图缺 #181425 外轮廓
  5. 统一帧宽、去帧间空白、脚底对齐 — 单帧，脚底已贴最后一行
  6. 按第 7 节命名入库 — 未入库
- 人工实质修改说明：尚未修改。原图仅作基准，正式入库前必须补 1 px #181425 闭合描边、把身体压到 16×24、去掉披风并重排高光。
- 商用条款链接与确认日期：https://pixellab.ai/termsofservice ，2026-11-10 确认 Tier 1 订阅有效期内生成物可商用。
