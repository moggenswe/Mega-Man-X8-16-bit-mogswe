extends BossDeath
# Replaces a boss's death scene: a short explosion, without the stage-end cutscene,
# LiveSplit commands, weapon unlock or save flags.

signal finished

const DURATION: = 1.6

func _Setup() -> void :
	# Tells the inherited _physics_process that there is no freeze to wait for.
	freeze_over = true
	character.set_horizontal_speed(0)
	character.set_vertical_speed(0)
	if death_animation != "":
		character.play_animation(death_animation)
	sprite.playing = false
	touch_damage.active = false
	character.emit_signal("death")
	smoke.emitting = true
	explosions.emitting = true
	$audioStreamPlayer2D.play()

func _Update(_delta: float) -> void :
	sprite.modulate.a = clamp(2.0 - 2.0 * timer / DURATION, 0.0, 1.0)

func _EndCondition() -> bool:
	return timer > DURATION

func _Interrupt() -> void :
	emit_signal("finished")
	character.queue_free()
