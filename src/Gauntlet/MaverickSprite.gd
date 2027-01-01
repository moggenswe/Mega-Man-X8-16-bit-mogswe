extends AnimatedSprite
# Shows the Maverick. Attacks choose their own animation with play_from();
# the rest of the time the animation follows what X is doing underneath.

const HOP_HEIGHT: = 7.0
const HOPS_PER_SECOND: = 3.5

onready var character = get_parent()
onready var base_y: = position.y
var hop_time: = 0.0
var attacking: = false

func play_from(animation_name: String, first_frame: = 0) -> void :
	play(animation_name)
	frame = first_frame

func is_done(animation_name: String) -> bool:
	return animation == animation_name and frame >= frames.get_frame_count(animation_name) - 1

func _process(delta: float) -> void :
	scale.x = character.get_facing_direction()
	visible = character.animatedSprite.visible
	copy_shader_state()
	var hopping: bool = not attacking and character.is_executing("Walk")
	hop_time = hop_time + delta if hopping else 0.0
	position.y = base_y - abs(sin(hop_time * PI * HOPS_PER_SECOND)) * HOP_HEIGHT
	if not attacking:
		follow_movement()

func copy_shader_state() -> void :
	var source = character.animatedSprite.material
	material.set_shader_param("Flash", source.get_shader_param("Flash"))
	# X turns see-through while invulnerable. Attacks should still look solid.
	var alpha = source.get_shader_param("Alpha")
	modulate.a = 1.0 if attacking or alpha == null else alpha

# There is no walk animation, so walking is the idle animation with a hop.
func follow_movement() -> void :
	var next: = "idle"
	if character.is_executing_either(["Damage", "Death"]):
		next = "death"
	elif character.is_executing_either(["WallSlide", "Dash"]):
		next = "knee_prepare_loop"
	elif character.is_executing("AirDash"):
		next = "knee_loop"
	elif not character.is_on_floor():
		next = "jump"
	if animation != next:
		play_from(next)
