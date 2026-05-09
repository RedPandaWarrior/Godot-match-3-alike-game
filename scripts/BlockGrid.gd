extends Node

signal level_cleared
signal level_deadlock

@onready var background_image: TextureRect = $"../BackgroundImage"
@onready var block_grid: Node = $"."
@onready var game_manager: Node = $"../../../../GameManager"

enum BLOCK_COLOR { EMPTY, RED, GREEN, BLUE }
const color_map = {
	BLOCK_COLOR.RED: Color("ff3b2c"),
	BLOCK_COLOR.BLUE: Color("2561ff"),
	BLOCK_COLOR.GREEN: Color("00be3a"),
}
const ROWS: int = 16
const COLS: int = 9
const ELIMINATE_SIZE: int = 3
const NEIGHBORS = [Vector2i(-1,0),Vector2i(+1,0),Vector2i(0,-1),Vector2i(0,+1)]

var grid_data: Array = []
var grid_views: Array = []
var selected_list: Array = []
var block_width: float = 0
var block_height: float = 0
var is_dragging: bool = false
var generated_blocks_size:int = randi_range(3,4)
var grid_origin: Vector2

func _ready():
	await get_tree().process_frame  #要不生成grid错位
	grid_origin = background_image.global_position
	block_width = background_image.size.x/COLS
	block_height = background_image.size.y/ROWS
	game_manager.reset_level.connect(set_up_game_area)
	
	set_up_game_area()
	

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			is_dragging = true
			on_press(event.position)
		else:
			is_dragging = false
			on_release()
			
	if event is InputEventMouseMotion and is_dragging:
		on_drag(event.position)

func on_drag(pos:Vector2):
	var col:int = (pos.x - grid_origin.x)/block_width
	var row:int = (pos.y - grid_origin.y)/block_height
	if (is_selectable(col, row) and is_same_color(col,row) and 
		is_neighbor(col,row) and Vector2i(col,row) not in selected_list):
		selected_list.append(Vector2i(col,row))
		grid_views[col][row].modulate = Color(1.5, 1.5, 1.5)

func is_same_color(col:int,row:int)->bool:
	if selected_list.size() == 0: return false
	var c:int = selected_list[0].x
	var r:int = selected_list[0].y
	return grid_data[col][row] == grid_data[c][r]

func is_neighbor(col:int, row:int)->bool:
	if selected_list.is_empty(): return false
	for cell in selected_list:
		var distance:int = abs(col-cell.x) + abs(row-cell.y)
		if distance == 1:
			return true
	return false
	
func set_up_game_area():
	build_block_grid()
	generate_blocks_color()
	spawn_block_views()
	
func build_block_grid():
	grid_data.clear()
	for c in range(COLS): # 处理下落逻辑时,grid_data[col][row]比grid[row][col]更方便; 数据结构和展示形式是可以分开的
		var row = []
		for r in range(ROWS): 
			row.append(BLOCK_COLOR.EMPTY)
		grid_data.append(row)

func generate_blocks_color():
	for c in range(COLS):
		for r in range(ROWS):
			if grid_data[c][r] != BLOCK_COLOR.EMPTY:
				continue
			var color:int = randi_range(1,3) as BLOCK_COLOR
			flood_fill(Vector2i(c,r),color,generated_blocks_size) # BFS
			
func flood_fill(seed:Vector2i,color:int,fill_size:int):
	var queue:Array = [seed]
	var filled:int = 0
	while queue.size() > 0 and filled < fill_size:
		var idx = randi() % queue.size()
		var cell = queue[idx]
		queue.remove_at(idx)
		
		if grid_data[cell.x][cell.y] != BLOCK_COLOR.EMPTY:
			continue
			
		grid_data[cell.x][cell.y] = color
		filled += 1
		
		for offset in NEIGHBORS:
			var neighbor:Vector2i = cell + offset
			if is_valid_empty(neighbor):
				queue.append(neighbor)
				
func is_valid_empty(cell:Vector2i)->bool:
	if (cell.x >= 0 and cell.x < COLS and
		cell.y >=0 and cell.y < ROWS and
		grid_data[cell.x][cell.y] == BLOCK_COLOR.EMPTY):
		return true
	return false	
	
func spawn_block_views():
	clear_views()
	for c in range(COLS):
		var x = floor(c * block_width)
		var x_next = floor((c + 1) * block_width)
		var w = x_next - x
		var view_row = []
		for r in range(ROWS):
			var y = floor(r * block_height)
			var y_next = floor((r + 1) * block_height)
			var h = y_next - y
			
			var block = Panel.new()
			var style = StyleBoxFlat.new()
			style.bg_color = color_map[grid_data[c][r]]
			style.set_border_width_all(1)
			style.set_corner_radius_all(1)
			style.border_color = Color(0, 0, 0, 1)
			block.add_theme_stylebox_override('panel',style)
			block.position = grid_origin + Vector2(x, y)
			block.size = Vector2(w, h)
			
			block_grid.add_child(block) #添加进节点树
			view_row.append(block)
		grid_views.append(view_row)

func on_press(pos:Vector2):
	var col:int = (pos.x-grid_origin.x)/block_width
	var row:int = (pos.y-grid_origin.y)/block_height
	if is_selectable(col,row): 
		selected_list.append(Vector2i(col,row))
		grid_views[col][row].modulate = Color(1.5, 1.5, 1.5)
		#clear_all_blocks()
		
func find_connected_blocks(start:Vector2i)->Array:
	var color:int = grid_data[start.x][start.y]
	var res:Array = [start]
	var queue:Array = [start]
	var visited:Dictionary = {start:true}
	
	while queue.size() > 0:
		var cell:Vector2i = queue.pop_front()
		for offset in NEIGHBORS:
			var neighbor = cell + offset
			if (neighbor in visited or 
				not is_selectable(neighbor.x,neighbor.y) or 
				grid_data[neighbor.x][neighbor.y] != color): 
				continue
			else:
				visited[neighbor] = true
				res.append(neighbor)
				queue.append(neighbor)
	return res
	
func on_release():
	for cell in selected_list:
		if grid_views[cell.x][cell.y] != null:
			grid_views[cell.x][cell.y].modulate = Color(1,1,1)
	if selected_list.size() >= ELIMINATE_SIZE:
		eliminate_block()
		await apply_gravity()
	selected_list.clear()
	detect_game_state()
	
func clear_views():
	for col in grid_views:
		for view in col:
			if view != null:
				view.queue_free()
	grid_views.clear()
				
func clear_all_blocks():
	selected_list.clear()
	for c in range(COLS):
		for r in range(ROWS):
			selected_list.append(Vector2i(c,r))
			
func detect_game_state():
	if is_grid_empty():
		level_cleared.emit()
		return
	if is_deadlock():
		level_deadlock.emit()
		return
		
func is_selectable(col:int,row:int)->bool:
	if (col < 0 or col >= COLS or row < 0  or row >= ROWS or
		grid_data[col][row] == BLOCK_COLOR.EMPTY):
		return false
	return true
	 
func eliminate_block():
	for cell in selected_list:
		grid_data[cell.x][cell.y] = BLOCK_COLOR.EMPTY
		if grid_views[cell.x][cell.y] != null:
			grid_views[cell.x][cell.y].queue_free() #free是下一帧销毁，所以紧接赋值null，避免错误引用
			grid_views[cell.x][cell.y] = null

func apply_gravity():
	var tween:Tween = create_tween()
	tween.set_parallel(true)
	var has_animation:bool = false
	
	# 双指针法: target,r
	for c in range(COLS):
		var target:int = ROWS-1
		for r in range(ROWS-1,-1,-1):
			if grid_data[c][r] == BLOCK_COLOR.EMPTY: #如果是空的，t不变
				continue
			if target != r:
				grid_data[c][target] = grid_data[c][r]
				grid_views[c][target] = grid_views[c][r]
				
				if grid_views[c][target] != null:
					var new_y = int(target * block_height)   # int() 自动 floor
					tween.tween_property(
						grid_views[c][target],
						"position:y",
						grid_origin.y + new_y,
						0.25
					).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					has_animation = true
				grid_data[c][r] = BLOCK_COLOR.EMPTY
				grid_views[c][r] = null
			target -= 1
			
	if has_animation:
		await tween.finished
		
func is_grid_empty()->bool:
	for c in range(COLS):
		for r in range(ROWS):
			if grid_data[c][r] != BLOCK_COLOR.EMPTY:
				return false
	return true

func is_deadlock() -> bool:
	var visited:Dictionary = {}
	for r in range(ROWS-1,-1,-1):
		for c in range(COLS):
			var cell:Vector2i = Vector2i(c,r)
			if (cell in visited or grid_data[c][r] == BLOCK_COLOR.EMPTY):
				continue
				
			var connected:Array = find_connected_blocks(cell)
			for pos in connected:
				visited[pos] = true
			
			if connected.size() >= ELIMINATE_SIZE:
				return false
	return true
