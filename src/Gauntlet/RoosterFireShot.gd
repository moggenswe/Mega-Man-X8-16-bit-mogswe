extends Node2D
# The kick's projectile: flies straight, passes through the boss, ends off screen.

var speed: = 0.0
var ending: = false

func _physics_process(delta: float) -> void :
	if ending:
		return
	global_position.x += speed * delta
	if abs(global_position.x - GameManager.camera.get_camera_screen_center().x) > 200:
		end()

# The flames are left to burn out before the node goes.
func end() -> void :
	ending = true
	$FireHitbox.deactivate()
	for particle in [$fire1, $fire2, $fire3]:
		particle.emitting = false
	Tools.timer(0.7, "queue_free", self)
