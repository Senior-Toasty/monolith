extends Camera2D

var shake_strength: float = 0
var shake_decay: float = 10

onready var tween: Tween = $Tween


func _ready():
	pass





func _camera_shake(camera_shakeAmount: int):
	shake_strength = camera_shakeAmount
	var rumble_amount = float(camera_shakeAmount) / 10
	if rumble_amount > 1:
		rumble_amount = 1
	if rumble_amount < 0.3:
		rumble_amount = 0.3
	Input.start_joy_vibration(0, rumble_amount, rumble_amount, 0.2)

func _process(delta: float):
	shake_strength = lerp(shake_strength, 0, shake_decay * delta)
	self.offset = Vector2(rand_range(shake_strength, - shake_strength), rand_range(shake_strength, - shake_strength))
	_camera_movement_offset()

func _camera_movement_offset():
	if get_parent().velocity.x > 0:
		self.offset_h = lerp(self.offset_h, 0.02, 0.08)
	elif get_parent().velocity.x < 0:
		self.offset_h = lerp(self.offset_h, - 0.02, 0.08)
	
	if get_parent().velocity.y > 0:
		self.offset_v = lerp(self.offset_v, 0.02, 0.08)
	elif get_parent().velocity.y < 0:
		self.offset_v = lerp(self.offset_v, - 0.02, 0.08)

func _new_camera_zoom(new_zoom: Vector2):
	tween.interpolate_property(self, "zoom", self.zoom, new_zoom, 0.5, Tween.TRANS_BACK, Tween.EASE_IN_OUT)
	tween.start()

