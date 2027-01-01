extends "res://src/Gauntlet/MaverickAttack.gd"
# The rising knee: a short charge, then a fast leap that passes through the boss.

export var startup: = 0.2
export var recovery: = 0.25
onready var hitbox = $FireHitbox
onready var fire: = [$fire1, $fire2, $fire3]
onready var knee_sound: AudioStreamPlayer2D = $knee
onready var charge_sound: AudioStreamPlayer2D = $charge
onready var land_sound: AudioStreamPlayer2D = $land

func _Setup() -> void :
	._Setup()
	sprite.play_from("knee_prepare_loop")
	charge_sound.play()
	set_emitting(fire, true)

func _Update(delta: float) -> void :
	process_gravity(delta)
	if stage == 0 and timer > startup:
		sprite.play_from("knee")
		charge_sound.stop()
		knee_sound.play()
		character.add_invulnerability(name)
		hitbox.activate(get_facing_direction())
		force_movement(horizontal_velocity)
		set_vertical_speed( - jump_velocity)
		next_stage()
	elif stage == 1:
		if sprite.is_done("knee"):
			sprite.play_from("knee_loop")
		if timer > 0.05 and character.is_on_floor():
			sprite.play_from("knee_end")
			land_sound.play()
			hitbox.deactivate()
			set_emitting(fire, false)
			force_movement(horizontal_velocity * 0.4)
			next_stage()
	elif stage == 2:
		slow_down(delta)
		if timer > recovery:
			EndAbility()

func _Interrupt() -> void :
	charge_sound.stop()
	hitbox.deactivate()
	set_emitting(fire, false)
	character.remove_invulnerability(name)
	._Interrupt()
