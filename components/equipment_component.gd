class_name EquipmentComponent
extends Node
## 人物装备栏：10 个专属槽位 + 属性重算（基础属性 → 固定值加成 → 百分比加成）。

signal equipment_changed(slot: int, item: ItemInstance)
signal stats_recalculated(stats: CharacterStats)

enum EquipSlot { MAIN_HAND, OFF_HAND, HELMET, CHEST, GLOVES, BOOTS, BELT, RING_1, RING_2, CHIP }

const SLOT_NAMES: PackedStringArray = ["主手", "副手", "头盔", "胸甲", "手套", "靴子", "腰带", "指环 1", "指环 2", "芯片"]

## 空手时的武器数值
const UNARMED := {"min": 1.0, "max": 3.0, "speed": 1.4, "range": 1.5}

var base_stats: CharacterStats
var stats: CharacterStats
var _equipped: Dictionary = {} # EquipSlot -> ItemInstance


func setup(p_base: CharacterStats) -> void:
	base_stats = p_base
	recalculate()


## 物品基底部位 → 可放入的装备槽
static func slots_for(item: ItemInstance) -> Array[int]:
	match item.base.slot:
		ItemBaseResource.Slot.MAIN_HAND: return [EquipSlot.MAIN_HAND]
		ItemBaseResource.Slot.OFF_HAND: return [EquipSlot.OFF_HAND]
		ItemBaseResource.Slot.HELMET: return [EquipSlot.HELMET]
		ItemBaseResource.Slot.CHEST: return [EquipSlot.CHEST]
		ItemBaseResource.Slot.GLOVES: return [EquipSlot.GLOVES]
		ItemBaseResource.Slot.BOOTS: return [EquipSlot.BOOTS]
		ItemBaseResource.Slot.BELT: return [EquipSlot.BELT]
		ItemBaseResource.Slot.RING: return [EquipSlot.RING_1, EquipSlot.RING_2]
		ItemBaseResource.Slot.CHIP: return [EquipSlot.CHIP]
	return []


func can_equip(item: ItemInstance, slot: int) -> bool:
	return slot in slots_for(item)


## 默认目标槽：优先空槽（指环）
func default_slot_for(item: ItemInstance) -> int:
	var options := slots_for(item)
	for s in options:
		if not _equipped.has(s):
			return s
	return options[0] if not options.is_empty() else -1


func has_free_slot_for(item: ItemInstance) -> bool:
	for s in slots_for(item):
		if not _equipped.has(s):
			return true
	return false


func get_item(slot: int) -> ItemInstance:
	return _equipped.get(slot)


func get_equipped() -> Dictionary:
	return _equipped


func weapon() -> ItemInstance:
	return _equipped.get(EquipSlot.MAIN_HAND)


## 穿戴；返回被替换下来的物品（可能为 null）
func equip(item: ItemInstance, slot: int = -1) -> ItemInstance:
	if slot < 0:
		slot = default_slot_for(item)
	if not can_equip(item, slot):
		return item
	var previous: ItemInstance = _equipped.get(slot)
	_equipped[slot] = item
	recalculate()
	equipment_changed.emit(slot, item)
	return previous


func unequip(slot: int) -> ItemInstance:
	if not _equipped.has(slot):
		return null
	var item: ItemInstance = _equipped[slot]
	_equipped.erase(slot)
	recalculate()
	equipment_changed.emit(slot, null)
	return item


func find_slot_of(item: ItemInstance) -> int:
	for s in _equipped:
		if _equipped[s] == item:
			return s
	return -1


## 当前所有装备提供的特性 / 特效标签（含武器基底特性）
func get_all_tags() -> PackedStringArray:
	var tags := PackedStringArray()
	for item: ItemInstance in _equipped.values():
		for t in item.get_all_tags():
			if not tags.has(t):
				tags.append(t)
	return tags


func has_tag(tag: String) -> bool:
	return get_all_tags().has(tag)


## 与“当前同部位装备”的属性差值，供悬浮对比框使用
func compare_with_equipped(item: ItemInstance) -> Dictionary:
	var slot := default_slot_for(item)
	var current: ItemInstance = _equipped.get(slot)
	return {"slot": slot, "current": current}


func recalculate() -> void:
	var s := base_stats.duplicate() as CharacterStats
	var totals := {}
	var armor_from_items := 0
	var extra_dmg_flat := 0
	var extra_dmg_pct := 0
	for item: ItemInstance in _equipped.values():
		for a in item.all_rolled():
			totals[a.stat] = totals.get(a.stat, 0) + a.value
		armor_from_items += item.final_armor
		if not item.base.is_weapon():
			extra_dmg_flat += item.get_stat_total(StatTypes.Stat.DAMAGE_FLAT)
			extra_dmg_pct += item.get_stat_total(StatTypes.Stat.DAMAGE_PCT)

	# ---- 1) 固定值加成 ----
	s.strength += totals.get(StatTypes.Stat.STRENGTH, 0)
	s.dexterity += totals.get(StatTypes.Stat.DEXTERITY, 0)
	s.vitality += totals.get(StatTypes.Stat.VITALITY, 0)
	s.energy += totals.get(StatTypes.Stat.ENERGY, 0)
	s.base_life += totals.get(StatTypes.Stat.MAX_LIFE, 0)
	s.base_energy += totals.get(StatTypes.Stat.MAX_ENERGY, 0)
	s.armor += armor_from_items # 防具自身的 +护甲 / +护甲% 已折算进 final_armor
	s.radiation_resist = minf(s.radiation_resist + totals.get(StatTypes.Stat.RAD_RESIST, 0), 75.0)
	s.crit_chance += totals.get(StatTypes.Stat.CRIT_CHANCE, 0) / 100.0
	s.life_steal += totals.get(StatTypes.Stat.LIFE_STEAL, 0) / 100.0
	s.magic_find += totals.get(StatTypes.Stat.MAGIC_FIND, 0)
	s.rad_damage += totals.get(StatTypes.Stat.RAD_DAMAGE, 0)

	var w := weapon()
	if w != null:
		s.min_damage = w.final_min_damage
		s.max_damage = w.final_max_damage
		s.attack_speed = w.base.attack_speed
		s.attack_range = w.base.attack_range
	else:
		s.min_damage = UNARMED["min"]
		s.max_damage = UNARMED["max"]
		s.attack_speed = UNARMED["speed"]
		s.attack_range = UNARMED["range"]
	s.min_damage += extra_dmg_flat
	s.max_damage += extra_dmg_flat

	# ---- 2) 百分比加成 ----
	s.min_damage *= 1.0 + extra_dmg_pct / 100.0
	s.max_damage *= 1.0 + extra_dmg_pct / 100.0
	s.attack_speed *= 1.0 + totals.get(StatTypes.Stat.ATTACK_SPEED_PCT, 0) / 100.0
	s.move_speed *= 1.0 + totals.get(StatTypes.Stat.MOVE_SPEED_PCT, 0) / 100.0

	stats = s
	stats_recalculated.emit(stats)
