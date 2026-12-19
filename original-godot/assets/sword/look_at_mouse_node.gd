extends Node2D





export var inverted_y_position: int = 3


func _ready():
	pass


func _process(_delta):
	_rotate()


func _rotate():
	if GlobalStats.keyboard_and_mouse_support:
		_keyboard_and_mouse_rotation()
	else:
		_controller_rotation()

func _keyboard_and_mouse_rotation():
	var mousepos = get_global_mouse_position()
	get_parent().look_at(mousepos)

func _controller_rotation():
	var x_axis = Input.get_action_raw_strength("movement_right") - Input.get_action_raw_strength("movement_left")
	var y_axis = Input.get_action_raw_strength("movement_down") - Input.get_action_raw_strength("movement_up")
	var controller_right_stick_angle = atan2(y_axis, x_axis)
	var magnitude = Vector2(x_axis, y_axis).length()
	var rotation_degress_of_controller_stick = rad2deg(controller_right_stick_angle)
	if magnitude > 0.8:
		get_parent().rotation_degrees = rad2deg(controller_right_stick_angle)
	
