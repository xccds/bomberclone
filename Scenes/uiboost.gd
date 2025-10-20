extends Label



func _ready() -> void:
	Global.boost_updated.connect(show_boost_duration)

	
func show_boost_duration(duration):
	text = str(duration)
