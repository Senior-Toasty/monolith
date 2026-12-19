extends Node2D



onready var cost_label: Label = $show_animation / Sprite / cost_pos / cost
onready var show_animation: AnimatedSprite = $show_animation
onready var floor_button: AnimatedSprite = $floor_button

onready var player_area: Area2D = $player_area
onready var player_collision: CollisionShape2D = $player_area / player_collision

onready var next_level_block_pos: Position2D = $next_level_block_position

onready var step_sound: AudioStreamPlayer = $step_sound

onready var tween: Tween = $Tween

export var cost: int = 1
var paid: bool = false

var shown: bool = false

signal show_level

func _ready():
	cost_label.text = str(cost)
	tween.stop_all()
	tween.remove_all()
	shown = false
	tween.interpolate_property(show_animation, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.3, Tween.TRANS_BACK, Tween.EASE_IN_OUT)
	tween.start()







func _on_player_area_body_entered(_body):
	if paid:
		return
	if not shown:
		tween.stop_all()
		tween.remove_all()
		shown = true
		tween.interpolate_property(show_animation, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), 0.3, Tween.TRANS_BACK, Tween.EASE_IN_OUT)
		tween.start()

func _on_player_area_body_exited(_body):
	if paid:
		return
	if shown:
		tween.stop_all()
		tween.remove_all()
		shown = false
		tween.interpolate_property(show_animation, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.3, Tween.TRANS_BACK, Tween.EASE_IN_OUT)
		tween.start()


func _on_button_area_body_entered(body):
	if GlobalStats.currency >= cost and not paid:
		body._forced_dash()
		paid = true
		GlobalStats.currency -= cost
		GlobalStats._player_heal()
		print("next_level_button: paid area entered")

		step_sound.play()
		floor_button.play("down")
		show_animation.visible = false
		emit_signal("show_level")


