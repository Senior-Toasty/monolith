extends Position2D


onready var sword = get_tree().get_nodes_in_group("sword")
onready var label = $Label


func _ready():
	pass

func _process(delta):
	if sword[0].current_state == sword[0].state.CLEANSING:
		label.modulate = lerp(label.modulate, Color(1, 1, 1, 1), 0.02)
	else:
		label.modulate = lerp(label.modulate, Color(1, 1, 1, 0), 0.02)
		
