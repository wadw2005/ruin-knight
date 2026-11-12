# 泣石像 fire 2 帧条带

- 入库文件名：weeping_idol_fire_sheet_2f_64x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：本地 Python/Pillow 程序化（0 gen），基准帧来自 PixelLab create_image_pro；模型 不适用（本动作无生成调用）；v1（基准帧 20261112_pixellab_weeping_idol_base_v2.png，种子 1712）
- 种子：不适用（程序化）
- 提示词：不适用（本动作无生成调用；基准帧提示词见 weeping_idol_idle_sheet_2f_64x32.md）
- 人工实质修改说明：2 帧全部由 out/rk017/build_idol.py 生成：f0 = 蓄力满帧整体左移 1 px（后坐）并点亮顶部 RISER；f1 = 青光回落到暗青（熄灭），0 gen。

```text
（本动作无生成调用）
f0 = shift(paint(c2, RISER, BRIGHT), -1, 0)   # 后坐 1px + 眼中 3px 爆光
f1 = paint(base, EYE+TEAR, DARK)              # 发射后回落暗青
```

## 需求与依据
- 任务：RK-017 泣石像（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：半张脸的方碑 + 积水深眼眶 + 眼角流痕；不得读成苔甲卫圆盔。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 石底 #3a4466 / 石中 #5a6988 / 石高光 #8b9bb4 / 苔影 #193c3e / 苔 #3e8948 / 亮青 #2ce8f5 / 暗青 #0099db。
- 纯侧视右向、光源左上、不画地面投影、不二次描边、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x20（x8–23 / y12–31）；f0 后坐 1 px 后 bbox x9..20，仍在框内。
- 基准帧或成组：成组 2 帧，由基准帧程序化派生。
- 武器/独立层：无武器；石弹由 assets/sprites/fx/weeping_idol_stone_bullet_6x6.png 承载，落点由 weeping_idol_telegraph_mark_16x16.png 承载。
- 帧数帧率循环：2 帧 / 12 fps / 不循环（handoff 已锁死）。
- 色板上限与描边：≤8 色（实收 7 色），青只用 #2ce8f5 / #0099db；alpha 只 0/255；外轮廓不变。
- 预算与报废余量：0 gen。若改走 AI，上限 20 gen / 报废 1 轮；本轮未动用。

## 报废记录

- 本动作无报废帧。第一版爆光直接复用 RISER 三像素，亮度没有变化、读不出开火；改成 f0 在 RISER 之上再补 3 px 亮青并配合 1 px 后坐之后才成立。

## 验收自检
- 尺寸 64x32 = 2x32，等宽无间隔；色数 7；alpha 值域 {0,255}。
- 帧差 [151,151]：两拍都是整体位移级别，后坐与回位清晰。
- md5 9ef5fb15a832de4f107bf11eb1fce9e5。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
本动作无生成调用（0 gen）。基准帧的 AI 来源已在 idle 记录中披露。

## 交接
由 out/rk017/build_idol.py 可复现。f0 的 1 px 后坐是「帧内位移」，游戏内不再叠加根位移抖屏。