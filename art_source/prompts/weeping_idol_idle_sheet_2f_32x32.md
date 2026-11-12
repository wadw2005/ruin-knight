# 泣石像 idle 2 帧条带

- 入库文件名：weeping_idol_idle_sheet_2f_32x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：PixelLab create_image_pro（基准帧）+ 本地 Python/Pillow 程序化换色（条带）；模型 PixelLab 内置像素模型（create_image_pro，32x32 档）；v1（基准帧来源 20261112_pixellab_weeping_idol_base_v2.png）
- 种子：1712（基准帧作业 b57abd29-7fb3-4cee-81a2-42e7c74d820a）
- 提示词：见下方代码块。该作业描述原文未能在 PixelLab 侧留存——2026-11-13 用正确 job id 复核 `get_image`，回执只有 `status / frames / charged / download`，无 `description` 字段（同期废墟作业、苔鸦基准帧作业同样如此），以下为提交文本的要点重述，非逐字原文。
- 提交参数与提示词留存状态见 `art_source/prompts/_submit_log.jsonl` 第 2 行。
- 人工实质修改说明：基准帧走 out/rk017/post.py 统一后处理（裁 bbox → 众数降采样 → alpha>=110 二值 → 只在非描边色里量化 8 色 → 贴 32x32 底对齐 y31 → 填洞 → 重画 1 px 外轮廓）；idle 第 2 帧由 out/rk017/build_idol.py 把 5 个青色像素整体从亮青 #2ce8f5 换成暗青 #0099db，0 gen、无人工逐像素描改。

```text
pixel art, side view facing right, single weeping stone idol statue enemy, 32x32 canvas
head y12-26 width 14, plinth y27-31, chipped notch on left x8-10,
half a face: right eye socket x17-21 y16-19 holding 4-6 px of glowing cyan water,
tear streak x18 from y20 down to y23 only, brow y15 x16-22, nose x15-16 y19-24,
mouth y25 x17-19 curved downward, total cyan <=6 px,
moss #3e8948 pad on crown and left shoulder, stone #5a6988 / #3a4466 / #8b9bb4,
1px #181425 closed outline, pure side view, light from upper left,
NO vertical light column, NO waterfall, NO ground shadow
```

## 需求与依据
- 任务：RK-017 泣石像（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：半张脸的方碑 + 积水深眼眶 + 眼角流痕；不得读成苔甲卫圆盔。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 石底 #3a4466 / 石中 #5a6988 / 石高光 #8b9bb4 / 苔影 #193c3e / 苔 #3e8948 / 亮青 #2ce8f5 / 暗青 #0099db。
- 纯侧视右向、光源左上、不画地面投影、不二次描边、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x20（x8–23 / y12–31），脚底固定在 y31；实测 bbox x10..21 / y12..31（12x20）。
- 基准帧或成组：单个静态基准帧（AI 原生 32x32 小画布直出），先过 G0 用户验收，再由此帧程序化派生全部动作。
- 武器/独立层：无武器；石弹与落点虚影为独立 FX 层（assets/sprites/fx/），不进身体帧。
- 帧数帧率循环：2 帧 / 4 fps / 循环。4 fps 是全项目唯一例外（idle 呼吸要慢），不得自行加帧。
- 色板上限与描边：≤8 色（实收 7 色），alpha 只 0/255，1 px 四连通 #181425 闭合外轮廓，不二次描边。
- 预算与报废余量：余额 1558 gen；基准帧 10 gen、64 候选选 1、报废 1 轮（v1 整批作废）；换色 0 gen。停损点：连续 2 轮基准帧不合格就改手绘。

## 报废记录

- v1 整批 64 候选作废（10 gen）：作业 45ffb85a-b79e-4d42-9339-3182e09d6075，青色被画成一条从顶到底的竖条，读成瀑布/发光门柱，正面「半张脸」完全读不出来。
  - 复盘：提示词只写了「发光的泪眼」，模型把 cyan 当主题色铺满；没有限定 cyan 的像素数量与坐标。
  - 修法：v2 提示词改成逐部件像素布局 + 显式 total cyan <=6 px + NO vertical light column。
- 后处理第一版把整图按 8 色最近色量化，内部像素被大量压到 #181425（实测 71–105 px / 总 165–217 px），读作黑疙瘩；改为只在非描边色里选最近色后修复。

## 验收自检
- 尺寸 64x32 = 2x32，等宽无间隔；色数 7；alpha 值域 {0,255}。
- 帧差 [5,5] px，全部落在眼角青色上（石碑本体不动，符合 idle 呼吸 ≤1 px 的静止感）。
- md5 f49a6f5db17307e01f01bec1bfa02668。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
基准帧由 PixelLab create_image_pro 生成（10 gen）；idle 第 2 帧为本地程序化换色，未使用生成额度。原图已归档 art_source/sprites/enemies/weeping_idol/20261112_pixellab_weeping_idol_base_v2.png。

## 交接
由 out/rk017/build_idol.py 可复现（读 out/rk017/base_idol.png）。本动作不涉及 data/anim_table.tres。