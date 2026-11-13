# 玩家战斗规格（攻击 / 受击 / 格挡 / 弹反）

> 对应 GDD `docs/GDD.md` §2.3、§2.4、§3。
> 涉及输入动作：`attack`、`block`（`jump` / `pause` 不在本规格内，见 `player-movement.md`）。
> 本文只写可验收的行为与数值，不写实现细节。

## 1. 参数表（默认值）

### 1.1 攻击

> 下表是**设计口径**；实现侧的权威数值在 `data/weapon_rusted_blade.tres`（宪法 §5「数值外置」）。
> 调平衡只改 `.tres`，本表仅在设计变更时同步。

| 参数 | 值 | 单位 | 说明 |
| --- | --- | --- | --- |
| `attack_1_windup` / `_active` / `_recover` | 0.08 / 0.06 / 0.16 | s | 轻击 1 |
| `attack_2_windup` / `_active` / `_recover` | 0.08 / 0.06 / 0.16 | s | 轻击 2 |
| `attack_3_windup` / `_active` / `_recover` | 0.12 / 0.08 / 0.22 | s | 重击 |
| `attack_damage` | 8 / 9 / 18 | HP | 三段伤害，合计 35；第三段为重击（第一段的 2.25 倍） |
| `combo_window` | 0.20 | s | 判定结束后仍可接下一段的时间 |
| `attack_buffer` | 0.08 | s | 硬直结束前的预输入保留 |
| `hitbox` | 18×14 / 18×14 / 22×18 | px | 前向偏移 9 px |
| `knockback` | 40 / 40 / 120 | px/s | 击退 |

### 1.2 受击

| 参数 | 值 | 单位 | 说明 |
| --- | --- | --- | --- |
| `hurt_invuln` | 0.90 | s | 受击后闪烁，期间不再吃伤害 |
| `hurt_stun` | 0.22 | s | 受击硬直 |

### 1.3 格挡与弹反

| 参数 | 值 | 单位 | 说明 |
| --- | --- | --- | --- |
| `block_enter_delay` | 0.06 | s | 按住后满 0.06 s 才进入格挡 |
| `parry_window` | **0.15** | s | 从进入格挡起算；窗口内被击中 = 弹反 |
| `block_damage_mult` | 0.20 | 倍率 | 格挡时只吃 20% 伤害（18→3、22→4、26→5） |
| `block_move_mult` | 0.35 | 倍率 | 格挡中可慢走（90×0.35 = 31.5 px/s） |
| `block_hitstun` | 0.18 | s | 格挡被击中后的硬直 |
| `block_knockback` | 60 | px/s | 格挡被击中后的击退 |
| `parry_stagger` | **1.10** | s | 弹反成功 → 攻击方硬直时长 |
| `parry_recover` | 0.10 | s | 玩家弹反后的收招 |

**伤害计算约定**：先算减法再取整 —— `actual = int(damage * block_damage_mult)`（18×0.2 = 3.6 → **3**，`floor` 而非 `round`）。

## 2. 适用范围（P0，只有这一条规则）

| 攻击类型 | 弹反 | 格挡 | 本项目实例 |
| --- | --- | --- | --- |
| `horizontal`（水平挥击） | ✅ | ✅ | 苔甲卫横扫、Boss 低姿横扫、双段横扫 |
| `vertical`（垂直/地面冲击） | ❌ | ❌ | 锈足践踏震波、王座跃击落点 |
| `projectile`（投射物） | ❌ | ❌ | 碎冠投掷、断旗落石、泣石像石弹 |

每个攻击判定必须带 `kind` 字段（三选一），这是敌人数据的一部分，不允许默认值。

## 3. 观测与测量约定

- 一律以物理帧（60 Hz）为准，1 帧 = 0.0167 s；时间容差 ±1 帧。
- 每次状态切换与伤害结算写一行日志：`[player] combat event=<name> ...`
- 伤害必须由玩家 `take_hit()` 单一入口处理（敌人不判断玩家状态）。

## 4. 验收场景

### A. 攻击

#### C01 三段连击合计 35
GIVEN 玩家贴脸面对苔甲卫（HP 40），连按 `attack` 三次
THEN 40 → 32 → 23 → 5；日志三行 `[player] combat event=hit damage=8/9/18`

#### C02 连段窗口 0.20 s
GIVEN 第一段判定结束（0.14 s 时点）
WHEN 在第 0.15 s 按 `attack`
THEN 接第二段；日志 `[player] combat event=combo_index index=2`
WHEN 改为第 0.36 s 按 `attack`
THEN 【不该发生】接不上第三段，而是从第一段重新开始

#### C03 【不该发生】攻击后摇不可取消
GIVEN 玩家处于 `attack_3` 后摇（0.22 s）
WHEN 按 `jump` 或 `block`
THEN 【不该发生】不进入跳跃/格挡；日志 `[player] state event=locked state=attack_3`

### B. 受击

#### C04 受击无敌 0.90 s
GIVEN 玩家被苔甲卫横扫命中（−18，剩 82）
WHEN 0.50 s 内再被同一只苔甲卫命中
THEN 【不该发生】不再扣血；0.90 s 后被命中则正常扣血

### C. 格挡

#### C05 进入延迟 0.06 s
GIVEN 玩家平地静止
WHEN 按住 `block`
THEN 第 3 帧（0.05 s）仍为 `idle`，第 4 帧（0.06 s）进入 `block`；日志 `[player] state event=block_enter delay=0.06`

#### C06 格挡减伤 20%
GIVEN 玩家处于 `block`（已超过 0.15 s，不在弹反窗口）
WHEN 被苔甲卫横扫命中（基础 18）
THEN 扣 3 点（floor(18×0.2)）；日志 `[player] combat event=block_hit damage=3 source=mossguard`

#### C07 格挡后硬直 0.18 s + 击退 60
GIVEN 同 C06
THEN 玩家进入 `block_recover` 0.18 s，水平速度 60 px/s 远离攻击方；期间不能攻击、不能再次格挡

#### C08 格挡可以被松开取消
GIVEN 玩家处于 `block`
WHEN 松开 `block`
THEN 下一帧回到 `idle`；日志 `[player] state event=block_exit`

#### C09 格挡中不能跳、不能攻击
GIVEN 玩家处于 `block`
WHEN 按 `jump`
THEN 【不该发生】不跳跃
WHEN 按 `attack`
THEN 【不该发生】不出刀

#### C10 空中不能格挡
GIVEN 玩家处于 `jump_fall`
WHEN 按住 `block`
THEN 【不该发生】不进入 `block`；落地后重新按住才生效

#### C11 格挡中移动 31.5 px/s
GIVEN 玩家处于 `block`
WHEN 按住 `move_right` 持续 1.0 s
THEN 水平速度收敛到 31.5 px/s（±2%）；日志 `[player] block event=walk speed=31.5`

### D. 弹反

#### C12 弹反窗口 0.15 s 内成功
GIVEN 玩家在第 0 帧进入 `block`
WHEN 第 6 帧（0.10 s）被苔甲卫横扫命中
THEN 玩家扣 0 点；苔甲卫进入 1.10 s 硬直；日志 `[player] combat event=parry target=mossguard stagger=1.10`

#### C13 【不该发生】0.16 s 后不触发弹反
GIVEN 玩家进入 `block` 已满 0.16 s
WHEN 被同一招命中
THEN 【不该发生】不得弹反，走 C06 的格挡结算

#### C14 弹反后敌人硬直可打满一套
GIVEN 弹反成功，苔甲卫进入 1.10 s 硬直
WHEN 玩家立刻连按三次 `attack`
THEN 三刀全部命中（35 点），苔甲卫硬直结束时已掉 35 HP（40 → 5）

### E. 不可防御

#### C15 垂直冲击不可格挡、不可弹反
GIVEN 玩家处于 `block`（或刚进入 0.05 s 的弹反窗口）
WHEN 被锈足践踏震波（`kind=vertical`）命中
THEN 正常吃满 20 点；不触发 C06、C12 的任何分支

#### C16 投射物不可格挡、不可弹反
GIVEN 玩家处于 `block`
WHEN 被泣石像石弹（`kind=projectile`）命中
THEN 正常吃满 12 点

## 5. 范围外（本规格不验证）

- 敌人 AI 的招式选择与冷却（属 Boss / 敌人规格）
- 顿帧、屏幕抖动、粒子等表现层
- 手柄按键映射（M3 补）

## 6. 待确认的设计口径（默认按此实现，若不同意请在落盘前说明）

| # | 问题 | 建议口径 |
| --- | --- | --- |
| Q1 | 格挡伤害取整方式 | `floor`（18×0.2=3.6 → 3），只对玩家有利 |
| Q2 | 弹反窗口从哪一刻起算 | 进入 `block` 状态的那一帧起算，不含 0.06 s 进入延迟 |
| Q3 | 格挡中是否受击退影响位置 | 是，60 px/s 水平击退，硬直期间不叠加其他外力 |
| Q4 | 弹反成功是否消耗冷却 | 否，无冷却；失败无惩罚，唯一的代价是格挡期间不能输出 |
| Q5 | 同时被两个判定击中的同一帧 | 先处理 `parry` 分支；弹反只对第一个命中生效，其余按正常结算 |
| Q6 | 可弹反招式的前摇最短能多短 | **≥ 0.31 s**（= parry_window 0.15 + block_enter_delay 0.06 + 反应余量 0.10）；GDD 现有可弹反招（Boss 横扫 0.55/阶段二 0.45、苔甲卫 0.55）均满足。低于 0.31 s 的招式若必须可弹反，须同时缩短 parry_window 或加 UI 提示；本作 P0 不做 UI 提示，故以 0.31 s 为硬下限（前摇 hold 口径见 `docs/style-bible.md` §6.9、`docs/GDD.md` §5.2） |
