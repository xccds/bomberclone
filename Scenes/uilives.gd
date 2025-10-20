extends Label


func _ready() -> void:
	show_lives()
	Global.lives_updated.connect(show_lives)

	
func show_lives():
	text = str(Global.lives)
