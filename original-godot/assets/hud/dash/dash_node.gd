extends Control


onready var tween: Tween = $Tween
onready var progress: Sprite = $progress
onready var regen_timer: Timer = $Timer

var spent: bool = false
var charging: bool = false

signal dash_recharged


func _ready():
	pass

func _spend_dash():
	spent = true
	_regen()

func _regen():
	charging = true
	regen_timer.wait_time = GlobalStats.dash_recharge_time
	regen_timer.start()
	tween.interpolate_property(progress, "modulate", Color(1, 1, 1, 0), Color(1, 1, 1, 1), GlobalStats.dash_recharge_time, Tween.TRANS_BACK, Tween.EASE_IN)
	tween.start()


func _on_Timer_timeout():
	GlobalStats.dashes += 1
	spent = false
	charging = false
	emit_signal("dash_recharged")


func _charge_interrupt():
	tween.stop_all()
	tween.remove_all()
	progress.modulate = Color(1, 1, 1, 0)
	regen_timer.stop()
