class_name ItemInstance
extends Resource
## 运行时装备实例：持有基底引用、稀有度、固有属性 + 掷出的词缀，以及最终计算数值。

enum Rarity { NORMAL, MAGIC, RARE, UNIQUE }

const RARITY_NAMES: PackedStringArray = ["普通", "精良", "稀有", "暗金"]
const RARITY_COLORS: Array[Color] = [
	Color(0.92, 0.92, 0.9),   # 普通 白
	Color(0.42, 0.55, 1.0),   # 精良 蓝
	Color(1.0, 0.93, 0.32),   # 稀有 黄
	Color(1.0, 0.58, 0.16),   # 暗金 橙
]
const AFFIX_TEXT_COLOR := Color(0.45, 0.55, 1.0)

const TAG_DESCRIPTIONS := {
	"ON_HIT_EMP_NOVA": "命中时有 15% 几率释放 EMP 新星（4 米，60% 武器伤害）",
	"BLEED_ON_CRIT": "暴击时使目标流血，3 秒内造成 60% 命中伤害",
	"RADIATION_AURA": "持续散发辐射光环，每秒灼烧 4 米内敌人",
	"ON_CRIT_ARC_DISCHARGE": "暴击时释放电弧放电，弹射 3 个目标（70% 伤害）",
	"SCAVENGER_SENSE": "击杀敌人时有 10% 几率额外掉落一件物品",
}

@export var base: ItemBaseResource
@export var rarity: Rarity = Rarity.NORMAL
@export var item_level: int = 1
@export var implicits: Array[RolledAffix] = []
@export var affixes: Array[RolledAffix] = []
@export var unique_ref: UniqueItemResource
@export var rare_name: String = ""
@export var special_tags: PackedStringArray = []
@export var rolled_min_damage: int = 0
@export var rolled_max_damage: int = 0
@export var rolled_armor: int = 0

# ---- 最终计算值（finalize 后有效）----
var display_name: String = ""
var final_min_damage: int = 0
var final_max_damage: int = 0
var final_armor: int = 0


func roll_base_values(rng: RandomNumberGenerator) -> void:
	if base.is_weapon():
		rolled_min_damage = base.damage_range.x
		rolled_max_damage = base.damage_range.y
	if base.has_armor():
		rolled_armor = rng.randi_range(base.armor_range.x, base.armor_range.y)
	implicits.clear()
	for imp in base.implicit_stats:
		implicits.append(RolledAffix.create(null, imp.stat, imp.value))


## 汇总属性并计算最终数值：先加固定值（+Flat），再乘百分比（*(1 + %)）
func finalize() -> void:
	var dmg_flat := get_stat_total(StatTypes.Stat.DAMAGE_FLAT)
	var dmg_pct := get_stat_total(StatTypes.Stat.DAMAGE_PCT)
	final_min_damage = int((rolled_min_damage + dmg_flat) * (1.0 + dmg_pct / 100.0)) if rolled_max_damage > 0 else 0
	final_max_damage = int((rolled_max_damage + dmg_flat) * (1.0 + dmg_pct / 100.0)) if rolled_max_damage > 0 else 0
	var armor_flat := get_stat_total(StatTypes.Stat.ARMOR_FLAT)
	var armor_pct := get_stat_total(StatTypes.Stat.ARMOR_PCT)
	final_armor = int((rolled_armor + armor_flat) * (1.0 + armor_pct / 100.0)) if base.has_armor() else 0
	display_name = _build_name()


func all_rolled() -> Array[RolledAffix]:
	var out: Array[RolledAffix] = []
	out.append_array(implicits)
	out.append_array(affixes)
	return out


func get_stat_total(stat: int) -> int:
	var total := 0
	for a in implicits:
		if a.stat == stat:
			total += a.value
	for a in affixes:
		if a.stat == stat:
			total += a.value
	return total


## 用于装备对比的数值摘要：{ 显示名: 数值 }
func get_summary() -> Dictionary:
	var d := {}
	if final_max_damage > 0:
		d["平均伤害"] = (final_min_damage + final_max_damage) * 0.5
		d["攻击速度"] = snappedf(base.attack_speed * (1.0 + get_stat_total(StatTypes.Stat.ATTACK_SPEED_PCT) / 100.0), 0.01)
		d["每秒伤害"] = snappedf(d["平均伤害"] * d["攻击速度"], 0.1)
	if final_armor > 0:
		d["护甲"] = final_armor
	for stat in StatTypes.Stat.values():
		if stat in [StatTypes.Stat.DAMAGE_FLAT, StatTypes.Stat.DAMAGE_PCT, StatTypes.Stat.ARMOR_FLAT, StatTypes.Stat.ARMOR_PCT, StatTypes.Stat.ATTACK_SPEED_PCT]:
			continue # 已折算进上面的最终数值
		var v := get_stat_total(stat)
		if v != 0:
			d[StatTypes.short_name(stat)] = v
	return d


func get_all_tags() -> PackedStringArray:
	var out := base.traits.duplicate()
	out.append_array(special_tags)
	return out


func get_color() -> Color:
	return RARITY_COLORS[rarity]


func get_prefix() -> RolledAffix:
	for a in affixes:
		if a.affix != null and a.affix.affix_type == AffixResource.AffixType.PREFIX:
			return a
	return null


func get_suffix() -> RolledAffix:
	for a in affixes:
		if a.affix != null and a.affix.affix_type == AffixResource.AffixType.SUFFIX:
			return a
	return null


func _build_name() -> String:
	match rarity:
		Rarity.MAGIC:
			var n := base.item_name
			var p := get_prefix()
			var s := get_suffix()
			if p != null:
				n = p.affix.name_text + n
			if s != null:
				n = n + "·" + s.affix.name_text
			return n
		Rarity.RARE:
			return rare_name
		Rarity.UNIQUE:
			return unique_ref.unique_name if unique_ref != null else base.item_name
		_:
			return base.item_name


func _damage_modified() -> bool:
	return get_stat_total(StatTypes.Stat.DAMAGE_FLAT) != 0 or get_stat_total(StatTypes.Stat.DAMAGE_PCT) != 0


func _armor_modified() -> bool:
	return get_stat_total(StatTypes.Stat.ARMOR_FLAT) != 0 or get_stat_total(StatTypes.Stat.ARMOR_PCT) != 0


## 暗黑风格的富文本描述
func to_bbcode() -> String:
	var c := get_color().to_html(false)
	var blue := AFFIX_TEXT_COLOR.to_html(false)
	var gold := RARITY_COLORS[Rarity.UNIQUE].to_html(false)
	var lines: PackedStringArray = []
	lines.append("[b][color=#%s]%s[/color][/b]" % [c, display_name])
	if rarity == Rarity.RARE or rarity == Rarity.UNIQUE:
		lines.append("[color=#%s]%s[/color]" % [c, base.item_name])
	var kind := base.get_slot_name()
	if base.weapon_class != ItemBaseResource.WeaponClass.NONE:
		kind += "（%s）" % ItemBaseResource.WEAPON_CLASS_NAMES[base.weapon_class]
	lines.append("[color=#8c8c8c]%s · %s · 占格 %dx%d[/color]" % [RARITY_NAMES[rarity], kind, base.grid_size.x, base.grid_size.y])
	if final_max_damage > 0:
		var dc := blue if _damage_modified() else "ffffff"
		lines.append("伤害: [color=#%s]%d - %d[/color]" % [dc, final_min_damage, final_max_damage])
		lines.append("攻速 %.2f/秒 · 射程 %.1f 米" % [base.attack_speed, base.attack_range])
	if final_armor > 0:
		var ac := blue if _armor_modified() else "ffffff"
		lines.append("护甲: [color=#%s]%d[/color]" % [ac, final_armor])
	lines.append("[color=#8c8c8c]物品等级: %d[/color]" % item_level)
	for t in base.traits:
		lines.append("[color=#ffb060]▲ %s[/color]" % ItemBaseResource.TRAIT_DESCRIPTIONS.get(t, t))
	for a in implicits:
		lines.append(a.get_text())
	for a in affixes:
		lines.append("[color=#%s]%s[/color]" % [blue, a.get_text()])
	for tag in special_tags:
		lines.append("[color=#%s]◆ %s[/color]" % [gold, TAG_DESCRIPTIONS.get(tag, tag)])
	if unique_ref != null and not unique_ref.flavor_text.is_empty():
		lines.append("[i][color=#a08a60]%s[/color][/i]" % unique_ref.flavor_text)
	return "\n".join(lines)


func to_plain_text() -> String:
	var lines: PackedStringArray = [display_name]
	if rarity == Rarity.RARE or rarity == Rarity.UNIQUE:
		lines.append(base.item_name)
	lines.append("%s · %s" % [RARITY_NAMES[rarity], base.get_slot_name()])
	if final_max_damage > 0:
		lines.append("伤害: %d - %d" % [final_min_damage, final_max_damage])
	if final_armor > 0:
		lines.append("护甲: %d" % final_armor)
	for t in base.traits:
		lines.append("▲ " + str(ItemBaseResource.TRAIT_DESCRIPTIONS.get(t, t)))
	for a in all_rolled():
		lines.append(a.get_text())
	for tag in special_tags:
		lines.append("◆ " + str(TAG_DESCRIPTIONS.get(tag, tag)))
	return "\n".join(lines)
