class_name InventoryGrid
extends RefCounted
## 纯数据层网格背包（与 UI 完全解耦）：10 列 x 4 行，物品按 base.grid_size 占格。

signal changed

var cols: int
var rows: int
var _cells: Array = []        # 长度 cols*rows，元素为 ItemInstance 或 null
var _positions: Dictionary = {} # ItemInstance -> Vector2i（左上角格）


func _init(p_cols: int = 10, p_rows: int = 4) -> void:
	cols = p_cols
	rows = p_rows
	_cells.resize(cols * rows)
	_cells.fill(null)


func get_items() -> Array:
	return _positions.keys()


func get_position_of(item: ItemInstance) -> Vector2i:
	return _positions.get(item, Vector2i(-1, -1))


func has_item(item: ItemInstance) -> bool:
	return _positions.has(item)


func get_item_at(cell: Vector2i) -> ItemInstance:
	if cell.x < 0 or cell.y < 0 or cell.x >= cols or cell.y >= rows:
		return null
	return _cells[cell.y * cols + cell.x]


## 越界与重叠检测（ignore：移动自身时忽略自己占的格）
func can_place_item(item: ItemInstance, grid_pos: Vector2i, ignore: ItemInstance = null) -> bool:
	var size := item.base.grid_size
	if grid_pos.x < 0 or grid_pos.y < 0 or grid_pos.x + size.x > cols or grid_pos.y + size.y > rows:
		return false
	for y in size.y:
		for x in size.x:
			var occupant: ItemInstance = _cells[(grid_pos.y + y) * cols + grid_pos.x + x]
			if occupant != null and occupant != ignore:
				return false
	return true


func place_item(item: ItemInstance, grid_pos: Vector2i) -> bool:
	if not can_place_item(item, grid_pos, item):
		return false
	if _positions.has(item):
		_clear_cells(item)
	_fill_cells(item, grid_pos)
	changed.emit()
	return true


## 自动寻找空位：按列优先扫描（暗黑2 的拾取习惯）
func auto_insert(item: ItemInstance) -> bool:
	var size := item.base.grid_size
	for x in cols - size.x + 1:
		for y in rows - size.y + 1:
			if can_place_item(item, Vector2i(x, y)):
				_fill_cells(item, Vector2i(x, y))
				changed.emit()
				return true
	return false


func has_room_for(item: ItemInstance) -> bool:
	var size := item.base.grid_size
	for x in cols - size.x + 1:
		for y in rows - size.y + 1:
			if can_place_item(item, Vector2i(x, y)):
				return true
	return false


func remove_item(item: ItemInstance) -> bool:
	if not _positions.has(item):
		return false
	_clear_cells(item)
	changed.emit()
	return true


## 抓取 / 交换：把 item 放到 grid_pos，若恰好压住一件物品则返回被替换下来的那件
func swap_item(item: ItemInstance, grid_pos: Vector2i) -> ItemInstance:
	var size := item.base.grid_size
	if grid_pos.x < 0 or grid_pos.y < 0 or grid_pos.x + size.x > cols or grid_pos.y + size.y > rows:
		return item
	var blockers := {}
	for y in size.y:
		for x in size.x:
			var occ: ItemInstance = _cells[(grid_pos.y + y) * cols + grid_pos.x + x]
			if occ != null and occ != item:
				blockers[occ] = true
	if blockers.size() > 1:
		return item # 压住多件，无法交换
	var displaced: ItemInstance = blockers.keys()[0] if blockers.size() == 1 else null
	if displaced != null:
		_clear_cells(displaced)
	if _positions.has(item):
		_clear_cells(item)
	_fill_cells(item, grid_pos)
	changed.emit()
	return displaced


func _fill_cells(item: ItemInstance, grid_pos: Vector2i) -> void:
	var size := item.base.grid_size
	for y in size.y:
		for x in size.x:
			_cells[(grid_pos.y + y) * cols + grid_pos.x + x] = item
	_positions[item] = grid_pos


func _clear_cells(item: ItemInstance) -> void:
	var pos: Vector2i = _positions[item]
	var size := item.base.grid_size
	for y in size.y:
		for x in size.x:
			var idx := (pos.y + y) * cols + pos.x + x
			if _cells[idx] == item:
				_cells[idx] = null
	_positions.erase(item)
