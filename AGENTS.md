# AGENTS.md — 项目宪法入口

> 本项目的所有规则以 [.github/copilot-instructions.md](.github/copilot-instructions.md) 为唯一权威来源。
> 本文件只做索引与强制入口，**不复制宪法内容**，避免两处不一致。

## 开工前必做

1. 读 `.github/copilot-instructions.md`（约 550 tokens，全文读入）。
2. 涉及"项目规则 / 红线"的任何回答，必须引用该文件，不得凭记忆。
3. 若文件读不到，明确回答"无法确认规则"，不要臆测。

## 宪法要点索引（详文见宪法原文）

| 节 | 主题 | 一句话 |
|---|---|---|
| §1 | 规则来源 | 规则类问题先读宪法再答 |
| §2 | 你的角色 | Godot 4.5+ 程序员，解释简短 |
| §3 | 项目概况 | 320×180 · 瓦片 16×16 · 6 输入动作 · 7 碰撞层 |
| §4 | 目录约定 | scenes / scripts / assets / data / tests / docs，snake_case |
| §5 | GDScript 规范 | 全类型标注 · @export 注释单位 · 日志 [模块] 事件 key=value · **gameplay 数值只来自 data/*.tres** |
| §6 | Godot 3→4 禁用写法 | 17 条对照表，不确定查 Context7，禁止编造 |
| §7 | 工作流程 | 先计划 · 小步 · 不改无关文件 · 自检 · 汇报 · 不自行提交 |
| §8 | 禁止事项 | 不过度设计 · 不动 .godot/ · 改 project.godot 前提醒关编辑器 |

## 任务速查（按需读，非强制）

| 场景 | 主题 | 入口 |
|---|---|---|
| 做验收场景 | accept_*.tscn 复用路径、Godot 4.7 API 坑、截图成本 | `docs/verify_scene.md` |
| 生成/返工像素动画帧 | 画布与分辨率、姿势连续性、计费结构、后处理八步、翻车速查、省 token | `docs/art_gen_pitfalls.md`（通用文档） |

## 提交前机械自检

```bash
python tools/check_constitution.py
```

退出码 0 才可以提交；CI 会跑同一脚本，见 `.github/workflows/constitution.yml`。
