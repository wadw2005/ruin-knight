# 苔鸦 climb 2 帧条带

- 入库文件名：moss_crow_climb_sheet_2f_64x32.png
- 生成日期：2026-11-13
- 工具 / 模型 / 版本：PixelLab animate_image（动画）+ 本地 Python/Pillow 原地位量化与选帧；模型 PixelLab 内置像素动画模型（animate_image）；v1（首帧来自 20261113_pixellab_moss_crow_base_v1.png（G0 用户已验收的手改基准帧，见 out/rk017/base_crow.png））
- 种子：1904（作业 df17b1d6-a6d4-4a1e-863d-10b35eef56e8）
- 提示词：见下方代码块（animate_image 的 action 字段，按提交文本重述）
- 提交参数与提示词留存状态见 `art_source/prompts/_submit_log.jsonl` 第 8 行。
- 人工实质修改说明：从 5 张里取 f0 与 f2，原地量化 + 重画外轮廓。f0 因下载 423 失败，直接用输入帧 out/rk017/base_crow.png 补齐（animate_image 的 index 0 就是输入帧原样），量化结果与之一致。

```text
action: climbing back up and away, body rising, tail hanging down,
           wings pulling up for the next beat
```

## 需求与依据
- 任务：RK-017 苔鸦（handoff：docs/handoff_rk017.md §1–§2）。
- 剪影三特征（必须可读）：收翅三角身 + 勾喙 + 背上垂苔藓；不得读成玩家狼头。
- 色板 8 色（均取自 docs/palette/endesga-32.hex）：描边 #181425 / 羽暗 #262b44 / 羽中 #3a4466 / 苔影 #193c3e / 苔 #3e8948 / 苔亮 #63c74d / 红眼 #a22633 / 喙 #feae34。
- 纯侧视右向（1.22 反向由 flip_h 处理）、光源左上、不画地面投影、alpha 只 0/255、1 px 四连通闭合外轮廓。

## 开工六问
- 画布与可见框：帧画布 32x32；可见框 16x12（x8–23 / y10–21）。实测 bbox：f0 x8..21 y10..21、f1 x8..21 y8..20 —— f1 上缘到 y8、底到 y20，整体上升 2 px（爬升语义）。
- 基准帧或成组：成组 2 帧，animate_image 从基准帧带动画。
- 武器/独立层：无武器；爬升位移由代码控制根节点，帧内只表现姿态。
- 帧数帧率循环：2 帧 / 10 fps / 不循环（handoff 已锁死）。动画返回 5 张，只取 2 张。
- 色板上限与描边：≤8 色（实收 6 色），alpha 只 0/255，1 px 四连通 #181425 闭合外轮廓。
- 预算与报废余量：本动作 1 gen、报废 0 轮。

## 报废记录

- 本动作无报废帧；动画后段（f3/f4）已飞离画布上缘，不取。
- 首帧下载遇到 423（资源未就绪），重试两次仍失败，最终用输入帧补齐，不影响成品。

## 验收自检
- 尺寸 64x32 = 2x32，等宽无间隔；色数 6；alpha 值域 {0,255}。
- 帧差 [109,109]，两拍都是姿态级变化。
- md5 e7729594460dd636943f5f356d26d1b0。
- 偏离：f1 上缘 y8 超框 2 px（主体整体上扬 2 px 表现爬升）。
- python tools/check_palette.py --strict / tools/check_art_source.py --strict / tools/check_constitution.py 三条均为 exit 0。

## AI 生成披露
本动作由 PixelLab animate_image 生成（1 gen）。原始 5 帧横拼已归档 art_source/sprites/enemies/moss_crow/20261113_pixellab_moss_crow_climb_v1.png。

## 交接
由 out/rk017/build_crow.py 可复现（读 out/rk017/crow_q/climb/f*.png）。