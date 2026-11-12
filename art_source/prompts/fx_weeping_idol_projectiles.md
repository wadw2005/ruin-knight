# 泣石像弹道 FX：石弹 6x6 + 落点虚影 16x16

- 入库文件名：weeping_idol_stone_bullet_6x6.png、weeping_idol_telegraph_mark_16x16.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：本地 Python/Pillow 程序化（0 gen，无 AI 参与）；模型 不适用；v1
- 种子：不适用
- 提示词：不适用（全部由 out/rk017/build_fx.py 逐像素绘制）
- 人工实质修改说明：两件 FX 全部手写坐标生成，未使用任何生成调用。

```text
（无提示词；坐标定义见 out/rk017/build_fx.py）
石弹：6x6 不规则石块，主体石中、左上石高光、右下石暗，外圈描边色
落点虚影：16x16 地面椭圆，上弧亮青、下弧与内环暗青，隔点做虚
```

## 需求与依据
- handoff D5：石弹 6x6 + 落点虚影 16 px，石屑交给 GPUParticles2D（本记录不含石屑）。
- assets/sprites/fx 在 tools/check_palette.py --strict 里免外轮廓检查，但仍须落在 endesga-32 调色板内。

## 开工六问
- 画布与可见框：石弹 6x6、落点虚影 16x16；均为帧内完整图形，不带锚点留白（对齐由代码设置）。
- 基准帧或成组：单帧静态资源，无成组动画。
- 武器/独立层：本身就是独立层（FX），不进身体帧。
- 帧数帧率循环：无帧序列；石弹飞行由代码移动，虚影由定时器淡出，不靠帧数。
- 色板上限与描边：石弹 4 色（#181425 / #3a4466 / #5a6988 / #8b9bb4）；虚影 2 色（#2ce8f5 / #0099db）；alpha 只 0/255。FX 免外轮廓检查，但石弹仍画了 1 px 描边以便在暗地面可读。
- 预算与报废余量：0 gen，报废 0 轮。

## 报废记录

- 石弹第一版只想用 3 色纯石块，1 倍屏下在暗地面几乎看不见，补 1 px 描边色外圈后才可读。
- 落点虚影第一版是实心椭圆，太抢戏；改为外环 + 内环的虚线椭圆、中心留空，读作落点提示而不是已经发生的爆炸。

## 验收自检
- 石弹 6x6 / 4 色 / alpha 值域 {0,255}；虚影 16x16 / 2 色 / alpha 值域 {0,255}。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
无 AI 生成（0 gen）。

## 交接
由 out/rk017/build_fx.py 可复现。