extends Node2D


export var hidden_section: bool = true

export var new_level_load: String = ""

export var canvas_mod_color: Color
export var background_color: Color
export var intro: bool = false
export var wave_section: bool = false

onready var tile_container: Node2D = $tile_container
onready var load_level_button: Node2D = $next_level_button
onready var next_level_pos: Position2D = $next_level_pos
onready var player_reset_pos: Position2D = $player_reset_pos
onready var enter_area_collision: CollisionPolygon2D = $enter_level_area / enter_level_collision
onready var tween: Tween = $Tween
onready var wave_spawner: Node2D = $wave_spawner

var shown: bool = false

var entered_level_area: bool = false

var active: bool = false



func _ready():

	load_level_button.connect("show_level", self, "_show_tiles")
	if hidden_section:
		_hide_tiles()



func _hide_tiles():
	yield(get_tree().create_timer(0.3), "timeout")
	for i in tile_container.get_children():
		if i is tile_class:
			i._hide()

func _show_tiles():
	enter_area_collision.set_deferred("disabled", false)
	var all_old_objects = get_tree().get_nodes_in_group("objects")


	for i in all_old_objects:
		tween.interpolate_property(i, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.2)
		tween.start()
		yield(tween, "tween_all_completed")
		i.queue_free()
	var delay_amount = 0
	for i in tile_container.get_children():
		if i is tile_class:
			i._fade_in(delay_amount)
			

func _on_Area2D_body_entered(_body):
	if not hidden_section:
		return
	var delay_amount = 0
	if not shown:
		shown = true
		for i in tile_container.get_children():
			if i is tile_class:
				i._fade_in(delay_amount)
				delay_amount += 0.05

func _erase_old_level_block():
	for i in get_parent().get_children():
		if i != self:
			i._fade_out()
			
func _fade_out():
	active = false
	tween.interpolate_property(self, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.3)
	tween.interpolate_property(self, "position:y", self.position.y, + 5, 0.3)
	tween.start()
	yield(tween, "tween_all_completed")
	queue_free()

func _load_new_level():
	var new_level_block_instance = load(new_level_load).instance()
	new_level_block_instance.global_position = next_level_pos.global_position
	get_parent().call_deferred("add_child", new_level_block_instance)
	



func _on_enter_level_area_body_entered(_body):
	if not entered_level_area:
		active = true
		entered_level_area = true
		enter_area_collision.set_deferred("disabled", true)
		_set_mood()
		if not intro:
			_erase_old_level_block()
		_load_new_level()
		
		if wave_section:
			wave_spawner._start()

func _set_mood():
	var canvas_mod = get_tree().get_nodes_in_group("canvas_modulate")
	var background = get_tree().get_nodes_in_group("background_color")
	for i in canvas_mod:
		tween.interpolate_property(i, "color", i.color, canvas_mod_color, 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
		tween.start()
	for o in background:
		tween.interpolate_property(o, "modulate", o.modulate, background_color, 0.3, Tween.TRANS_BACK, Tween.EASE_OUT)
		tween.start()
