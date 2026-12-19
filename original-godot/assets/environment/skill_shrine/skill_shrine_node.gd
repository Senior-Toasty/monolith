extends Node2D

onready var currency_node: PackedScene = load("res://assets/currency/currency_node.tscn")

onready var tween: Tween = $Tween
onready var progress: TextureProgress = $progress
onready var sword_position: Position2D = $sword_position
onready var player_collision: CollisionShape2D = $player_area / player_collision
onready var text_pos: Position2D = $text_pos

onready var cleansing_collision: CollisionShape2D = $cleansing_area / CollisionShape2D

onready var timer: Timer = $timer

onready var done_sound: AudioStreamPlayer = $done_sound

var cleansed: bool = false
var cleansing: bool = false
var spawned_reward: bool = false
var shown = false


func _ready():
	text_pos.modulate = Color(1, 1, 1, 0)

func _process(_delta):
	
	
	if cleansing:
		progress.value += GlobalStats.cleanse_power
	if progress.value >= progress.max_value:
		cleansed = true
		cleansing_collision.set_deferred("disabled", true)
		if not spawned_reward:
			spawned_reward = true
			_spawn_reward()
			done_sound.play()
	


func _on_player_area_body_entered(body):
	var sword = get_tree().get_nodes_in_group("sword")
	if sword.size() == 0:
		return
	if not cleansed and not cleansing:
		shown = true
		body.cleanse_node = self
		body.can_cleanse = true
		tween.interpolate_property(text_pos, "modulate", text_pos.modulate, Color(1, 1, 1, 1), 0.3)
		tween.interpolate_property(text_pos, "position:y", text_pos.position.y, 5, 0.3)
		tween.start()


func _on_player_area_body_exited(body):
	if shown:
		shown = false
		body.can_cleanse = false
		tween.interpolate_property(text_pos, "modulate", text_pos.modulate, Color(1, 1, 1, 0), 0.3)
		tween.interpolate_property(text_pos, "position:y", text_pos.position.y, 0, 0.3)
		tween.start()


func _on_timer_timeout():
	if progress.value < progress.max_value:
		progress.value += 1

func _spawn_reward():
	var currency_instance = currency_node.instance()
	var ysort = get_tree().get_nodes_in_group("ysort")
	ysort[0].add_child(currency_instance)
	currency_instance.global_position = sword_position.global_position + Vector2(0, 15)
