extends Label


func _ready() -> void:
	show_time()

func update_time():
	Global.update_time()
	show_time()
		
		
func show_time():
	var minutes = Global.countdown_time / 60
	var seconds = Global.countdown_time % 60
	text = "%02d:%02d" %[minutes, seconds]
	
