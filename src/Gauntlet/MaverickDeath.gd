extends "res://PlayerDeath.gd"
# X's death explosion, but the arena decides what happens next:
# no lives, no save, no return to stage select.

signal finished
var reported: = false

func _Update(_delta: float) -> void :
	character.disable_floor_snap()
	character.global_position = death_location
	if timer > 2.0 and not reported:
		reported = true
		emit_signal("finished")
