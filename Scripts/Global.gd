extends Node


signal lives_updated
signal playes_updated
signal enemies_updated
signal boost_updated(duration)
signal game_over

enum GameMode { NORMAL, BATTLE } 
var current_game_mode = GameMode.NORMAL

var menu_scene = preload("res://Scenes/main.tscn")
var level_scene = preload("res://Scenes/level.tscn") 
var player_scene = preload("res://Scenes/player.tscn")
var bomb_scene = preload("res://Scenes/bomb.tscn")
var explosion_boost_pickup_scene = preload("res://Scenes/explosion_boost_pickup.tscn") 
var enemy_scene = preload("res://Scenes/enemy.tscn")
var ai_player_scene = preload("res://Scenes/AI_player.tscn")
var wall_vfx_scene = preload("res://Scenes/wall_vfx.tscn")

var color: Array = ["blue", "grey", "orange"] 
var current_level = 1
var player 
var lives :int = 3
var ai_players = []
var number_of_ai_players = 0
var user_set_ai_players
var enemy_color:String
var enemy_count:int
var level

var countdown_time = 300 


func update_time():
	countdown_time -= 1
	if countdown_time <= 0:
		countdown_time = 0
		
func update_lives(value):
	lives = value
	lives_updated.emit()
		
func update_enemy(new_count):
	enemy_count = new_count
	enemies_updated.emit()
		
func update_player(new_count):
	number_of_ai_players = new_count
	playes_updated.emit()
	
	
func reset_game():
	countdown_time = 300 
	current_level = 1
	lives = 3
	ai_players = []
	
