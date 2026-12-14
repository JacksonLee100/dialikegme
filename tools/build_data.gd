extends SceneTree
## 数据资源生成工具：生成 data/ 下的全部 .tres（角色属性 / 装备基底 / 词缀 / 暗金）。
## 装备基底依据 Wasteland_ARPG_Concept_Art_Pack 的武器分级表与防具分级表。
## 用法：godot --headless --path . --script res://tools/build_data.gd
## （需先运行 tools/build_art.gd 生成模型）

const S := StatTypes.Stat
const SL := ItemBaseResource.Slot
const WC := ItemBaseResource.WeaponClass

const MODELS := "res://art/models/"


func _init() -> void:
	_clear_dir("res://data/items/bases")
	_clear_dir("res://data/items/uniques")
	_clear_dir("res://data/stats")
	_build_stats()
	var bases := _build_bases()
	_build_affixes()
	_build_uniques(bases)
	print("[build_data] done")
	quit()


func _clear_dir(path: String) -> void:
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".tres"):
			DirAccess.remove_absolute(path.path_join(f))


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("保存失败 %s (%d)" % [path, err])
	else:
		print("  saved ", path)


# ------------------------------------------------------------------

func _stats(file: String, props: Dictionary) -> void:
	var s := CharacterStats.new()
	for k in props:
		s.set(k, props[k])
	_save(s, "res://data/stats/%s.tres" % file)


func _build_stats() -> void:
	# 玩家基础属性（不含装备；伤害 / 攻速 / 射程由武器决定）
	_stats("player_stats", {
		"display_name": "废土机械师", "level": 1, "strength": 20, "dexterity": 20, "vitality": 25, "energy": 15,
		"base_life": 70.0, "life_per_vitality": 2.0, "base_energy": 20.0, "life_regen": 1.5, "energy_regen": 3.0,
		"armor": 5.0, "radiation_resist": 0.0, "crit_chance": 0.06,
		"min_damage": 1.0, "max_damage": 3.0, "attack_speed": 1.4, "attack_range": 1.5,
		"move_speed": 6.0, "magic_find": 60.0,
	})
	# 下水道变异爬虫：快、脆、撕咬带少量酸毒
	_stats("crawler_stats", {
		"display_name": "下水道变异爬虫", "level": 1, "strength": 5, "vitality": 5, "base_life": 24.0, "armor": 3.0,
		"crit_chance": 0.03, "min_damage": 2.0, "max_damage": 5.0, "attack_speed": 1.1, "attack_range": 1.4,
		"move_speed": 4.6, "radiation_ratio": 0.3,
	})
	# 辐射管道行尸：慢、肉、酸液攻击（60% 辐射伤害 → 辐射抗性有用）
	_stats("mutant_stats", {
		"display_name": "辐射管道行尸", "level": 3, "strength": 30, "vitality": 20, "base_life": 75.0, "armor": 18.0,
		"crit_chance": 0.05, "min_damage": 6.0, "max_damage": 12.0, "attack_speed": 0.6, "attack_range": 2.0,
		"move_speed": 2.8, "radiation_ratio": 0.6,
	})
	# 失控排污重型机甲“清道夫-IV型”：精英头目
	_stats("mech_stats", {
		"display_name": "清道夫-IV型", "level": 5, "strength": 40, "vitality": 60, "base_life": 420.0, "armor": 70.0,
		"radiation_resist": 30.0, "crit_chance": 0.08, "min_damage": 14.0, "max_damage": 26.0, "attack_speed": 0.5,
		"attack_range": 2.9, "move_speed": 2.4, "radiation_ratio": 0.35,
	})


# ------------------------------------------------------------------

func _implicit(pairs: Array) -> Array[RolledAffix]:
	var out: Array[RolledAffix] = []
	for p in pairs:
		out.append(RolledAffix.create(null, p[0], p[1]))
	return out


func _base(id: String, props: Dictionary) -> ItemBaseResource:
	var r := ItemBaseResource.new()
	r.id = StringName(id)
	for k in props:
		match k:
			"model":
				r.model_scene = load(MODELS + props[k] + ".tscn")
			"implicit":
				r.implicit_stats = _implicit(props[k])
			"traits":
				r.traits = PackedStringArray(props[k])
			_:
				r.set(k, props[k])
	_save(r, "res://data/items/bases/%s.tres" % id)
	return r


func _build_bases() -> Dictionary:
	var d := {}
	# ---- 武器（概念图：① 铝热喷火管钳 ② 改装栓动步枪 ③ 旧世界脉冲枪）----
	d["crowbar"] = _base("crowbar", {"item_name": "撬棍", "slot": SL.MAIN_HAND, "grid_size": Vector2i(1, 3), "quality_level": 1,
		"damage_range": Vector2i(4, 9), "weapon_class": WC.MELEE, "attack_speed": 1.6, "attack_range": 1.8, "model": "weapons/crowbar", "drop_weight": 12})
	d["thermite_wrench"] = _base("thermite_wrench", {"item_name": "铝热喷火管钳", "slot": SL.MAIN_HAND, "grid_size": Vector2i(1, 3), "quality_level": 3,
		"damage_range": Vector2i(7, 15), "weapon_class": WC.MELEE, "attack_speed": 1.25, "attack_range": 2.0, "traits": ["THERMITE_BURN"],
		"model": "weapons/thermite_wrench", "drop_weight": 9})
	d["scrap_pistol"] = _base("scrap_pistol", {"item_name": "拼装手枪", "slot": SL.MAIN_HAND, "grid_size": Vector2i(1, 2), "quality_level": 2,
		"damage_range": Vector2i(3, 8), "weapon_class": WC.RANGED, "attack_speed": 2.1, "attack_range": 9.0, "projectile_speed": 32.0,
		"projectile_color": Color(1.0, 0.7, 0.3), "model": "weapons/scrap_pistol", "drop_weight": 10})
	d["scrap_rifle"] = _base("scrap_rifle", {"item_name": "改装栓动步枪", "slot": SL.MAIN_HAND, "grid_size": Vector2i(2, 4), "quality_level": 5,
		"damage_range": Vector2i(12, 26), "weapon_class": WC.RANGED, "attack_speed": 0.85, "attack_range": 13.0, "projectile_speed": 48.0,
		"projectile_color": Color(1.0, 0.55, 0.15), "traits": ["PIERCE", "HEAVY_KNOCKBACK"], "model": "weapons/scrap_rifle", "drop_weight": 7})
	d["pulse_rifle"] = _base("pulse_rifle", {"item_name": "旧世界脉冲枪", "slot": SL.MAIN_HAND, "grid_size": Vector2i(2, 4), "quality_level": 8,
		"damage_range": Vector2i(9, 19), "weapon_class": WC.RANGED, "attack_speed": 1.35, "attack_range": 11.0, "projectile_speed": 36.0,
		"projectile_color": Color(0.0, 0.9, 1.0), "traits": ["EMP_CHAIN"], "model": "weapons/pulse_rifle", "drop_weight": 5})
	# ---- 副手 ----
	d["riot_shield"] = _base("riot_shield", {"item_name": "防暴盾", "slot": SL.OFF_HAND, "grid_size": Vector2i(2, 3), "quality_level": 2,
		"armor_range": Vector2i(12, 20), "model": "weapons/riot_shield", "lay_flat_on_ground": true, "wearable_visual": true, "drop_weight": 7})
	# ---- 胸甲（概念图：普通 缝补防化服 / 稀有 军用防暴外骨骼 / 暗金 旧世界圣盾动力甲）----
	d["scrap_hazmat"] = _base("scrap_hazmat", {"item_name": "缝补防化服", "slot": SL.CHEST, "grid_size": Vector2i(2, 3), "quality_level": 1,
		"armor_range": Vector2i(8, 16), "implicit": [[S.RAD_RESIST, 15]], "model": "armor/scrap_hazmat", "lay_flat_on_ground": true, "wearable_visual": true, "drop_weight": 10})
	d["riot_exo"] = _base("riot_exo", {"item_name": "军用防暴外骨骼", "slot": SL.CHEST, "grid_size": Vector2i(2, 3), "quality_level": 4,
		"armor_range": Vector2i(24, 40), "implicit": [[S.STRENGTH, 8]], "model": "armor/riot_exo", "lay_flat_on_ground": true, "wearable_visual": true, "drop_weight": 7})
	d["relic_exo"] = _base("relic_exo", {"item_name": "旧世界圣盾动力甲", "slot": SL.CHEST, "grid_size": Vector2i(2, 3), "quality_level": 8,
		"armor_range": Vector2i(42, 64), "implicit": [[S.MAX_ENERGY, 25], [S.RAD_RESIST, 10]], "model": "armor/relic_exo", "lay_flat_on_ground": true, "wearable_visual": true, "drop_weight": 4})
	# ---- 头盔 ----
	d["gas_mask_hood"] = _base("gas_mask_hood", {"item_name": "防毒面具兜帽", "slot": SL.HELMET, "grid_size": Vector2i(2, 2), "quality_level": 1,
		"armor_range": Vector2i(3, 7), "implicit": [[S.RAD_RESIST, 10]], "model": "armor/gas_mask_hood", "lay_flat_on_ground": true, "wearable_visual": true, "drop_weight": 10})
	d["riot_helmet"] = _base("riot_helmet", {"item_name": "防暴战斗头盔", "slot": SL.HELMET, "grid_size": Vector2i(2, 2), "quality_level": 4,
		"armor_range": Vector2i(10, 16), "model": "armor/riot_helmet", "lay_flat_on_ground": true, "wearable_visual": true, "drop_weight": 7})
	d["relic_helm"] = _base("relic_helm", {"item_name": "圣盾头盔", "slot": SL.HELMET, "grid_size": Vector2i(2, 2), "quality_level": 8,
		"armor_range": Vector2i(16, 25), "implicit": [[S.CRIT_CHANCE, 3]], "model": "armor/relic_helm", "lay_flat_on_ground": true, "wearable_visual": true, "drop_weight": 4})
	# ---- 小件 ----
	d["tactical_gloves"] = _base("tactical_gloves", {"item_name": "战术手套", "slot": SL.GLOVES, "grid_size": Vector2i(2, 2), "quality_level": 1,
		"armor_range": Vector2i(2, 5), "model": "armor/gloves", "drop_weight": 9})
	d["combat_boots"] = _base("combat_boots", {"item_name": "军靴", "slot": SL.BOOTS, "grid_size": Vector2i(2, 2), "quality_level": 1,
		"armor_range": Vector2i(2, 6), "model": "armor/boots", "drop_weight": 9})
	d["ammo_belt"] = _base("ammo_belt", {"item_name": "弹药腰带", "slot": SL.BELT, "grid_size": Vector2i(2, 1), "quality_level": 1,
		"armor_range": Vector2i(2, 4), "model": "armor/ammo_belt", "drop_weight": 8})
	d["rad_ring"] = _base("rad_ring", {"item_name": "辐射指环", "slot": SL.RING, "grid_size": Vector2i(1, 1), "quality_level": 1,
		"model": "trinkets/rad_ring", "drop_weight": 6})
	d["tactical_chip"] = _base("tactical_chip", {"item_name": "战术芯片", "slot": SL.CHIP, "grid_size": Vector2i(1, 1), "quality_level": 2,
		"model": "trinkets/tactical_chip", "drop_weight": 6})
	return d


# ------------------------------------------------------------------

func _mask(slots: Array) -> int:
	var m := 0
	for s in slots:
		m |= 1 << int(s)
	return m


func _affix(id: String, type: int, name: String, stat: int, lo: int, hi: int, slots: Array, req_lvl: int = 1, weight: int = 10, text: String = "") -> void:
	var a := AffixResource.new()
	a.id = StringName(id)
	a.affix_type = type as AffixResource.AffixType
	a.name_text = name
	a.stat_text = text if not text.is_empty() else StatTypes.DEFAULT_FORMATS[stat]
	a.stat = stat as StatTypes.Stat
	a.min_val = lo
	a.max_val = hi
	a.required_level = req_lvl
	a.allowed_slots = _mask(slots)
	a.weight = weight
	_save(a, "res://data/items/affixes/%s.tres" % id)


func _build_affixes() -> void:
	var P := AffixResource.AffixType.PREFIX
	var X := AffixResource.AffixType.SUFFIX
	var weapon := [SL.MAIN_HAND]
	var armor := [SL.OFF_HAND, SL.HELMET, SL.CHEST, SL.GLOVES, SL.BOOTS, SL.BELT]
	var jewelry := [SL.RING, SL.CHIP]
	var all_slots := [SL.MAIN_HAND, SL.OFF_HAND, SL.HELMET, SL.CHEST, SL.GLOVES, SL.BOOTS, SL.BELT, SL.RING, SL.CHIP]

	# ---- 前缀 ----
	_affix("p_overload", P, "过载的", S.DAMAGE_PCT, 20, 65, weapon)
	_affix("p_serrated", P, "锯齿的", S.DAMAGE_FLAT, 2, 9, weapon + jewelry)
	_affix("p_irradiated", P, "辐射的", S.RAD_DAMAGE, 3, 14, weapon + jewelry, 3)
	_affix("p_plated", P, "装甲的", S.ARMOR_PCT, 15, 60, armor)
	_affix("p_reinforced", P, "加固的", S.ARMOR_FLAT, 5, 30, armor)
	_affix("p_leadlined", P, "铅衬的", S.RAD_RESIST, 8, 30, armor + jewelry)
	_affix("p_scavenger", P, "拾荒者的", S.MAGIC_FIND, 5, 25, [SL.HELMET, SL.GLOVES, SL.BOOTS] + jewelry, 2, 6)
	_affix("p_adrenal", P, "肾上腺的", S.MAX_ENERGY, 5, 30, [SL.HELMET, SL.CHEST] + jewelry)
	# ---- 后缀 ----
	_affix("s_bear", X, "巨熊之力", S.STRENGTH, 2, 15, all_slots)
	_affix("s_viper", X, "毒蛇之敏", S.DEXTERITY, 2, 15, all_slots)
	_affix("s_mutant", X, "变异者之躯", S.VITALITY, 2, 15, all_slots)
	_affix("s_reactor", X, "反应堆之能", S.ENERGY, 2, 15, [SL.HELMET, SL.CHEST] + jewelry)
	_affix("s_whale", X, "巨鲸之命", S.MAX_LIFE, 10, 60, armor + jewelry)
	_affix("s_haste", X, "疾风之速", S.ATTACK_SPEED_PCT, 10, 30, weapon + [SL.GLOVES])
	_affix("s_precision", X, "鹰眼之准", S.CRIT_CHANCE, 3, 12, weapon + jewelry + [SL.GLOVES])
	_affix("s_leech", X, "吸血者之牙", S.LIFE_STEAL, 3, 8, weapon + [SL.RING], 2)
	_affix("s_runner", X, "疾行者之步", S.MOVE_SPEED_PCT, 10, 30, [SL.BOOTS])


# ------------------------------------------------------------------

func _unique(id: String, name: String, base: ItemBaseResource, req: int, stats: Array, tags: PackedStringArray, flavor: String) -> void:
	var u := UniqueItemResource.new()
	u.id = StringName(id)
	u.unique_name = name
	u.base = base
	u.required_level = req
	u.fixed_stats = _implicit(stats)
	u.special_tags = tags
	u.flavor_text = flavor
	_save(u, "res://data/items/uniques/%s.tres" % id)


func _build_uniques(b: Dictionary) -> void:
	_unique("u_chernobyl_heart", "切尔诺之心", b["tactical_chip"], 2,
		[[S.ENERGY, 20], [S.RAD_RESIST, 25], [S.MAX_LIFE, 40], [S.CRIT_CHANCE, 6]],
		PackedStringArray(["ON_HIT_EMP_NOVA"]), "它仍在跳动，在铅盒里也一样。")
	_unique("u_sewer_king_fang", "下水道之王的獠牙", b["thermite_wrench"], 3,
		[[S.DAMAGE_PCT, 150], [S.DAMAGE_FLAT, 8], [S.LIFE_STEAL, 6], [S.ATTACK_SPEED_PCT, 20]],
		PackedStringArray(["BLEED_ON_CRIT"]), "王冠早已锈蚀，獠牙依旧滚烫。")
	_unique("u_ash_saint_suit", "灰烬圣徒防化服", b["scrap_hazmat"], 2,
		[[S.ARMOR_PCT, 120], [S.RAD_RESIST, 45], [S.MAX_LIFE, 60], [S.VITALITY, 10]],
		PackedStringArray(["RADIATION_AURA"]), "他们在辐射雨中祈祷，从未摘下面罩。")
	_unique("u_doom_herald", "末日信使", b["pulse_rifle"], 6,
		[[S.DAMAGE_PCT, 180], [S.CRIT_CHANCE, 12], [S.DEXTERITY, 15]],
		PackedStringArray(["ON_CRIT_ARC_DISCHARGE"]), "最后一条广播：\"不要回头。\"")
	_unique("u_rat_lord_boots", "鼠王的逃亡之靴", b["combat_boots"], 1,
		[[S.MOVE_SPEED_PCT, 30], [S.MAGIC_FIND, 40], [S.DEXTERITY, 10], [S.ARMOR_FLAT, 15]],
		PackedStringArray(["SCAVENGER_SENSE"]), "跑得快的人，才能捡到最多的东西。")
	_unique("u_last_vigil", "圣盾·最后的守望", b["relic_exo"], 6,
		[[S.ARMOR_PCT, 90], [S.MAX_LIFE, 80], [S.RAD_RESIST, 30], [S.LIFE_STEAL, 4]],
		PackedStringArray(["ON_HIT_EMP_NOVA"]), "护盾发生器仍记得它守护过的城市。")
