extends Control

@onready var new_game_button: Button = $StartScreen/NewGameButton
@onready var load_game_button: Button = $StartScreen/LoadGameButton
@onready var exit_game_button: Button = $StartScreen/ExitGameButton
@onready var start_screen: ColorRect = $StartScreen
@onready var game_mode: Control = $StartScreen/GameModePopup
@onready var ai_selection: Control = $StartScreen/AISelectionPopup
@onready var normal_mode_button: Button = $StartScreen/GameModePopup/Border/Container/NormalModeButton
@onready var battle_mode_button: Button = $StartScreen/GameModePopup/Border/Container/BattleModeButton
@onready var close_mode_button: Button = $StartScreen/GameModePopup/Border/Container/CloseModeButton
@onready var start_button: Button = $StartScreen/AISelectionPopup/Border/Container/StartButton
@onready var close_mode_button_ai: Button = $StartScreen/AISelectionPopup/Border/Container/CloseModeButton
@onready var ai_amount_text_edit: TextEdit = $StartScreen/AISelectionPopup/Border/Container/AIAmountTextEdit
@onready var error_label: Label = $StartScreen/AISelectionPopup/Border/Container/ErrorLabel
@onready var game_info_button: Button = $StartScreen/GameInfoButton
@onready var game_info_screen: Control = $StartScreen/GameInfoScreen
@onready var close_button: Button = $StartScreen/GameInfoScreen/CloseButton
@onready var menumusic: AudioStreamPlayer = $Menumusic
@onready var click: AudioStreamPlayer = $Click



func _ready() -> void:
	new_game_button.pressed.connect(on_new_game_button_pressed)
	load_game_button.pressed.connect(on_load_game_button_pressed)
	exit_game_button.pressed.connect(on_exit_game_button_pressed)
	normal_mode_button.pressed.connect(on_normal_mode_button_pressed)
	battle_mode_button.pressed.connect(on_battle_mode_button_pressed)
	close_mode_button.pressed.connect(on_close_mode_button_pressed)
	start_button.pressed.connect(on_start_button_pressed)
	close_mode_button_ai.pressed.connect(on_close_mode_button_ai_pressed)
	game_info_button.pressed.connect(on_game_info_pressed)
	close_button.pressed.connect(on_close_pressed)
	start_screen.show()
	load_game_button.disabled = not  SaveLoadManager.is_save_file_exists()
	menumusic.play()

func start_level():
	get_tree().call_deferred("change_scene_to_packed", Global.level_scene)



func on_new_game_button_pressed():
	Global.current_level = 1
	game_mode.show()
	click.play()
	
func on_game_info_pressed():
	game_info_screen.show()
	click.play()
	
func on_load_game_button_pressed():
	SaveLoadManager.load_game()
	game_mode.show()
	click.play()
	
func on_exit_game_button_pressed():
	get_tree().quit()

func on_normal_mode_button_pressed():
	game_mode.hide()
	Global.current_game_mode = Global.GameMode.NORMAL
	click.play()
	start_level()
	
func on_battle_mode_button_pressed():
	Global.current_game_mode = Global.GameMode.BATTLE
	game_mode.hide()
	ai_selection.show()
	click.play()

func on_close_mode_button_pressed():
	game_mode.hide()
	click.play()


func on_start_button_pressed():
	click.play()
	Global.user_set_ai_players = int(ai_amount_text_edit.text)
	if Global.user_set_ai_players > 3 or Global.user_set_ai_players == 0: 
		error_label.visible = true
	else:
		ai_selection.hide()
		Global.number_of_ai_players = Global.user_set_ai_players
		start_level()
	
	
func on_close_mode_button_ai_pressed():
	ai_selection.hide()
	click.play()
	
func on_close_pressed():
	game_info_screen.hide()
	click.play()
