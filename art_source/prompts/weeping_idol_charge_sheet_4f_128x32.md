# 泣石像 charge 4 帧条带

- 入库文件名：weeping_idol_charge_sheet_4f_128x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：本地 Python/Pillow 程序化（0 gen），基准帧来自 PixelLab create_image_pro；模型 不适用（本动作无生成调用）；v1（基准帧 20261112_pixellab_weeping_idol_base_v2.png，种子 1712）
- 种子：不适用（程序化）
- 提示词：不适用（本动作无生成调用；基准帧提示词与报废情况见 weeping_idol_idle_sheet_2f_64x32.md）
- 人工实质修改说明：全部 4 帧由 out/rk017/build_idol.py 的 paint() / shift() 在基准帧像素上改写，逐帧指定青色的坐标与色号，无 AI 参与。

```text
（本动作无生成调用；青色几何取自 out/rk017/base_idol.png 实测：
 eye = (17,21)(18,21)(19,21)  tear = (18,22)(18,23)  riser = (17,20)(18,20)(19,20)）
c0 = EYE+TEAR 全转暗青 #0099db
c1 = EYE 转亮青 #2ce8f5
c2 = TEAR 也转亮青，并把 RISER 三像素点亮
c3 = c2 整体右移 1 px（全身 1 px 颤抖）
```

## 需求与依据
- 任务：RK-017 泣石像（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：半张脸的方碑 + 积水深眼眶 + 眼角流痕；不得读成苔甲卫圆盔。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 石底 #3a4466 / 石中 #5a6988 / 石高光 #8b9bb4 / 苔影 #193c3e / 苔 #3e8948 / 亮青 #2ce8f5 / 暗青 #0099db。
- 纯侧视右向、光源左上、不画地面投影、不二次描边、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x20（x8–23 / y12–31）；c3 因 1 px 颤抖 bbox 变 x11..22，仍在框内。
- 基准帧或成组：成组 4 帧，全部由单个静态基准帧程序化派生（不用 AI 出动画，避免石碑被揉变形）。
- 武器/独立层：无武器；弹道是独立 FX（weeping_idol_stone_bullet_6x6.png），不进本条带。
- 帧数帧率循环：4 帧 / 8 fps / 循环（handoff 已锁死，不得加帧）。
- 色板上限与描边：≤8 色（实收 7 色），青只在 #2ce8f5 / #0099db 之间切换；alpha 只 0/255；外轮廓不变。
- 预算与报废余量：0 gen（纯程序化）。若改走 AI 逐帧，预算上限 40 gen / 报废 1 轮；本轮未动用。

## 报废记录

- 第一版 RISER 只放 1 px 居中 (18,20)：与 3 px 眼条 + 2 px 泪柱组合后读成「+」十字，像加号图标而不是涌出的光。
  - 修法：RISER 改为横向 3 px 块 (17,20)(18,20)(19,20)，贴着眉下沿，读作眼眶里翻涌的亮光。
- 第一版 RISER 只在 f3 才点亮：帧差只有 [3,5,2,150]，中间两拍几乎静止，蓄力读不出来。
  - 修法：RISER 提前到 c2，f3 只保留 1 px 颤抖，帧差变成 [3,5,147,150]，读作越亮越抖。

## 验收自检
- 尺寸 128x32 = 4x32，等宽无间隔；色数 7；alpha 值域 {0,255}。
- 帧差 [3,5,147,150]：前三拍靠青色扩张（3/5 px），最后一拍靠整帧 1 px 颤抖（147/150 px）。
- md5 5eed3b0ab247af1873f231d5073fc96a。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
本动作无生成调用（0 gen）。基准帧的 AI 来源已在 idle 记录中披露。

## 交接
由 out/rk017/build_idol.py 可复现。青色语义符合 style-bible §5.3：蓄力 = 亮青 #2ce8f5 / 暗青 #0099db。