extends CanvasLayer


onready var fps_label: Label = $fps_label
onready var health_bar: HBoxContainer = $MarginContainer / VBoxContainer / HBoxContainer / PanelContainer / health_bar
onready var dash_bar: HBoxContainer = $MarginContainer / VBoxContainer / HBoxContainer2 / dash_bar

onready var pause_rect: ColorRect = $pause_rect
onready var dead_rect: ColorRect = $dead_rect
onready var dead_label: Label = $dead_rect / Label
onready var tween: Tween = $dead_rect / Tween

onready var audio_tween: Tween = $audio_tween


func _ready():
	pause_rect.visible = false





func _player_damage(amount: int):
	health_bar._player_damage(amount)

func _player_heal():
	health_bar._player_heal()

func _spend_dash():
	dash_bar._spend_dash()
	

func _game_over():
	dead_rect.visible = true
	tween.interpolate_property(dead_rect, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), 1)
	tween.interpolate_property(dead_label, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), 1)
	tween.start()


func _input(_event):
	if Input.is_action_just_pressed("start"):
		if get_tree().paused:
			pause_rect.visible = false
			get_tree().paused = false
		else:
			get_tree().paused = true
			pause_rect.visible = true
	if Input.is_action_just_pressed("1"):
		var target = load("res://assets/enemies/enemy_2/mumford.tscn")
		var target_instance = target.instance()
		var player = get_tree().get_nodes_in_group("player")
		player[0].get_parent().add_child(target_instance)
		target_instance.global_position = player[0].global_position + Vector2(30, 0)
