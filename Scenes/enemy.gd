extends CharacterBody2D

signal enemy_dead

@onready var timer: Timer = $Timer
@onready var hit_box: Area2D = $HitBox
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var die_audio: AudioStreamPlayer = $DieAudio
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var is_dead = false
var color: String
var damage: int
var speed = 50
var enemy_properties = { 
	"orange": {"damage": 1, "idle_animation": "orange_idle", 
	"movement_animation": "orange_movement"}, 
	"blue": {"damage": 2, "idle_animation": "blue_idle", "movement_animation": 
	"blue_movement"}, 
	"green": {"damage": 3, "idle_animation": "green_idle", "movement_animation": 
	"green_movement"} 
} 

var directions = [
		Vector2i.RIGHT,
		Vector2i.LEFT,
		Vector2i.DOWN,
		Vector2i.UP
	]
var current_direction = Vector2i.ZERO 
var level
var properties

func _ready() -> void:
	timer.timeout.connect(on_timeout)
	hit_box.body_entered.connect(on_body_entered)
	properties = enemy_properties[color]
	damage = properties['damage']
	animated_sprite.play(properties['idle_animation'])
	level = Global.level
	get_direction()
	timer.start(randf_range(0.5,4))

func _physics_process(delta: float) -> void:

	move_enemy()
	move_and_slide()



func get_direction():
	var choice_direction = []
	for direction in directions:
		if check_direction_passable(direction):
			choice_direction.append(direction)
	if choice_direction.size() > 0:
		current_direction = choice_direction.pick_random()


func check_direction_passable(direction):
	var next_cell = level.position_to_tile(global_position) + direction
	var direction_passable = level.is_grass_cell(next_cell)
	return direction_passable


	
func move_enemy():
	if current_direction != Vector2i.ZERO:
		velocity = speed * current_direction
		animated_sprite.play(properties['movement_animation'])
			
	else:
		velocity = Vector2.ZERO
		animated_sprite.play(properties['idle_animation'])

func on_timeout():
	if current_direction != Vector2i.ZERO:
		current_direction = Vector2i.ZERO
		timer.start(1)
	else:
		get_direction()
		timer.start(randf_range(0.5,4))
		
	
func on_body_entered(body):
	if body.is_in_group("Player") and not is_dead:
		body.take_damage(damage)

func dead():
	if not is_dead:
		is_dead = true
		set_physics_process(false)
		animation_player.play("explode")
		await  animation_player.animation_finished
		Global.update_enemy(Global.enemy_count-1)
		queue_free()
