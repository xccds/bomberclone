extends Label

func _ready() -> void:
	show_enemies()
	Global.enemies_updated.connect(show_enemies)

	
func show_enemies():
	text = str(Global.enemy_count)
