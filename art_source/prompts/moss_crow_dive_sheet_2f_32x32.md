# 苔鸦 dive 2 帧条带

- 入库文件名：moss_crow_dive_sheet_2f_32x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：PixelLab animate_image（动画）+ 本地 Python/Pillow 原地位量化与选帧；模型 PixelLab 内置像素动画模型（animate_image）；v1（首帧来自 20261113_pixellab_moss_crow_base_v1.png（G0 用户已验收的手改基准帧，见 out/rk017/base_crow.png））
- 种子：1903（作业 e6a2c1d9-366d-4b0a-934c-d6e88fd88f98）
- 提示词：见下方代码块（animate_image 的 action 字段，按提交文本重述）
- 提交参数与提示词留存状态见 `art_source/prompts/_submit_log.jsonl` 第 7 行。
- 人工实质修改说明：从 5 张里取 f0 与 f2（f1 只是过渡，f3 已离画布、f4 断成两截），原地量化 + 重画外轮廓，无人工描改。

```text
action: diving down and slightly forward, body flattening into an arrow shape,
           wings swept back along the body, beak pointing at the target
```

## 需求与依据
- 任务：RK-017 苔鸦（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：收翅三角身 + 勾喙 + 背上垂苔藓；不得读成玩家狼头。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 羽暗 #262b44 / 羽中 #3a4466 / 苔影 #193c3e / 苔 #3e8948 / 苔亮 #63c74d / 红眼 #a22633 / 喙 #feae34。
- 纯侧视右向（1.22 反向由 flip_h 处理）、光源左上、不画地面投影、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x12（x8–23 / y10–21）。实测 bbox：f0 x9..21 y11..20、f1 x6..21 y11..19 —— f1 左缘 x6 超框 2 px（俯冲时身体拉长）。
- 基准帧或成组：成组 2 帧，animate_image 从基准帧带动画。
- 武器/独立层：无武器；俯冲不产生独立特效层。
- 帧数帧率循环：2 帧 / 12 fps / 不循环（handoff 已锁死）。动画返回 5 张，只取 2 张。
- 色板上限与描边：≤8 色（实收 6 色），alpha 只 0/255，1 px 四连通 #181425 闭合外轮廓。
- 预算与报废余量：本动作 1 gen、报废 0 轮。

## 报废记录

- 动画 5 帧里 f3/f4 直接作废：f3 身体已移出画布左下角，f4 断成两截（头身分离），不可用。
  - 修法：只取 f0 与 f2 两帧，正好满足 handoff 的 2 帧规格。
- 本动作无重复生成（只提交 1 次）。

## 验收自检
- 尺寸 64x32 = 2x32，等宽无间隔；色数 6；alpha 值域 {0,255}。
- 帧差 [111,111]：身形压扁级别。
- md5 599744ae2b1afc5d9648c12cee8efa8a。
- 偏离：f1 左缘到 x6（超框 2 px），俯冲拉长所致；身体核心仍在 x8..21 / y10..21。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
本动作由 PixelLab animate_image 生成（1 gen）。原始 5 帧横拼已归档 art_source/sprites/enemies/moss_crow/20261113_pixellab_moss_crow_dive_v1.png。

## 交接
由 out/rk017/build_crow.py 可复现（读 out/rk017/crow_q/dive/f*.png）。