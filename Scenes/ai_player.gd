extends CharacterBody2D

# AI的行动逻辑如下：
# 选择确定最近的目标
# 路径生成
# 根据路径移动
# 检测是否被挡住
# 如果被挡住则放炸弹并后退规避
# 爆炸后继续追击目标
# 到达目标物附近放炸弹

signal reach_target
signal reach_point

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var spawn_timer: Timer = $SpawnTimer
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var next_point: Vector2
var color: String
var chasing_target
var target_position : Vector2
var current_path = []
var path_index = 1
var level
var player
var bomb_droped = false
var bomb :Bomb
var explosion_radius = 40
var max_explosion_radius = 72
var explosion_boost_count = 0
var is_dead = false
var bomb_holder

# 四种状态：追逐、躲避、放炸弹、空闲
enum State  {Chasing, Avoid, Spawn,Idle}
var current_state :State
var speed = 50
var direction = Vector2.ZERO

func _ready() -> void:
	color = Global.color.pick_random()
	player = Global.player
	level = Global.level
	bomb_holder = level.get_node("BombHolder")
	spawn_timer.timeout.connect(on_spawn_timeout)
	current_state = State.Idle
	change_state() # 进入追逐状态

	
func _physics_process(delta: float) -> void:
	if current_state == State.Chasing:
		move_with_path(true,16)
		check_block()
	elif current_state == State.Avoid:
		move_with_path(false,1)
	elif current_state == State.Spawn or current_state == State.Idle:
		velocity = Vector2.ZERO
		
	update_anim()

func update_anim():
	#left anim 
	if velocity.x < 0: 
		animated_sprite.play(color + "_side") 
		animated_sprite.flip_h = false 
	#right anim 
	elif velocity.x > 0: 
		animated_sprite.flip_h = true 
		animated_sprite.play(color + "_side") 
	#up anim 
	elif velocity.y < 0: 
		animated_sprite.play(color + "_up") 
	#down anim 
	elif velocity.y > 0: 
		animated_sprite.play(color + "_down") 
	#idle anim 
	elif velocity == Vector2.ZERO: 
		animated_sprite.play(color + "_idle") 
		animated_sprite.flip_h = false 

# 状态切换逻辑
func change_state():
		if current_state == State.Chasing:
			current_state = State.Spawn
			spawn_bomb()
		elif current_state == State.Avoid:
			current_state = State.Idle
		elif current_state == State.Spawn:
			current_state = State.Avoid
			var avoid_tile = find_safe_tile(bomb)
			var avoid_position = level.tile_to_position(avoid_tile)
			find_avoid_path(avoid_position)
		elif current_state == State.Idle:
			target_position = global_position
			current_state = State.Chasing
			find_closest_target()
			update_path(chasing_target)
			
# 选择确定最近的目标
func find_closest_target():
	if Global.enemy_count > 0:
		var dist_array: Array = []
		for enemy in level.enemies_holder.get_children():
			dist_array.append([enemy , global_position.distance_to(enemy.global_position)])
		dist_array.sort_custom(func(a, b): return a[1] < b[1]) # 根据距离进行排序
		chasing_target = dist_array[0][0]
	else:
		chasing_target = player

	
# 根据目标更新和生成path
func update_path(target):
	if not target:
		return
	if target_position.distance_to(target.global_position) < 16:
		# 距离太近，不更新
		return

	target_position = target.global_position
	current_path = level.get_road_path(global_position, target_position) 
	path_index = 1
	if current_path.size() > 1: #路径中包含一个以上导航点，将下一个行动点设置为导航点
		next_point = current_path[path_index]
	else: #如果路径中只有一个导航点，直接进入放炸弹状态
		change_state()

	
# 根据path移动,moving_target是否移动的目标, threshold距离阈值
func move_with_path(moving_target:bool, threshold:float):
	if current_path.size()<=1:
		return
	
	direction = Vector2(global_position.direction_to(next_point))
	velocity = direction * speed
	move_and_slide()
	
	# 如果导航点未走完，而且已经接近下一个行动点，则根据导航点更新下一个行动点
	if path_index < current_path.size()-1 and near_target_point(next_point,1):
			global_position = next_point
			path_index += 1
			next_point = current_path[path_index]
			reach_point.emit()
			if moving_target: # 如果目标是移动的，则需要更新计算路径
				update_path(chasing_target)

	# 如果导航点已经走完，而且接近下一个行动点，则到达目标
	elif path_index == current_path.size()-1 and near_target_point(next_point,threshold):
			reach_target.emit()
			change_state() # 如果是追逐状态，则进入放炸弹状态，如果是躲避状态，则进入空闲状态


func near_target_point(target_point, threshold) -> bool:
	return global_position.distance_to(target_point) <= threshold

# 是否遇到障碍物	
func check_block():
	var next_cell = level.position_to_tile(global_position) + Vector2i(direction)
	# 检测是否速度为0，且前面为breakable
	if not level.is_cell_empty(level.breakable,next_cell) and velocity == Vector2.ZERO:
		change_state() # 进入放炸弹状态

# 放置炸弹
func spawn_bomb():
	spawn_timer.start()
		
func on_spawn_timeout():	
	drop_bomb()
	change_state() # 进入躲避状态
	
func drop_bomb():
	bomb = Global.bomb_scene.instantiate()
	bomb.explode.connect(level.remove_tiles_cross)
	bomb.explode.connect(on_bomb_explode)
	if bomb_holder:
		bomb.global_position = global_position
		bomb.bomb_owner = self
		bomb_holder.add_child(bomb)

		
func on_bomb_explode(_bomb):
	change_state() # 进入追逐状态
	
#  躲避炸弹逻辑
func find_avoid_path(avoid_position):
	current_path = level.get_road_path(global_position, avoid_position) 
	path_index = 1
	if current_path.size() > 1:
		next_point = current_path[path_index]

func find_safe_tile(bomb):
	var dangers_tiles = level.get_bomb_affected_tiles(bomb,true,level.back_ground)
	var current_tile = level.position_to_tile(global_position)
	var avoid_target_tile = find_nearest_safe_tile(current_tile,dangers_tiles)

	return avoid_target_tile
	
# 基于BFS算法找到安全区，以躲避炸弹
func find_nearest_safe_tile(start_tile: Vector2i, danger_tiles: Array):
	var visited = {}
	var queue = [start_tile]
	visited[start_tile] = true
	
	while not queue.is_empty():
		var current = queue.pop_front()
		
		# 安全点：不在爆炸范围内，且可通行
		if not danger_tiles.has(current) and level.is_grass_cell(current):
			return current
		
		for dir in [
		Vector2i.RIGHT,
		Vector2i.LEFT,
		Vector2i.DOWN,
		Vector2i.UP]:
			var next = current + dir
			if not visited.has(next) and level.is_grass_cell(next):
				visited[next] = true
				queue.append(next)
				
	return null  # 没有安全区域



func dead():
	if not is_dead:
		is_dead = true
		set_physics_process(false)
		animation_player.play("explode")
		await animation_player.animation_finished
		Global.update_player(Global.number_of_ai_players -1 )
		queue_free()
