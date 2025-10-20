extends Area2D

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready():
	body_entered.connect(on_body_entered)
	
	
	
func on_body_entered(body):
	if body.is_in_group("Player"):
		body.get_boost_pickup()
	queue_free()
