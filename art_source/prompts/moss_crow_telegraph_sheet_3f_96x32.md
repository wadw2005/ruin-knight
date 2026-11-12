# 苔鸦 telegraph 3 帧条带

- 入库文件名：moss_crow_telegraph_sheet_3f_96x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：PixelLab animate_image（动画）+ 本地 Python/Pillow 原地位量化、选帧与红眼叠加；模型 PixelLab 内置像素动画模型（animate_image）；v1（首帧来自 20261113_pixellab_moss_crow_base_v1.png（G0 用户已验收的手改基准帧，见 out/rk017/base_crow.png））
- 种子：1902（作业 e22a3ed6-0e53-4473-9436-dfa609b546c2）
- 提示词：见下方代码块（animate_image 的 action 字段，按提交文本重述）
- 提交参数与提示词留存状态见 `art_source/prompts/_submit_log.jsonl` 第 6 行。
- 人工实质修改说明：从 5 张里取 f0..f2；每帧原地量化 + 重画外轮廓后，用 out/rk017/build_crow.py 的 red_eye() 在头顶偏后补 2 px 红眼 **#e43b44**（以琥珀喙为锚往左 2–3 px、上 1 px，只落在羽毛色像素上，找不到就跳过）。颜色选择：style-bible §5.3 允许 #a22633/#e43b44 二选一，2026-11-13 按 handoff §12.3 统一定为亮红 #e43b44（预警色优先可读，初版用过暗红 #a22633 已弃用），该动作实收 7 色、其余苔鸦动作 6 色，均未超 ≤8 色上限。

```text
action: crouching on the spot, head lowering, hackles rising, body compressing
           downward as if about to dive, wings half-open
```

## 需求与依据
- 任务：RK-017 苔鸦（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：收翅三角身 + 勾喙 + 背上垂苔藓；不得读成玩家狼头。
- 色板 8 色上限（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 羽暗 #262b44 / 羽中 #3a4466 / 苔影 #193c3e / 苔 #3e8948 / 苔亮 #63c74d（本动作未用到）/ 红眼 **#e43b44** / 喙 #feae34。
- 纯侧视右向（1.22 反向由 flip_h 处理）、光源左上、不画地面投影、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 **18x15（x6–23 / y7–21，handoff §2 2026-11-13 修订）**。实测 bbox：f0 x8..21 y10..21、f1 x8..21 y10..21、f2 x7..22 y10..21 —— 三帧全部在框内。
- 基准帧或成组：成组 3 帧，animate_image 从基准帧带动画。
- 武器/独立层：无武器；红眼是 2 px 程序化叠加，不单独成层。
- 帧数帧率循环：3 帧 / 8 fps / 不循环（handoff 已锁死）。动画返回 5 张，只取前 3 张。
- 色板上限与描边：≤8 色（实收 7 色，含红眼 #e43b44），alpha 只 0/255，1 px 四连通 #181425 闭合外轮廓。
- 预算与报废余量：本动作 1 gen、报废 0 轮。红眼完全程序化（0 gen）。

## 报废记录

- 红眼第一版按「眼睛原位置涂红」失败：苔鸦侧视只有 1 px 琥珀喙、没有可辨认的眼窝，直接涂会盖在喙上读成橙色鸟。
  - 修法：以喙为锚点往左上偏移 2–3 px 找羽毛色像素落点，把红眼放在头顶偏后，读作眼睛闪红。
- 本动作无报废帧。

## 验收自检
- 尺寸 96x32 = 3x32，等宽无间隔；色数 7；alpha 值域 {0,255}。
- 帧差 [43,66,59]：压身幅度逐拍加大。
- md5 f283b51ede8e1b9d44cbbc9fd551f288（2026-11-13 红眼改亮红 #e43b44 后；初版 6dd59c5103b70f4941076c5dbe1fe8c4）。
- 红眼颜色：style-bible §5.3 允许 #a22633/#e43b44，本版取亮红 #e43b44（handoff §12.3）。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
本动作由 PixelLab animate_image 生成（1 gen）。原始 5 帧横拼已归档 art_source/sprites/enemies/moss_crow/20261113_pixellab_moss_crow_telegraph_v1.png。

## 交接
由 out/rk017/build_crow.py 可复现（读 out/rk017/crow_q/telegraph/f*.png）。