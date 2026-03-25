'''
extends Node2D

@onready var input_layer: TileMapLayer = $layers/InputLayer
@onready var output_layer: TileMapLayer = $layers/OutputLayer

var tile_rules = {}

var directions = ["up","down","left","right"]

var used_rect
var width
var height 

var wave = {}
var all_tiles = []

var origin_x 
var origin_y 

func _ready():
	#input_layer.modulate = Color(1,1,1,0)
	
	used_rect = input_layer.get_used_rect()
	width = used_rect.size.x
	height = used_rect.size.y
	
	#origin_x = used_rect.position.x
	#origin_y = used_rect.position.y
	
	build_adjacency_rules()
	init_wave()
	#print(wave)
	collapse()
	print("final wave: ",wave)
	draw_results()
	
func make_tile_key(source_id: int, atlas_coords: Vector2i) -> String:
	return str(source_id) + ":" + str(atlas_coords.x) + "," + str(atlas_coords.y)

func parse_tile_key(key: String) -> Dictionary:
	var parts = key.split(":")
	var source_id = int(parts[0])
	var coords = parts[1].split(",")
	return {
		"source_id": source_id,
		"atlas_coords": Vector2i(int(coords[0]), int(coords[1]))
	}

	
func build_adjacency_rules():
	for abs_position in input_layer.get_used_cells():
		var src = input_layer.get_cell_source_id(abs_position)
		var atl = input_layer.get_cell_atlas_coords(abs_position)
		var key = Vector3(src, atl.x, atl.y)
			
		if not tile_rules.has(key):
			tile_rules[key] = {
				"up": [],
				"down": [],
				"left": [],
				"right": []
			}
		
	for abs_position in input_layer.get_used_cells():
		var src = input_layer.get_cell_source_id(abs_position)
		var atl = input_layer.get_cell_atlas_coords(abs_position)
		var key = Vector3(src, atl.x, atl.y)
		
		var offset
		
		for dir in directions:
			var opposite_dir
			if dir == "up":
				offset = Vector2i(0, -1)
				opposite_dir = "down"
			elif dir == "down":
				offset = Vector2i(0, 1)
				opposite_dir = "up"
			elif dir == "left":
				offset = Vector2i(-1, 0)
				opposite_dir = "right"
			elif dir == "right":
				offset = Vector2i(1, 0)
				opposite_dir = "left"
			else:
				offset = Vector2i(0, 0)
				
			#print(offset)
			var neighbor_position = abs_position + offset
			var neighbor_src = input_layer.get_cell_source_id(neighbor_position)
			
			if neighbor_src == -1:
				#invalid src thus invalid position
				continue
			
			#if neighbor_position.x < 0 or neighbor_position.y < 0 or neighbor_position.x >= width or neighbor_position.y >= height:
				#print("invalid position at: ", neighbor_position)
				# invalid position, want to skip until next iteration
			#	continue
			#print("nieghbors positions: ", neighbor_position)
			
			var neighbor_atl = input_layer.get_cell_atlas_coords(neighbor_position)
			var neighbor_key = Vector3(neighbor_src, neighbor_atl.x, neighbor_atl.y)
			
			if not tile_rules[key][dir].has(neighbor_key):
				tile_rules[key][dir].append(neighbor_key)
			
			if not tile_rules[neighbor_key][opposite_dir].has(key):
				tile_rules[neighbor_key][opposite_dir].append(neighbor_key)
		
	#print("adj rules")
	#print(tile_rules)

	
func init_wave():
	for abs_pos in input_layer.get_used_cells():
		wave[abs_pos] = tile_rules.keys().duplicate()
	print("initial wave: ",wave)

func collapse():
	while true:
		var best = INF
		var choices = []
		for pos in wave.keys():
			var s = wave[pos].size()
			if s > 1:
				if s < best:
					best = s
					choices = [pos]
				elif s == best:
					choices.append(pos)
		if best == INF:
			return
		var pos = choices.pick_random()
		wave[pos] = [wave[pos].pick_random()]
		propagate(pos)
	
		
func propagate(start_pos):
	var stack = [start_pos]
	
	while not stack.is_empty():
		var current = stack.pop_back()
		var possibilities = wave[current]
		
		var offset
		
		for dir in directions:
			if dir == "up":
				offset = Vector2i(0, -1)
			elif dir == "down":
				offset = Vector2i(0, 1)
			elif dir == "left":
				offset = Vector2i(-1, 0)
			elif dir == "right":
				offset = Vector2i(1, 0)
			else:
				offset = Vector2i(0, 0)
				
			var npos = current + offset
			
			if not wave.has(npos):
				continue
			
			
			var neighbor_poss = wave[npos]
			var allowed = []
			
			for t in possibilities:
				allowed += tile_rules[t][dir]
				
			
			allowed = allowed.filter(func(k): return neighbor_poss.has(k))
			#print("allowed: ", allowed)
			
			if allowed.size() == 0:
				continue
			
			if allowed.size() < neighbor_poss.size():
				wave[npos] = allowed
				stack.append(npos)
				
	#print("wave after prop:", wave)
	
func draw_results():
	output_layer.visible = true
	input_layer.visible  = false
	
	for abs_pos in wave.keys():
		var cell = wave[abs_pos]
		if cell.size() == 1:
			var t = cell[0]
			output_layer.set_cell(abs_pos, int(t.x), Vector2i(int(t.y),int(t.z)))
'''

extends Node2D

@onready var input_layer: TileMapLayer = $layers/InputLayer
@onready var output_layer: TileMapLayer = $layers/OutputLayer

var tile_rules = {}
var directions = ["up", "down", "left", "right"]

var used_rect
var width
var height 
var wave = {}

func _ready():
	input_layer.visible = true
	output_layer.visible = false

	await get_tree().create_timer(2.0).timeout  # Show input layer for 2 seconds

	input_layer.visible = false
	output_layer.visible = true
	
	
	used_rect = input_layer.get_used_rect()
	width = used_rect.size.x
	height = used_rect.size.y

	build_adjacency_rules()
	init_wave()
	await collapse()
	print("final wave: ", wave)
	draw_results()

func make_tile_key(source_id: int, atlas_coords: Vector2i) -> String:
	return str(source_id) + ":" + str(atlas_coords.x) + "," + str(atlas_coords.y)


func parse_tile_key(key: String) -> Dictionary:
	var parts = key.split(":")
	var coords = parts[1].split(",")
	return {
		"source_id": int(parts[0]),
		"atlas_coords": Vector2i(int(coords[0]), int(coords[1]))
	}


func build_adjacency_rules():
	# Initialize rule containers
	for abs_pos in input_layer.get_used_cells():
		var src = input_layer.get_cell_source_id(abs_pos)
		var atl = input_layer.get_cell_atlas_coords(abs_pos)
		var key = Vector3(src, atl.x, atl.y)

		if not tile_rules.has(key):
			tile_rules[key] = {
				"up": [], "down": [], "left": [], "right": []
			}

	# Populate adjacency relationships
	for abs_pos in input_layer.get_used_cells():
		var src = input_layer.get_cell_source_id(abs_pos)
		var atl = input_layer.get_cell_atlas_coords(abs_pos)
		var key = Vector3(src, atl.x, atl.y)

		for dir in directions:
			var offset = Vector2i.ZERO
			var opposite_dir = ""

			if dir == "up":
				offset = Vector2i(0, -1)
				opposite_dir = "down"
			elif dir == "down":
				offset = Vector2i(0, 1)
				opposite_dir = "up"
			elif dir == "left":
				offset = Vector2i(-1, 0)
				opposite_dir = "right"
			elif dir == "right":
				offset = Vector2i(1, 0)
				opposite_dir = "left"

			var neighbor_pos = abs_pos + offset
			var neighbor_src = input_layer.get_cell_source_id(neighbor_pos)
			if neighbor_src == -1:
				continue

			var neighbor_atl = input_layer.get_cell_atlas_coords(neighbor_pos)
			var neighbor_key = Vector3(neighbor_src, neighbor_atl.x, neighbor_atl.y)

			if not tile_rules[key][dir].has(neighbor_key):
				tile_rules[key][dir].append(neighbor_key)

			# Optional: Record the reverse relationship
			# (currently disabled)
			# if not tile_rules[neighbor_key][opposite_dir].has(key):
			#     tile_rules[neighbor_key][opposite_dir].append(key)


func init_wave():
	for abs_pos in input_layer.get_used_cells():
		wave[abs_pos] = tile_rules.keys().duplicate()
	print("initial wave: ", wave)


func collapse():
	while true:
		var best = INF
		var choices = []

		for pos in wave.keys():
			var s = wave[pos].size()
			if s > 1:
				if s < best:
					best = s
					choices = [pos]
				elif s == best:
					choices.append(pos)

		if best == INF:
			return  # Fully collapsed

		var pos = choices.pick_random()
		wave[pos] = [wave[pos].pick_random()]
		propagate(pos)
		
		draw_single_cell(pos)  # NEW: visualize the current collapse
		await get_tree().create_timer(0.05).timeout
	
	
func draw_single_cell(pos: Vector2i):
	output_layer.visible = true
	input_layer.visible = false
	
	var cell = wave[pos]
	if cell.size() == 1:
		var t = cell[0]
		output_layer.set_cell(pos, int(t.x), Vector2i(int(t.y), int(t.z)))

func propagate(start_pos: Vector2i):
	var stack = [start_pos]

	while not stack.is_empty():
		var current = stack.pop_back()
		var possibilities = wave[current]

		for dir in directions:
			var offset = Vector2i.ZERO
			if dir == "up": offset = Vector2i(0, -1)
			elif dir == "down": offset = Vector2i(0, 1)
			elif dir == "left": offset = Vector2i(-1, 0)
			elif dir == "right": offset = Vector2i(1, 0)

			var neighbor_pos = current + offset
			if not wave.has(neighbor_pos):
				continue

			var neighbor_poss = wave[neighbor_pos]
			var allowed = []

			for t in possibilities:
				allowed += tile_rules[t][dir]

			allowed = allowed.filter(func(k): return neighbor_poss.has(k))

			if allowed.size() == 0:
				continue

			if allowed.size() < neighbor_poss.size():
				wave[neighbor_pos] = allowed
				stack.append(neighbor_pos)


func draw_results():
	output_layer.visible = true
	input_layer.visible = false

	for abs_pos in wave.keys():
		var cell = wave[abs_pos]
		if cell.size() == 1:
			var t = cell[0]
			output_layer.set_cell(abs_pos, int(t.x), Vector2i(int(t.y), int(t.z)))
