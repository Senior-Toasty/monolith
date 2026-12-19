extends Node2D
class_name level_block_class


export var hidden_section: bool = true

export var new_level_load: String = ""

export var canvas_mod_color: Color
export var background_color: Color
export var intro: bool = false
export var wave_section: bool = false
export var camera_zoom_level: Vector2 = Vector2(0.4, 0.4)

onready var tile_container: Node2D = $tile_container
onready var load_level_button: Node2D = $next_level_button
onready var next_level_pos: Position2D = $next_level_pos
onready var player_reset_pos: Position2D = $player_reset_pos
onready var enter_area_collision: CollisionPolygon2D = $enter_level_area / enter_level_collision
onready var tween: Tween = $Tween
onready var wave_spawner: Node2D = $wave_spawner

onready var level_particles: Particles2D = $level_particles
onready var particle_pos: Position2D = $particle_position


export var audio_settings: Array = [
	["drums", true], 
	["drums_light", true], 
	["guitar_rhythm", true], 
	["guitar_background", true], 
	["guitar_melody", true], 
	["piano_chords", false], 
	["piano_melody", true], 
]

var shown: bool = false

var entered_level_area: bool = false

var active: bool = false



func _ready():
	load_level_button.connect("show_level", self, "_show_tiles")
	if hidden_section:
		_hide_tiles()

	
	

func _level_effect():
	pass


func _hide_tiles():
	yield(get_tree().create_timer(0.3), "timeout")
	for i in tile_container.get_children():
		if i is tile_class:
			i._hide()

func _show_tiles():
	enter_area_collision.set_deferred("disabled", false)
	var all_old_objects = get_tree().get_nodes_in_group("objects")


	for i in all_old_objects:
		tween.interpolate_property(i, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.1)
		tween.start()
		i.queue_free()
	for i in tile_container.get_children():
		if i is tile_class:
			i._fade_in(0)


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
	print("fading out old level block")
	active = false
	tween.interpolate_property(self, "modulate", Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.3)
	tween.interpolate_property(self, "position:y", self.position.y, + 5, 0.3)
	tween.start()
	yield(get_tree().create_timer(0.4), "timeout")
	queue_free()

func _load_new_level():
	if new_level_load == "":
		print("you fucked up and did noyt set up new level")
		return
	var new_level_block_instance = load(new_level_load).instance()
	new_level_block_instance.global_position = next_level_pos.global_position
	get_parent().call_deferred("add_child", new_level_block_instance)
	



func _on_enter_level_area_body_entered(_body):
	if not entered_level_area:
		active = true
		entered_level_area = true
		enter_area_collision.set_deferred("disabled", true)
		_level_effect()
		_set_mood()
		if not intro:
			_erase_old_level_block()
		_load_new_level()
		
		if wave_section:
			wave_spawner._start()

func _set_mood():
	var canvas_mod = get_tree().get_nodes_in_group("canvas_modulate")
	var background = get_tree().get_nodes_in_group("background_color")
	var camera = get_tree().get_nodes_in_group("camera")
	for i in canvas_mod:
		tween.interpolate_property(i, "color", i.color, canvas_mod_color, 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
		tween.start()
	for o in background:
		tween.interpolate_property(o, "modulate", o.modulate, background_color, 0.5, Tween.TRANS_BACK, Tween.EASE_OUT)
		tween.start()
	for c in camera:
		c._new_camera_zoom(camera_zoom_level)
	_set_audio()


func _set_audio():
	AudioServer.set_bus_mute(AudioServer.get_bus_index("drums"), audio_settings[0][1])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("drums_light"), audio_settings[1][1])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("guitar_rhythm"), audio_settings[2][1])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("guitar_background"), audio_settings[3][1])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("guitar_melody"), audio_settings[4][1])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("piano_chords"), audio_settings[5][1])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("piano_melody"), audio_settings[6][1])
	
	















func _set_bus_volume(volume, bus_name):
	print("Setting bus volume:", bus_name, volume)
	var bus_index = AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(bus_index, volume)
	
	
	










	
