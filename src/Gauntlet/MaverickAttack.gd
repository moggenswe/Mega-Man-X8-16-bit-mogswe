extends Movement
# Base for the player versions of Maverick attacks. They run in numbered stages like
# the boss versions, but follow the facing direction instead of turning to a target.

var stage: = 0
var entry_velocity: = Vector2.ZERO
onready var sprite = get_parent().get_node("MaverickSprite")

func ExecuteOnce() -> void :
	# Whatever is interrupted zeroes the speed, so remember it for attacks in the air.
	entry_velocity = character.velocity
	.ExecuteOnce()

func _Setup() -> void :
	stage = 0
	sprite.attacking = true
	var pressed = get_pressed_direction()
	if pressed != 0:
		# Sliding down a wall means holding towards it, but the attack goes away from it.
		var at_wall = not character.is_on_floor() and character.is_colliding_with_wall() == pressed
		set_direction( - pressed if at_wall else pressed, true)

func _StartCondition() -> bool:
	return character.has_control()

func _EndCondition() -> bool:
	return false

func _Interrupt() -> void :
	sprite.attacking = false
	var velocity = character.velocity
	._Interrupt()
	if not character.is_on_floor():
		character.set_horizontal_speed(velocity.x)
		character.set_vertical_speed(velocity.y, false)

# Keeps other moves from starting during the attack. Damage and Death still interrupt it.
func is_high_priority() -> bool:
	return true

func next_stage() -> void :
	stage += 1
	timer = 0

func keep_air_momentum() -> void :
	if not character.is_on_floor():
		character.set_horizontal_speed(entry_velocity.x)
		character.set_vertical_speed(entry_velocity.y, false)

func slow_down(delta: float, rate: = 1600.0) -> void :
	character.set_horizontal_speed(move_toward(character.get_horizontal_speed(), 0.0, rate * delta))

func set_emitting(particles: Array, value: bool) -> void :
	for particle in particles:
		particle.emitting = value
