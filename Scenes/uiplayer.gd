extends Label


func _ready() -> void:
	show_playes()
	Global.playes_updated.connect(show_playes)

	
func show_playes():
	text = str(Global.number_of_ai_players+1)
