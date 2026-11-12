# 苔鸦 death 3 帧条带

- 入库文件名：moss_crow_death_sheet_3f_32x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：PixelLab animate_image（动画）+ 本地 Python/Pillow 原地位量化与选帧；模型 PixelLab 内置像素动画模型（animate_image）；v1（首帧来自 20261113_pixellab_moss_crow_base_v1.png（G0 用户已验收的手改基准帧，见 out/rk017/base_crow.png））
- 种子：1905（作业 a8afbe6d-78fe-47d5-a180-fd51c9dd2eea）
- 提示词：见下方代码块（animate_image 的 action 字段，按提交文本重述）
- 提交参数与提示词留存状态见 `art_source/prompts/_submit_log.jsonl` 第 9 行。
- 人工实质修改说明：从 5 张里取 f0、f2、f4（隔帧取样以拉开倒地过程），原地量化 + 重画外轮廓，无人工描改。

```text
action: dying, losing lift, tumbling down, wings folding, body going limp and
           settling at the bottom of the canvas
```

## 需求与依据
- 任务：RK-017 苔鸦（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：收翅三角身 + 勾喙 + 背上垂苔藓；不得读成玩家狼头。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 羽暗 #262b44 / 羽中 #3a4466 / 苔影 #193c3e / 苔 #3e8948 / 苔亮 #63c74d / 红眼 #a22633 / 喙 #feae34。
- 纯侧视右向（1.22 反向由 flip_h 处理）、光源左上、不画地面投影、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x12（x8–23 / y10–21）。实测 bbox：f0 x8..21 y10..21、f1 x7..21 y9..19、f2 x7..23 y12..21 —— f2 宽 17 px（倒地摊开）。
- 基准帧或成组：成组 3 帧，animate_image 从基准帧带动画。
- 武器/独立层：无武器；死亡不产生独立特效层（碎羽由粒子承担）。
- 帧数帧率循环：3 帧 / 10 fps / 不循环（handoff 已锁死）。动画返回 5 张，取 3 张。
- 色板上限与描边：≤8 色（实收 6 色），alpha 只 0/255，1 px 四连通 #181425 闭合外轮廓。
- 预算与报废余量：本动作 1 gen、报废 0 轮。

## 报废记录

- 本动作无报废帧；取帧时跳过 f1/f3（相邻帧几乎相同，隔帧取样才能读出由站到瘫的三拍节奏）。
- 动画没有真正的坠地压扁帧，最末仍保持鸟形；接受，落地冲击交给游戏内的一次性粒子与镜头抖动。

## 验收自检
- 尺寸 96x32 = 3x32，等宽无间隔；色数 6；alpha 值域 {0,255}。
- 帧差 [84,108,88]。
- md5 eb38a9288e14ddfa1842e41fe40ac90c。
- 偏离：f2 宽 17 px（超框 1 px），倒地摊开所致。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
本动作由 PixelLab animate_image 生成（1 gen）。原始 5 帧横拼已归档 art_source/sprites/enemies/moss_crow/20261113_pixellab_moss_crow_death_v1.png。

## 交接
由 out/rk017/build_crow.py 可复现（读 out/rk017/crow_q/death/f*.png）。