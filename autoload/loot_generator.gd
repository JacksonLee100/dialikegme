extends Node
## 战利品生成工厂（Autoload: LootGenerator）
## 启动时扫描 data/items 下的 .tres 资源，按怪物等级与 MF 值生成 ItemInstance。

const BASES_DIR := "res://data/items/bases"
const AFFIXES_DIR := "res://data/items/affixes"
const UNIQUES_DIR := "res://data/items/uniques"

const RARE_NAME_FIRST: PackedStringArray = ["锈蚀", "死寂", "灰烬", "毒雾", "裂骨", "钢魂", "辐光", "废铁", "哀嚎", "黑雨", "焦土", "寒鸦", "腐肉", "断电"]
const RARE_NAME_SECOND: PackedStringArray = ["獠牙", "低语", "残响", "印记", "之握", "护符", "咆哮", "遗骸", "誓约", "尖啸", "之心", "利爪", "裹尸布", "引信"]

const MAGIC_DROP_BASE := 0.30
const RARE_DROP_BASE := 0.08
const UNIQUE_DROP_BASE := 0.02

@export var base_drop_chance: float = 0.6
@export var champion_extra_rolls: int = 2

var bases: Array[ItemBaseResource] = []
var affixes: Array[AffixResource] = []
var uniques: Array[UniqueItemResource] = []
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	for r in _load_resources(BASES_DIR):
		if r is ItemBaseResource:
			bases.append(r)
	for r in _load_resources(AFFIXES_DIR):
		if r is AffixResource:
			affixes.append(r)
	for r in _load_resources(UNIQUES_DIR):
		if r is UniqueItemResource:
			uniques.append(r)
	print("[LootGenerator] 基底 %d / 词缀 %d / 暗金 %d" % [bases.size(), affixes.size(), uniques.size()])


func _load_resources(dir_path: String) -> Array[Resource]:
	var out: Array[Resource] = []
	for f in DirAccess.get_files_at(dir_path):
		var fname := f.trim_suffix(".remap") # 导出后资源会带 .remap 后缀
		if not (fname.ends_with(".tres") or fname.ends_with(".res")):
			continue
		var res := load(dir_path.path_join(fname))
		if res != null:
			out.append(res)
	return out


# ------------------------------------------------------------------
# 对外接口
# ------------------------------------------------------------------

## 怪物死亡时调用：返回 0~N 件物品
func roll_monster_drops(monster_level: int, magic_find: float, is_champion: bool) -> Array[ItemInstance]:
	var result: Array[ItemInstance] = []
	var rolls := 1 + (champion_extra_rolls if is_champion else 0)
	for i in rolls:
		var chance := 1.0 if is_champion else base_drop_chance
		if rng.randf() > chance:
			continue
		var item := generate_item(monster_level, magic_find)
		if item != null:
			result.append(item)
	return result


## MF 收益递减：越高的稀有度，MF 的边际收益越低（参考暗黑2）
func roll_rarity(item_level: int, magic_find: float) -> ItemInstance.Rarity:
	var mf := maxf(magic_find, 0.0)
	var mf_rare := mf * 600.0 / (mf + 600.0)
	var mf_unique := mf * 250.0 / (mf + 250.0)
	var p_unique := UNIQUE_DROP_BASE * (1.0 + mf_unique / 100.0) + item_level * 0.0008
	var p_rare := RARE_DROP_BASE * (1.0 + mf_rare / 100.0) + item_level * 0.003
	var p_magic := MAGIC_DROP_BASE * (1.0 + mf / 100.0)
	if rng.randf() < p_unique:
		return ItemInstance.Rarity.UNIQUE
	if rng.randf() < p_rare:
		return ItemInstance.Rarity.RARE
	if rng.randf() < p_magic:
		return ItemInstance.Rarity.MAGIC
	return ItemInstance.Rarity.NORMAL


func generate_item(item_level: int, magic_find: float, forced_rarity: int = -1) -> ItemInstance:
	var rarity: int = forced_rarity if forced_rarity >= 0 else roll_rarity(item_level, magic_find)
	if rarity == ItemInstance.Rarity.UNIQUE:
		var unique_item := _generate_unique(item_level)
		if unique_item != null:
			return unique_item
		rarity = ItemInstance.Rarity.RARE # 没有符合条件的暗金 → 降级为稀有

	var base := _pick_base(item_level)
	if base == null:
		return null
	var item := ItemInstance.new()
	item.base = base
	item.item_level = item_level
	item.rarity = rarity as ItemInstance.Rarity
	item.roll_base_values(rng)
	match rarity:
		ItemInstance.Rarity.MAGIC:
			_roll_magic_affixes(item)
		ItemInstance.Rarity.RARE:
			_roll_rare_affixes(item)
	item.finalize()
	return item


func find_base(base_id: StringName) -> ItemBaseResource:
	for b in bases:
		if b.id == base_id:
			return b
	return null


## 指定基底与稀有度生成物品（开局装备 / 调试用）
func create_item(base_id: StringName, rarity: int = ItemInstance.Rarity.NORMAL, item_level: int = 1) -> ItemInstance:
	var base := find_base(base_id)
	if base == null:
		push_warning("未知基底: %s" % base_id)
		return null
	var item := ItemInstance.new()
	item.base = base
	item.item_level = item_level
	item.rarity = rarity as ItemInstance.Rarity
	item.roll_base_values(rng)
	match rarity:
		ItemInstance.Rarity.MAGIC:
			_roll_magic_affixes(item)
		ItemInstance.Rarity.RARE:
			_roll_rare_affixes(item)
	item.finalize()
	return item


# ------------------------------------------------------------------
# 内部实现
# ------------------------------------------------------------------

func _pick_base(item_level: int) -> ItemBaseResource:
	var pool: Array = bases.filter(func(b: ItemBaseResource) -> bool: return b.quality_level <= item_level + 3)
	if pool.is_empty():
		pool = bases.duplicate()
	return _weighted_pick(pool, func(b: ItemBaseResource) -> int: return b.drop_weight)


## 蓝装：1~2 条词缀（最多 1 前缀 + 1 后缀）
func _roll_magic_affixes(item: ItemInstance) -> void:
	match rng.randi_range(0, 2):
		0:
			_add_random_affix(item, AffixResource.AffixType.PREFIX)
		1:
			_add_random_affix(item, AffixResource.AffixType.SUFFIX)
		_:
			_add_random_affix(item, AffixResource.AffixType.PREFIX)
			_add_random_affix(item, AffixResource.AffixType.SUFFIX)
	if item.affixes.is_empty(): # 该部位前缀池为空时兜底
		_add_random_affix(item, AffixResource.AffixType.SUFFIX)


## 黄装：3~6 条不重复词缀（最多 3 前缀 + 3 后缀）+ 末世复合名称
func _roll_rare_affixes(item: ItemInstance) -> void:
	var total := rng.randi_range(3, 6)
	var prefix_count := rng.randi_range(maxi(0, total - 3), mini(3, total))
	var suffix_count := total - prefix_count
	for i in prefix_count:
		if not _add_random_affix(item, AffixResource.AffixType.PREFIX):
			suffix_count += 1 # 前缀池耗尽，用后缀补足
	for i in suffix_count:
		if item.affixes.size() >= 6:
			break
		_add_random_affix(item, AffixResource.AffixType.SUFFIX)
	item.rare_name = RARE_NAME_FIRST[rng.randi() % RARE_NAME_FIRST.size()] + RARE_NAME_SECOND[rng.randi() % RARE_NAME_SECOND.size()]


func _add_random_affix(item: ItemInstance, affix_type: AffixResource.AffixType) -> bool:
	var used_ids := {}
	var used_stats := {}
	var type_count := 0
	for a in item.affixes:
		if a.affix != null:
			used_ids[a.affix.id] = true
			if a.affix.affix_type == affix_type:
				type_count += 1
		used_stats[a.stat] = true
	if type_count >= 3:
		return false
	var pool: Array = affixes.filter(func(af: AffixResource) -> bool:
		return af.affix_type == affix_type \
			and af.allows_slot(item.base.slot) \
			and af.required_level <= item.item_level \
			and not used_ids.has(af.id) \
			and not used_stats.has(af.stat))
	if pool.is_empty():
		return false
	var chosen: AffixResource = _weighted_pick(pool, func(af: AffixResource) -> int: return af.weight)
	item.affixes.append(RolledAffix.create(chosen, chosen.stat, chosen.roll_value(rng)))
	return true


## 暗金：加载预设的固定属性与特效标签
func _generate_unique(item_level: int) -> ItemInstance:
	var pool: Array = uniques.filter(func(u: UniqueItemResource) -> bool: return u.required_level <= item_level + 6 and u.base != null)
	if pool.is_empty():
		return null
	var u: UniqueItemResource = _weighted_pick(pool, func(x: UniqueItemResource) -> int: return x.weight)
	var item := ItemInstance.new()
	item.base = u.base
	item.unique_ref = u
	item.rarity = ItemInstance.Rarity.UNIQUE
	item.item_level = item_level
	item.roll_base_values(rng)
	for fixed in u.fixed_stats:
		item.affixes.append(RolledAffix.create(null, fixed.stat, fixed.value))
	item.special_tags = u.special_tags.duplicate()
	item.finalize()
	return item


func _weighted_pick(pool: Array, weight_fn: Callable) -> Variant:
	var total := 0
	for entry in pool:
		total += maxi(int(weight_fn.call(entry)), 0)
	if total <= 0:
		return pool[rng.randi() % pool.size()]
	var roll := rng.randi_range(1, total)
	for entry in pool:
		roll -= maxi(int(weight_fn.call(entry)), 0)
		if roll <= 0:
			return entry
	return pool.back()
