extends Node

var save_path = "user://bomberclone_save.ini"
	
func save_game():
	var save_file = ConfigFile.new()
	save_file.set_value("level_values", "current_level", Global.current_level)
	var err = save_file.save(save_path)
	if err != OK:
		print("An error occurred while saving the game.") 

	
func load_game():
	 
	var save_file = ConfigFile.new()
	var err = save_file.load(save_path)
	if err == OK:
		Global.current_level = save_file.get_value("level_values", "current_level",1)
	else:
		print("An error occurred while loading the game.")
		
func is_save_file_exists():
	return FileAccess.file_exists(save_path)
