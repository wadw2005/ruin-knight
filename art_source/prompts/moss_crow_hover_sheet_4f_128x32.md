# 苔鸦 hover 4 帧条带

- 入库文件名：moss_crow_hover_sheet_4f_128x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：PixelLab animate_image（动画）+ 本地 Python/Pillow 原地位量化与选帧；模型 PixelLab 内置像素动画模型（animate_image）；v1（首帧来自 20261113_pixellab_moss_crow_base_v1.png（G0 用户已验收的手改基准帧，见 out/rk017/base_crow.png））
- 种子：1901（作业 65ed2d8b-a173-4728-901b-5f9f105911bb）
- 提示词：见下方代码块（animate_image 的 action 字段，按提交文本重述）
- 提交参数与提示词留存状态见 `art_source/prompts/_submit_log.jsonl` 第 4–5 行。
- 人工实质修改说明：动画返回 5 张（index 0 = 输入帧原样），按 handoff 帧数取 f0..f3；每张走 out/rk017/quant_anim.py 原地量化（不裁不移动，避免逐帧重定位抖动）→ alpha>=110 二值 → 重画 1 px 外轮廓；无人工逐像素描改。

```text
action: hovering in place, wings beating up and down, body bobbing slightly,
           tail fanning, staying in the same spot on the canvas
```

## 需求与依据
- 任务：RK-017 苔鸦（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：收翅三角身 + 勾喙 + 背上垂苔藓；不得读成玩家狼头。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 羽暗 #262b44 / 羽中 #3a4466 / 苔影 #193c3e / 苔 #3e8948 / 苔亮 #63c74d / 红眼 #a22633 / 喙 #feae34。
- 纯侧视右向（1.22 反向由 flip_h 处理）、光源左上、不画地面投影、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x12（x8–23 / y10–21），帧中心锚定 offset 0。实测 bbox：f0 x8..21 y10..21、f1 x9..20 y8..21、f2 x9..20 y7..20、f3 x6..22 y9..21 —— 扑翼时翅膀撑出 1–3 px（偏离已在验收自检登记）。
- 基准帧或成组：成组 4 帧，用 animate_image 从基准帧带动画（只有单帧基准帧才走 32x32 原生小画布）。
- 武器/独立层：无武器；不涉及独立层。
- 帧数帧率循环：4 帧 / 10 fps / 循环（handoff 已锁死，不得加帧）。动画返回 5 张，只取前 4 张。
- 色板上限与描边：≤8 色（实收 6 色），alpha 只 0/255，1 px 四连通 #181425 闭合外轮廓。
- 预算与报废余量：每条动作 1 gen（animate_image 定价），本动作 1 gen、报废 0 轮；5 条动作共 5 gen。停损点：单条动作候选差到不可用就改回程序化扑翼。

## 报废记录

- 本动作无报废帧。选帧时曾考虑 f4（尾部收得最紧），但与 f0 差得太小、循环会看出停顿，改用 f0..f3。
- 量化第一版把整图按 8 色最近色量化，翅膀内侧整块被压成 #181425（读作黑疙瘩）；改为只在非描边色里选最近色后修复。

## 验收自检
- 尺寸 128x32 = 4x32，等宽无间隔；色数 6；alpha 值域 {0,255}。
- 帧差 [108,79,115,80]，四拍都在扑翼级别。
- md5 000e00bceb3ded7936698684b7b2f4b8。
- 偏离：f1/f2 上缘到 y7–y8、f3 左缘到 x6，超出 handoff 的 16x12 可见框 1–3 px；身体核心仍在 x8..21 / y10..21，受击盒按 handoff 保持 12x10 不变。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
本动作由 PixelLab animate_image 生成（1 gen）。首帧原图已归档 art_source/sprites/enemies/moss_crow/20261113_pixellab_moss_crow_base_v1.png，动画原始 5 帧横拼已归档 art_source/sprites/enemies/moss_crow/20261113_pixellab_moss_crow_hover_v1.png。

## 交接
由 out/rk017/build_crow.py 可复现（读 out/rk017/crow_q/hover/f*.png）。