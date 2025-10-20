extends Node2D

@onready var back_ground: TileMapLayer = $BackGround
@onready var breakable: TileMapLayer = $Breakable
@onready var un_breakable: TileMapLayer = $UnBreakable
@onready var spawn_holder: Node2D = $SpawnHolder
@onready var pickup_holder: Node2D = $PickupHolder
@onready var enemies_holder: Node2D = $EnemiesHolder
@onready var bomb_holder: Node2D = $BombHolder
@onready var camera: Camera2D = $Camera2D

@onready var timer: Timer = $Timer
@onready var time_value: Label = $GAMEUI/Border/Container/Time/Container/Value
@onready var lives_value: Label = $GAMEUI/Border/Container/Lives/Container/Value
@onready var complete_time: Label = $LevelComplete/StartScreen/Time/Value
@onready var complete_level: Label = $LevelComplete/StartScreen/Level/Value
@onready var continue_button: Button = $LevelComplete/StartScreen/ContinueButton
@onready var pause_menu: CanvasLayer = $PauseMenu
@onready var level_complete: CanvasLayer = $LevelComplete
@onready var game_over_ui: CanvasLayer = $GameOver
@onready var game_over_time: Label = $GameOver/StartScreen/Time/Value
@onready var game_over_level: Label = $GameOver/StartScreen/Level/Value
@onready var restart_game_button: Button = $GameOver/StartScreen/RestartGameButton
@onready var save_game_button: Button = $PauseMenu/StartScreen/SaveGameButton
@onready var resume_game_button: Button = $PauseMenu/StartScreen/ResumeGameButton
@onready var quit_game_button: Button = $PauseMenu/StartScreen/QuitGameButton
@onready var paused_restart_game_button: Button = $PauseMenu/StartScreen/RestartGameButton

@onready var game_music: AudioStreamPlayer = $GameMusic
@onready var complete: AudioStreamPlayer = $Complete
@onready var click: AudioStreamPlayer = $Click
@onready var game_over_music: AudioStreamPlayer = $GameOverMusic


const Initial_width = 37
const Intial_height = 19

var map_width = Initial_width
var map_height = Intial_height
var map_offset = 4  # 关卡上方留出UI空间
var empty_cells = []
var background_cell :Array
var unbreakable_cell :Array
var path :Array
var astargrid = AStarGrid2D.new()


var spawn_points 
var spawn_zones 

const BACKGROUND_TILE_ID = 1
const BREAKABLE_TILE_ID = 2
const UNBREAKABLE_TILE_ID = 0

var debug_path
var debug_ai_player
var debug_point

func _ready() -> void:
	map_width = Initial_width + (Global.current_level - 1) * 2 
	map_height = Intial_height + (Global.current_level - 1) * 2 
	set_spawn_point()
	spawn_zones = spawn_points.duplicate()
	pause_menu.hide()
	level_complete.hide()
	game_over_ui.hide()
	Global.level = self
	continue_button.pressed.connect(on_continue_button_pressed)
	timer.timeout.connect(time_value.update_time)
	timer.timeout.connect(check_level_completion)
	save_game_button.pressed.connect(on_save_button_pressed)
	Global.game_over.connect(on_game_over)
	restart_game_button.pressed.connect(on_restart_pressed)
	paused_restart_game_button.pressed.connect(on_restart_pressed)
	resume_game_button.pressed.connect(on_resume_pressed)
	quit_game_button.pressed.connect(on_quit_pressed)
	game_music.play()
	start_level()

# 地图四个角作为player出生地
func set_spawn_point():
	spawn_points = [
	Vector2i(1, 1 + map_offset),
	Vector2i(map_width - 2, 1 + map_offset),
	Vector2i(1, map_height - 2 + map_offset),
	Vector2i(map_width - 2, map_height - 2 + map_offset),
	]

# 关卡开始时根据选项来随机生成地图，放置player和enemies
func start_level():
	match Global.current_game_mode: 
		# Normal game setup 
		Global.GameMode.NORMAL: 
			generate_map() 
			var player = spawn_players(Global.player_scene,1)
			if player:
				Global.player = player
			spawn_enemies()
		# Battle game setup 
		Global.GameMode.BATTLE: 
			generate_map() 
			setup_grid()
			spawn_enemies()
			var player = spawn_players(Global.player_scene,1)
			if player:
				Global.player = player
			
			Global.update_player(Global.user_set_ai_players)
			var ai_players = spawn_players(Global.ai_player_scene,Global.number_of_ai_players,true)
			if typeof(ai_players) == TYPE_ARRAY:
				for ai_player in ai_players:
					if ai_player:
						Global.ai_players.append(ai_player)

# 进入暂停菜单
func _input(event):
	if event.is_action_pressed("pause"):
		pause_menu.show()
		get_tree().paused = true

# 生成关卡地图
func generate_map():
	get_spawn_zones()
	generate_background()
	generate_unbreakables()
	generate_breakables()
	find_empty_cells()
	generate_pickups()

# 获取player放置区域
func get_spawn_zones():
	for p in spawn_points:
		spawn_zones.append_array(back_ground.get_surrounding_cells(p))

# 判断某块cell是否为空
func is_cell_empty(tilemaplayer:TileMapLayer, coords:Vector2i): 
	var data = tilemaplayer.get_cell_tile_data(coords) 
	return data == null 

# 生成不可破坏砖块
func generate_unbreakables():
	var atlas = Vector2i(0,0)
	for x in range(map_width): 
		for y in range(map_height): 
			# 生成四周一圈砖块
			if x == 0 or x == map_width -1 or y == 0 or y == map_height -1:
				var cell_coords = Vector2i(x, y + map_offset) 
				un_breakable.set_cell(cell_coords,UNBREAKABLE_TILE_ID,atlas)
	# 生成中间区域偶数间隔的砖块
	for x in range(1, map_width - 2): 
		for y in range(map_height): 
			if x % 2 == 0 and y % 2 == 0: 
				var cell_coords = Vector2i(x, y + map_offset) 
				un_breakable.set_cell(cell_coords,UNBREAKABLE_TILE_ID,atlas)
			
# 生成背景草地
func generate_background(): 
	var atlas = Vector2i(0,0)
	for x in range(map_width): 
		for y in range(map_height): 
			var cell_coords = Vector2i(x, y + map_offset) 
			back_ground.set_cell(cell_coords,BACKGROUND_TILE_ID,atlas)

# 生成可破坏砖块
func generate_breakables():

	var atlas = Vector2i(0,0)
	var base_breakable_chance = 0.2 # default 20% chance 
	var level_chance_multiplier = 0.01 # increase by 1% per level 
	var breakable_spawn_chance = base_breakable_chance + (Global.current_level - 1) * level_chance_multiplier  
	breakable_spawn_chance = min(breakable_spawn_chance, 0.5) 
	for x in range(1,map_width-1): 
		for y in range(1,map_height-1): 
			var cell_coords = Vector2i(x, y + map_offset)
			if (is_cell_empty(un_breakable,cell_coords) 
			and cell_coords not in spawn_zones
			and randf() < breakable_spawn_chance):
				breakable.set_cell(cell_coords,BREAKABLE_TILE_ID,atlas)

# 是否草地可通行区域
func is_grass_cell(tile: Vector2i) -> bool:
	return (is_cell_empty(breakable, tile) and
	 is_cell_empty(un_breakable,tile)  and 
	 not is_cell_empty(back_ground,tile))

# 找到所有为空的cell区域
func find_empty_cells():
	empty_cells = []
	for x in range(1, map_width-1):
		for y in range(1, map_height-1):
			var current_cell = Vector2i(x,y+map_offset)
			if (is_grass_cell(current_cell) and 
				current_cell not in spawn_zones):
					empty_cells.append(current_cell)
					
# 在地图空白区域上放置道具
func generate_pickups():
	
	empty_cells.shuffle()
	var number_of_pickups = randi_range(2,5)
	for i in range(number_of_pickups):
		if empty_cells.size() > 0:
			var random_cell = empty_cells[i]
			spawn_exp_pickup(random_cell)
			empty_cells.remove_at(i)

# 放置player
func spawn_players(player_scene, instance_count = 1, is_ai=false):
	var players_in_level = []
	spawn_points.shuffle()
	for i in range(instance_count):
		var player = player_scene.instantiate()
		var spawn_coord = spawn_points[i]
		if not is_ai:
			spawn_points.remove_at(i)
		player.global_position = back_ground.map_to_local(spawn_coord)
		spawn_holder.add_child(player)
		players_in_level.append(player)
	
	if instance_count == 1 and players_in_level.size() > 0:
		return players_in_level[0] # normal mode
	else:
		return players_in_level # battle mode	

# 根据炸弹波及区域删除对应的tile
func remove_tiles_cross(bomb: Bomb, tilemap: TileMapLayer = breakable):
	var affected_tiles = get_bomb_affected_tiles(bomb, false,tilemap)

	for cell_coords in affected_tiles:
		tilemap.set_cell(cell_coords, -1) # 删除对应cell的砖块
		spawn_vfx(cell_coords) # 放置溶解特效
		
		if randf() <= 0.1: # 随机放置道具
			spawn_exp_pickup(cell_coords)

# 放置溶解特效
func spawn_vfx(coords):
	var wall_vfx = Global.wall_vfx_scene.instantiate()
	wall_vfx.global_position = back_ground.map_to_local(coords)
	pickup_holder.add_child(wall_vfx)
	
# 计算炸弹波及区域（纵横十字形）
func get_bomb_affected_tiles(bomb,include_center:bool, tilemap: TileMapLayer) -> Array:
	var affected_tiles: Array = []

	var center: Vector2 = bomb.global_position
	var center_cell: Vector2i = tilemap.local_to_map(center)
	var explosion_range: int = int(bomb.explosion_radius / tilemap.tile_set.tile_size.x)

	var directions = [
		Vector2i.RIGHT,
		Vector2i.LEFT,
		Vector2i.DOWN,
		Vector2i.UP
	]
	if include_center: # 炸弹中心是否考虑在内
		affected_tiles.append(center_cell)  

	for dir in directions:
		for i in range(1, explosion_range + 1):
			var cell_coords = center_cell + dir * i

			if not is_cell_empty(tilemap, cell_coords):
				affected_tiles.append(cell_coords)

	return affected_tiles


func position_to_tile(position:Vector2):
	return back_ground.local_to_map(position)
	
func tile_to_position(tile:Vector2i):
	return back_ground.map_to_local(tile)

#func remove_tiles_in_circle_overlap(bomb: Bomb, tilemap: TileMapLayer = breakable) :
	#var result: Array[Vector2i] = []
	## 获取圆心位置（Area2D 的 global_position）
	#var center: Vector2 = bomb.global_position
#
	## 获取圆形半径ss
	#var radius: float = bomb.explosion_radius
#
	## 仅遍历圆形覆盖的 tile 范围，而不是所有 cell
	#var cell_radius: int = int(radius / tilemap.tile_set.tile_size.x)
	#var center_cell: Vector2i = tilemap.local_to_map(tilemap.to_local(center))
#
	#for x in range(center_cell.x - cell_radius, center_cell.x + cell_radius + 1):
		#for y in range(center_cell.y - cell_radius, center_cell.y + cell_radius + 1):
			#var cell_coords: Vector2i = Vector2i(x, y)
#
			#if not tilemap.get_cell_tile_data(cell_coords):
				#continue  # 没有 tile 就跳过
#
			## 计算 tile 世界中心点位置
			#var tile_center = tilemap.to_global(tilemap.map_to_local(cell_coords))
#
			## 判断距离是否在圆形半径内
			#if tile_center.distance_to(center) < radius:
				#tilemap.set_cell(cell_coords, -1) 
				#
				#if randf() <=  0.1:
					#spawn_exp_pickup(cell_coords)
				
	
# 放置道具
func spawn_exp_pickup(coords):
	var pickup = Global.explosion_boost_pickup_scene.instantiate()
	pickup.global_position = back_ground.map_to_local(coords)
	pickup_holder.add_child(pickup)
	
# 放置敌人单位
func spawn_enemies():

	var number_of_enemies = 2 + 2* Global.current_level
	number_of_enemies = min(20, number_of_enemies)
	var level_colors = {
		1:["orange"],
		2:["orange","blue"],
		"default":["orange","blue","green"]
	}
	
	empty_cells.shuffle()
	for i in range(number_of_enemies):
		if empty_cells.size() > 0:
			var random_cell = empty_cells[i]
			empty_cells.remove_at(i)
			var enemy_colors = level_colors.get(Global.current_level, level_colors["default"])
			var enemy_color = enemy_colors.pick_random()
			
			var enemy_scene = Global.enemy_scene
			if enemy_scene:
				var enemy = enemy_scene.instantiate()
				enemy.color = enemy_color
				enemy.global_position = back_ground.map_to_local(random_cell)
				enemies_holder.add_child(enemy)
				
	Global.update_enemy(number_of_enemies)
			
# A-star算法准备
func setup_grid():
	astargrid.region = back_ground.get_used_rect()
	astargrid.cell_size = back_ground.tile_set.tile_size
	astargrid.offset = astargrid.cell_size/2
	astargrid.diagonal_mode = astargrid.DIAGONAL_MODE_NEVER
	astargrid.update()
	background_cell = back_ground.get_used_cells()
	unbreakable_cell = un_breakable.get_used_cells()
	
	for cell in background_cell:
		if cell  in unbreakable_cell:
			astargrid.set_point_solid(cell)
			

# 根据A-star算法来找到两点间的道路
func get_road_path(pos1, pos2):
	var map_pos1 = position_to_tile(pos1)
	var map_pos2 = position_to_tile(pos2)
	path = astargrid.get_point_path(map_pos1,map_pos2)
	return path
	
# 关卡是否结束
func check_level_completion():
	if Global.enemy_count == 0 and Global.number_of_ai_players == 0:
		# stop game
		timer.stop()
		var remaining_time = Global.countdown_time
		var minutes = remaining_time/60
		var seconds = remaining_time%60
		get_tree().paused = true
		level_complete.show()
		complete.play()
		complete_time.text = "%02d:%02d" % [minutes, seconds] 
		complete_level.text = str(Global.current_level)
		
	
func on_continue_button_pressed():
	click.play()
	clear_existing_entities()
	Global.reset_game()
	timer.start()
	level_complete.hide()
	get_tree().paused = false
	map_width = Initial_width + (Global.current_level - 1) * 2 
	map_height = Intial_height + (Global.current_level - 1) * 2 
	Global.current_level += 1
	camera.set_camera_limit()
	start_level()
	
func clear_existing_entities():
	back_ground.clear()
	breakable.clear()
	un_breakable.clear()
	
	for child in spawn_holder.get_children():
		child.queue_free()
	for child in pickup_holder.get_children():
		child.queue_free()
	for child in enemies_holder.get_children():
		child.queue_free()
	for child in bomb_holder.get_children():
		child.queue_free()

	

func on_game_over():
	game_over_music.play()
	timer.stop()
	var remaining_time = Global.countdown_time
	var minutes = remaining_time/60
	var seconds = remaining_time%60
	game_over_level.text  = str(Global.current_level)
	game_over_time.text  = "%02d:%02d" % [minutes, seconds] 
	get_tree().paused = true
	game_over_ui.show()
	
	
func on_restart_pressed():
	click.play()
	set_spawn_point()
	clear_existing_entities()
	Global.reset_game()
	timer.start()
	pause_menu.hide()
	game_over_ui.hide()
	get_tree().paused = false
	map_width = Initial_width
	map_height = Intial_height
	camera.set_camera_limit()
	Global.update_lives(Global.lives)
	start_level()
	
func on_save_button_pressed():
	click.play()
	SaveLoadManager.save_game()
	
func on_resume_pressed():
	click.play()
	pause_menu.hide()
	get_tree().paused = false
	
func on_quit_pressed():
	get_tree().paused = false
	Global.reset_game()
	get_tree().call_deferred("change_scene_to_packed", Global.menu_scene)
