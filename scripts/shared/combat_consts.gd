extends RefCounted
## 战斗攻击种类允许集的唯一来源（player-combat.md §2：horizontal / vertical / projectile）。
## 为什么单独成文件：敌人数据（mossguard_stats）、通用 Hitbox/Hurtbox、玩家 take_hit 共用同一份
## const；任何一处再写死字面量，都可能让拼写错误静默漏过或让三处白名单分叉。
## 统一走 preload 引用，不使用 class_name（与项目内其他脚本一致）。

const KINDS: Array[String] = ["horizontal", "vertical", "projectile"]

## 可格挡/可弹反的攻击种类：只有 horizontal（player-combat.md §2）。
## vertical（践踏/震波）与 projectile（投射物）穿透格挡，吃满伤害。
const KIND_HORIZONTAL: String = "horizontal"

## 弹反窗口判定（player-combat.md §1.3 parry_window）：从进入 block 帧起算，
## 窗口内（含等号）被 horizontal 命中 = 弹反，之后 = 格挡减伤。
## 单独抽成静态函数，供 GUT 测帧边界（0.15s = 9 帧：第 8/9 帧弹反、第 10 帧格挡）。
static func parry_window_active(elapsed: float, window: float) -> bool:
	return elapsed <= window


## 招式阶段纯函数（M4 批 2 从苔甲卫抽到共享层）：0=前摇 1=active 2=后摇 3=结束；
## 边界下沿含、上沿不含。敌人三阶段时间判定共用同一函数，不各自重写。
static func attack_phase(elapsed: float, windup_s: float, active_s: float, recover_s: float) -> int:
	if elapsed < windup_s:
		return 0
	if elapsed < windup_s + active_s:
		return 1
	if elapsed < windup_s + active_s + recover_s:
		return 2
	return 3

