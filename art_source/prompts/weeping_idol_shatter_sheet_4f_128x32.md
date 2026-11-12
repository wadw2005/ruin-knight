# 泣石像 shatter 4 帧条带

- 入库文件名：weeping_idol_shatter_sheet_4f_128x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：本地 Python/Pillow 程序化（前 3 帧）+ PixelLab create_image_pro（末帧废墟）；模型 PixelLab 内置像素模型（create_image_pro，32x32 档，用于末帧碎石堆）；v1（废墟原图 20261113_pixellab_weeping_idol_rubble_v1.png，基准帧 20261112_pixellab_weeping_idol_base_v2.png）
- 种子：1731（废墟作业 7a125619-3be6-4da1-8aa7-7328fa42e625）；基准帧种子 1712
- 提示词：见下方代码块（废墟作业提示词原文未逐字留存：`get_image` 回执不含 `description` 字段，2026-11-13 复核；以下为提交要点重述）
- 提交参数与提示词留存状态见 `art_source/prompts/_submit_log.jsonl` 第 3 行。
- 人工实质修改说明：f0 在基准帧上沿锯齿线画 1 px 描边色裂纹（不切块）；f1/f2 用 out/rk017/build_shatter.py 的三块布尔掩码逐块位移并各自重画外轮廓，青光按 deaden() 逐步熄灭（f1 转暗青、f2 填回石色）；f3 取废墟候选 out/rk017/rubble/post32/c15.png 原样（仅做 post.py 后处理）。

```text
pixel art, side view, the same weeping stone idol statue after it shattered:
a low pile of dark stone rubble at the bottom of the 32x32 canvas,
broken plinth slab + two or three angular chunks, moss patch on the left chunk,
NO glowing cyan eye, NO vertical body left standing, NO ground shadow,
1px #181425 closed outline, light from upper left
```

## 需求与依据
- 任务：RK-017 泣石像（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：半张脸的方碑 + 积水深眼眶 + 眼角流痕；不得读成苔甲卫圆盔。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 石底 #3a4466 / 石中 #5a6988 / 石高光 #8b9bb4 / 苔影 #193c3e / 苔 #3e8948 / 亮青 #2ce8f5 / 暗青 #0099db。
- 纯侧视右向、光源左上、不画地面投影、不二次描边、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x20（x8–23 / y12–31）。f3 废墟横向铺开，实测 bbox x6..25 / y22..31（20x10），故意超出可见框：碎石堆本就横向散落，受击盒在死亡时移除。
- 基准帧或成组：成组 4 帧：前 3 帧由基准帧程序化派生；末帧是一次 AI 生成的废墟（10 gen / 64 候选）。
- 武器/独立层：无武器；飞散的碎屑由 GPUParticles2D 承担（handoff D5），不进条带。
- 帧数帧率循环：4 帧 / 10 fps / 不循环（handoff 已锁死）。
- 色板上限与描边：≤8 色（实收 8 色，废墟带 1 色苔），alpha 只 0/255，逐块单独重画 1 px 外轮廓；不二次描边。
- 预算与报废余量：废墟作业 10 gen / 64 候选，报废 0 轮；程序化 3 帧 0 gen。

## 报废记录

- 第一版断块方案整条作废：按整行 y12-17 / y18-24 / y25-31 水平切三块，逐块位移后出现三条死板的水平黑带，读作积木堆叠而不是碎裂。
  - 修法：改为锯齿断口（两条 12 段的阶梯曲线 S1/S2），断口本身带 1 px 描边，读作石头裂开的口子。
- 废墟候选分两类：奇数 index 是纯低矮石堆，偶数 index 还立着半截柱子（不符合塌成废墟）。只取纯石堆那类，最终选 c15。
- 小块（6 行高的头块）重画外轮廓后几乎被描边色吃满，读作一块黑石头；接受，因为 1 倍屏下仍读作飞出的碎石。

## 验收自检
- 尺寸 128x32 = 4x32，等宽无间隔；色数 8；alpha 值域 {0,255}。
- 帧差 [72,110,255,267]：逐拍递增，碎裂越来越散。
- md5 d6ec788b11ee513d36e2f608a52a49f1。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
末帧由 PixelLab create_image_pro 生成（10 gen）；前三帧为本地程序化，未使用生成额度。废墟原图已归档 art_source/sprites/enemies/weeping_idol/20261113_pixellab_weeping_idol_rubble_v1.png。

## 交接
由 out/rk017/build_shatter_sheet.py 可复现（f3 读 out/rk017/rubble/post32/c15.png）。