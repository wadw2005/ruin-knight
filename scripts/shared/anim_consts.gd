extends RefCounted
## 动画帧率允许集的唯一来源（style-bible §6.1：4 / 6 / 8 / 10 / 12 fps）。
## 为什么单独成文件：生成器（tools/sprite_frames_builder.gd）、运行时（scripts/player/player.gd）、
## 合同测试（tests/anim_contract_test.gd）与门禁（tools/check_art_metrics.py 解析本文件）共用同一份
## const；任何一处再写死字面量都会重新引入 BUG-112 的静默分叉。
## 统一走 preload 引用，不使用 class_name（与项目内其他脚本一致）。

const FPS_ALLOWED: Array[float] = [4.0, 6.0, 8.0, 10.0, 12.0]
