extends "res://src/Gauntlet/MaverickAttack.gd"
# The low kick from FireCombo, which also sends a fire projectile along the floor.

export var projectile: PackedScene
export var startup: = 0.12
export var hit_time: = 0.15
export var projectile_speed: = 500.0
onready var hitbox = $FireHitbox
onready var kick_sound: AudioStreamPlayer2D = $lowkick2

func _Setup() -> void :
	._Setup()
	keep_air_momentum()
	sprite.play_from("lowkick_prepare", 4)

func _Update(delta: float) -> void :
	process_gravity(delta)
	if character.is_on_floor():
		slow_down(delta)
	if stage == 0 and timer > startup:
		sprite.play_from("lowkick")
		kick_sound.play()
		hitbox.activate(get_facing_direction())
		fire_projectile()
		if character.is_on_floor():
			force_movement(horizontal_velocity)
		next_stage()
	elif stage == 1 and timer > hit_time:
		hitbox.deactivate()
		next_stage()
	elif stage == 2 and sprite.is_done("lowkick"):
		EndAbility()

func _Interrupt() -> void :
	hitbox.deactivate()
	._Interrupt()

func fire_projectile() -> void :
	var shot = projectile.instance()
	shot.speed = projectile_speed * get_facing_direction()
	get_tree().current_scene.add_child(shot)
	# Close to Rooster, so that it does not appear behind a boss that is right in front.
	shot.global_position = global_position + Vector2(20 * get_facing_direction(), 32)
