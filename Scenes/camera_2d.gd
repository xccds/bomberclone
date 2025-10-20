extends Camera2D

var follow_speed = 100
var player: Player
var level 
var tile_size = 16 #

func _ready() -> void:
	level = get_parent()
	set_camera_limit()
	
	
func set_camera_limit():
	limit_left = 0 
	limit_top = tile_size - level.map_offset 
	limit_right = level.map_width * tile_size - 1 
	limit_bottom = (level.map_height + level.map_offset) * tile_size 
	
func _process(delta: float) -> void:
	player = Global.player
	if not is_instance_valid(player):
		return
	global_position = player.global_position
	
