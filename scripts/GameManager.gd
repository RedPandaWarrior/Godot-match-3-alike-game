extends Node

signal reset_level

@onready var block_grid: Node = $"../VBoxContainer/MarginContainer/GameArea/BlockGrid"
@onready var download_button: Button = $"../VBoxContainer/BottomArea/MarginContainer/ButtonContainer/DownloadButton"
@onready var next_level_button: Button = $"../VBoxContainer/BottomArea/MarginContainer/ButtonContainer/NextLevelButton"
@onready var bottom_restart_btn: Button = $"../VBoxContainer/BottomArea/MarginContainer/ButtonContainer/RestartButton"
@onready var background_image: TextureRect = $"../VBoxContainer/MarginContainer/GameArea/BackgroundImage"
@onready var deadlock_restart_btn: Button = $"../PopupLayer//DeadlockPanel/Window/VBoxContainer/Body/VBoxContainer/RestartButton"
@onready var restart_button: Button = $"../VBoxContainer/BottomArea/MarginContainer/ButtonContainer/RestartButton"
@onready var deadlock_panel: PanelContainer = $"../PopupLayer/DeadlockPanel"
@onready var close_panel_button: Button = $"../PopupLayer/DeadlockPanel/Window/VBoxContainer/TitleBar/HBoxContainer/CloseButton"

const BG_IMAGES = [
	preload('res://assets/BackgroundPic/001.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-6ld3m6.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-7j65z3.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-28xm79.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-g8oe7q.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-k73rwm.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-l8188r.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-og1j75.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-r2858w.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-x8g1lv.jpg'),
	preload('res://assets/BackgroundPic/wallhaven-ym2e9g.png'),
	preload('res://assets/BackgroundPic/wallhaven-ym2vm7.png'),
]
var cur_level:int = 0
var background_images:Array = []
var is_panel_shown:bool = false

func _ready() -> void:
	set_new_game_state()
	
	background_image.texture = BG_IMAGES[cur_level]
	
	block_grid.level_cleared.connect(on_level_cleared)
	block_grid.level_deadlock.connect(on_level_deadlock)
	
	next_level_button.pressed.connect(go_to_next_level)
	bottom_restart_btn.pressed.connect(reset_level.emit)
	deadlock_restart_btn.pressed.connect(on_restart)
	restart_button.pressed.connect(on_restart)
	close_panel_button.pressed.connect(on_close_panel)

func on_restart():
	reset_level.emit()
	set_new_game_state()

func on_close_panel():
	deadlock_panel.visible = false
	
func go_to_next_level():
	set_new_game_state()
	
	cur_level = (cur_level + 1) % BG_IMAGES.size()
	background_image.texture = BG_IMAGES[cur_level]
	reset_level.emit()
	

func on_level_cleared():
	next_level_button.disabled = false
	is_panel_shown = false
	
func on_level_deadlock():
	if not is_panel_shown:
		deadlock_panel.visible = true
		is_panel_shown = true

func set_new_game_state():
	next_level_button.disabled = true
	deadlock_panel.visible = false
	is_panel_shown = false
	
