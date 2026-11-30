# 已退役交接文档索引（2026-11-16）

> 用户裁定：交付即过期的「开工前交接稿」不再留在活文档面，避免旧口径（如「7 项」「507 指标」、规划中路径）
> 被当成现状 → 修 BUG 时反而产生新 BUG。**原文未丢**：全部可从 git 历史取回，命令形如
> `git show <退役前提交>:<原路径>`（退役提交的父提交即含全部原文），原路径见下表首列。
> 本表只保留「批次 / 行数 / 仍然生效的决定去向」，不再复制任何会过期的数字口径。

| 交接稿（原在 docs/ 下） | 行数 | 批次 | 仍然生效的结论去向 |
|---|---|---|---|
| handoff_hurt_death.md | 166 | RK-015 hurt/death | 色板上限与时长口径 → docs/style-bible.md §2.9 / §4 |
| handoff_block_parry.md | 85 | RK-015 block/parry | 同上；防御/弹反状态语义在 scripts/player/ |
| handoff_mossguard.md | 120 | RK-016 苔甲卫 | 21 帧与色板已交付，帧表真值在 data/anim_table.tres |
| handoff_rk017.md | 174 | RK-017 泣石像/苔鸦 | 工序路线偏离（程序化优先）→ docs/credits.md 2026-11-13 两行 |
| handoff_rk018.md | 223 | RK-018 temple 瓦片 + FX | 规格真值在 assets/tiles/temple/ 与 docs/style-bible.md |
| handoff_rk018_terrain.md | 184 | RK-018 Terrain 拼贴 | 16 块自包含瓦片已落地；拼贴配置在 assets/tiles/temple/ |
| handoff_rk019_boss.md | 196 | RK-019 Boss P0 | 43 帧 + 8 状态 → data/anim_table.tres（B 组已补 boss/body、boss/weapon 16 条） |
| handoff_rk019_boss_p1.md | 172 | RK-019 Boss P1 | phase_shift/death 8 帧同上；叙事节拍规则 → docs/style-bible.md §6.9 |
| handoff_rk020.md | 181 | RK-020 三层视差 | 接入与判据 → docs/background_integration.md（该文件是其上位） |
| handoff_rk021.md | 174 | RK-021 UI 素材 | 素材已交付；**HUD 接入配方尚未落地（RK-037/RK-045 仍要照抄）→ 待移植进 docs/backlog.md** |
| handoff_graybox_tres.md | 361 | 灰盒 → 实例化 .tres | GX-06（重生点 x-24）已进 docs/bugs.md §5 红线；布局真值在 data/levels/ |
| m1_handoff.md | 173 | M1 灰盒 | M1 12 项已完成；手感数值口径已由 B 组 BUG-022 改写为「14 值全在 data/player_tuning.tres」 |
| handoff_m3_prep.md | 235 | M3-PREP（M3 前置三件事） | 收口记录（判据豁免、复验结论）→ `docs/history/bugs-archive-2026-11-28.md` §2.2b；根因分类真源 = `docs/fix_strategy.md` §1.2（原稿 §3 第 8 项误指 `docs/derived_bugs.md`） |

**合计退役 13 篇 / 2444 行。** 删除理由统一为三类：
1. 任务已完成，帧表/色板/布局已由 data/*.tres 与 style-bible 唯一承载（副本只会漂移）；
2. 旧口径把「当时的门禁项数 / golden 指标数 / 规划中路径」写死，交付后立即过期；
3. 开工前的「待裁定项（D1–D5）」在任务完成时已裁定，留着会被误读成仍待办。
