extends Node
# Checks the arena as the very first scene, the way F6 and the exported build start it.
# run.sh also fails this case on any script error.

func _ready() -> void :
	VisualServer.render_loop_enabled = false  # needs --fixed-fps 60, see RoosterTest.gd
	for _i in 600:
		yield(get_tree(), "physics_frame")
		if get_parent().state == get_parent().FIGHTING:
			break
	for _i in 60:
		yield(get_tree(), "physics_frame")
	var passed = get_parent().state == get_parent().FIGHTING
	print(("PASS" if passed else "FAIL") + " direct: the fight runs when the arena is the first scene")
	get_tree().quit(0 if passed else 1)
