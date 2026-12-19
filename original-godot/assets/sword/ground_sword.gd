extends Node2D


onready var sword: PackedScene = load("res://assets/sword/sword.tscn")
onready var sheath_sound: AudioStreamPlayer = $sheath_sound

var pickedup: bool = false


func _ready():
	pass







func _on_Area2D_body_entered(body):
	if not pickedup:
		pickedup = true
		self.visible = false
		var sword_instance = sword.instance()
		get_parent().call_deferred("add_child", sword_instance)
		sword_instance.global_position = self.global_position
		sheath_sound.play()
		yield(sheath_sound, "finished")
		queue_free()
		
