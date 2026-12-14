class_name StatTypes
extends RefCounted
## 全局属性枚举 —— 词缀、暗金固定属性、角色面板共用同一套 ID。

enum Stat {
	STRENGTH,
	DEXTERITY,
	VITALITY,
	ENERGY,
	MAX_LIFE,
	MAX_ENERGY,
	ARMOR_FLAT,
	ARMOR_PCT,
	DAMAGE_FLAT,
	DAMAGE_PCT,
	RAD_DAMAGE,
	ATTACK_SPEED_PCT,
	RAD_RESIST,
	CRIT_CHANCE,
	LIFE_STEAL,
	MAGIC_FIND,
	MOVE_SPEED_PCT,
}

## 默认显示格式（AffixResource.stat_text 为空时使用）
const DEFAULT_FORMATS := {
	Stat.STRENGTH: "+{0} 力量",
	Stat.DEXTERITY: "+{0} 敏捷",
	Stat.VITALITY: "+{0} 体力",
	Stat.ENERGY: "+{0} 能量",
	Stat.MAX_LIFE: "+{0} 最大生命",
	Stat.MAX_ENERGY: "+{0} 最大能量",
	Stat.ARMOR_FLAT: "+{0} 护甲",
	Stat.ARMOR_PCT: "+{0}% 护甲强化",
	Stat.DAMAGE_FLAT: "+{0} 伤害",
	Stat.DAMAGE_PCT: "+{0}% 物理伤害",
	Stat.RAD_DAMAGE: "附加 {0} 点辐射伤害",
	Stat.ATTACK_SPEED_PCT: "+{0}% 攻击速度",
	Stat.RAD_RESIST: "辐射抗性 +{0}%",
	Stat.CRIT_CHANCE: "+{0}% 暴击几率",
	Stat.LIFE_STEAL: "{0}% 生命偷取",
	Stat.MAGIC_FIND: "+{0}% 获得魔法装备几率",
	Stat.MOVE_SPEED_PCT: "+{0}% 移动速度",
}


const SHORT_NAMES := {
	Stat.STRENGTH: "力量", Stat.DEXTERITY: "敏捷", Stat.VITALITY: "体力", Stat.ENERGY: "能量",
	Stat.MAX_LIFE: "最大生命", Stat.MAX_ENERGY: "最大能量", Stat.ARMOR_FLAT: "护甲", Stat.ARMOR_PCT: "护甲%",
	Stat.DAMAGE_FLAT: "伤害", Stat.DAMAGE_PCT: "物理伤害%", Stat.RAD_DAMAGE: "辐射伤害",
	Stat.ATTACK_SPEED_PCT: "攻速%", Stat.RAD_RESIST: "辐射抗性%", Stat.CRIT_CHANCE: "暴击%",
	Stat.LIFE_STEAL: "生命偷取%", Stat.MAGIC_FIND: "MF%", Stat.MOVE_SPEED_PCT: "移速%",
}


static func short_name(stat: int) -> String:
	return SHORT_NAMES.get(stat, "?")


static func format_stat(stat: int, value: int) -> String:
	var fmt: String = DEFAULT_FORMATS.get(stat, "+{0} ???")
	return fmt.format([value])
