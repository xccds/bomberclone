extends StaticBody2D
class_name Bomb

signal explode

@onready var timer: Timer = $Timer
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $HitBox/CollisionShape2D
@onready var hit_box: Area2D = $HitBox
@onready var explosion_audio: AudioStreamPlayer = $ExplosionAudio

var bomb_owner
var detected_tilemaps = []
var animation_name = []
var explosion_radius:float = 0
var explosion_boost_count = 0
var damage_amount = 1
var level

func _ready() -> void:
	timer.timeout.connect(on_timeout)
	animation_name = animated_sprite.sprite_frames.get_animation_names()
	animated_sprite.play("idle")
	level = Global.level
	if bomb_owner:
		explosion_radius = bomb_owner.explosion_radius
		explosion_boost_count = bomb_owner.explosion_boost_count
	timer.start()
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	bomb_effected_bodies()

func bomb_effected_bodies():
	if hit_box.has_overlapping_bodies():
		var bodies = hit_box.get_overlapping_bodies()
		for body in bodies:
			check_body_hit(body)
				

func check_body_hit(body):
	if is_entity_hit(body):
		if body.is_in_group("Player"):
			body.take_damage(damage_amount)
		elif body.is_in_group("Enemy"):
			body.dead()
		elif body.is_in_group("AIPlayer"):
			body.dead()
		
func is_entity_hit(entity,tilesize = 16) -> bool:
	var bomb_pos = global_position
	var entity_pos = entity.global_position
	var bomb_tile = level.position_to_tile(global_position)
	var entity_tile = level.position_to_tile(entity_pos)

	# 水平方向命中检测
	if entity_tile.y == bomb_tile.y:
		if abs(entity_pos.x - bomb_pos.x) <= explosion_radius:
			return true

	# 垂直方向命中检测
	if entity_tile.x == bomb_tile.x:
		if abs(entity_pos.y - bomb_pos.y) <= explosion_radius:
			return true

	return false


	
func _draw(): 
	if bomb_owner: 
		draw_circle(Vector2.ZERO, explosion_radius, Color(1,0,0,0.5)) 

func on_timeout():
	hit_box.monitoring = true
	collision_shape.shape.radius =  explosion_radius
	set_physics_process(true)
	explosion_audio.play()
	if explosion_boost_count <= 0: 	
		animated_sprite.play(animation_name[2])
	elif explosion_boost_count == 1: 
		animated_sprite.play(animation_name[1]) 
	else: 
		animated_sprite.play(animation_name[0]) 
		
	await explosion_audio.finished
	
	explode.emit(self)
	queue_free()
