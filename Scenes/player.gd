extends CharacterBody2D
class_name Player

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var timer: Timer = $Timer
@onready var boost_timer: Timer = $BoostTimer
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var damage_audio: AudioStreamPlayer = $DamageAudio
@onready var pickup_audio: AudioStreamPlayer = $PickupAudio
@onready var bomb_drop_audio: AudioStreamPlayer = $BombDropAudio
@onready var progress: TextureProgressBar = $Indicator/TextureProgressBar
@onready var animation_indicator: AnimationPlayer = $Indicator/AnimationPlayer

var color: String = "blue"
var speed = 100 

var bomb_positions = []
var explosion_radius = 40
var max_explosion_radius = 72
var explosion_boost_count = 0
var is_damaging = false
var level
var bomb_holder
var boost_duration = 0
var bomb_time = 0.5

func _ready() -> void:
	progress.hide()
	level = Global.level
	bomb_holder = level.get_node("BombHolder")
	timer.timeout.connect(on_timeout)
	boost_timer.timeout.connect(on_boost_timeout)
	Global.boost_updated.emit(boost_duration)
	animation_indicator.play("idle")

func _physics_process(delta): 
	movement_input() 
	move_and_slide()

# Player movement 
func movement_input(): 
	var input_direction = Input.get_vector("left","right","up","down")
	velocity = input_direction * speed 
	#left anim 
	if Input.is_action_pressed("left"): 
		animated_sprite.play(color + "_side") 
		animated_sprite.flip_h = false 
	#right anim 
	elif Input.is_action_pressed("right"): 
		animated_sprite.flip_h = true 
		animated_sprite.play(color + "_side") 
	#up anim 
	elif Input.is_action_pressed("up"): 
		animated_sprite.play(color + "_up") 
	#down anim 
	elif Input.is_action_pressed("down"): 
		animated_sprite.play(color + "_down") 
	#idle anim 
	else: 
		animated_sprite.play(color + "_idle") 
		animated_sprite.flip_h = false 

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("drop_bomb"):
		bomb_drop_audio.play()
		timer.start(bomb_time)
		set_physics_process(false)
		animation_indicator.pause()
		drop_progress()
		animation_indicator.play("idle")
		

		
func drop_progress():
	var tw = create_tween()
	progress.value = 0
	progress.show()
	tw.tween_property(progress,"value",100,bomb_time)
	await tw.finished
	progress.hide()
	

func drop_bomb():
	var bomb = Global.bomb_scene.instantiate()
	bomb.explode.connect(level.remove_tiles_cross)

	if bomb_holder:
		bomb.global_position = global_position
		bomb.bomb_owner = self
		bomb_positions.append(global_position)
		bomb_holder.add_child(bomb)
		

func on_timeout():
	drop_bomb()
	set_physics_process(true)

func get_boost_pickup(): 
	pickup_audio.play()
	if explosion_radius < max_explosion_radius: 
		explosion_radius += 16 
		explosion_boost_count += 1 
	boost_timer.start() 
	boost_duration = 10
	Global.boost_updated.emit(boost_duration)


func on_boost_timeout():
	if boost_duration > 0:
		boost_duration -= 1
		Global.boost_updated.emit(boost_duration)
	else:
		boost_timer.stop()
		explosion_radius = 40
		explosion_boost_count = 0
	


func take_damage(amount):
	if is_damaging:
		return
	else:
		is_damaging = true
		damage_audio.play()
		if Global.lives >= 1:
			animation_player.play("flash")
			Global.update_lives(Global.lives -1 )
			await get_tree().create_timer(1).timeout
			is_damaging = false
		else:
			Global.game_over.emit()
