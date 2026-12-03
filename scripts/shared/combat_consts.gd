extends RefCounted
## 战斗攻击种类允许集的唯一来源（player-combat.md §2：horizontal / vertical / projectile）。
## 为什么单独成文件：敌人数据（mossguard_stats）、通用 Hitbox/Hurtbox、玩家 take_hit 共用同一份
## const；任何一处再写死字面量，都可能让拼写错误静默漏过或让三处白名单分叉。
## 统一走 preload 引用，不使用 class_name（与项目内其他脚本一致）。

const KINDS: Array[String] = ["horizontal", "vertical", "projectile"]
