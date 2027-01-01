extends Node
# Plays the Rooster arena through real button presses and checks the result.
# Run everything:  src/Gauntlet/tests/run.sh /path/to/Godot_v3.5.3
# One case:        godot --path . --fixed-fps 60 res://src/Gauntlet/tests/RoosterTest.tscn --case=win
# Set SHOTS=/some/folder to also save screenshots.

const ARENA: = "res://src/Gauntlet/RoosterArena.tscn"
const SAVE: = "user://savegame.save"

var failures: = 0
var case_name: = ""
var tree: SceneTree

func _ready() -> void :
	call_deferred("run")

func run() -> void :
	# Nothing is drawn, which keeps the run short.
	# This needs --fixed-fps 60: every frame is then 1/60 s of game time.
	# With SHOTS everything is drawn, because particles only move on drawn frames.
	VisualServer.render_loop_enabled = OS.get_environment("SHOTS") != ""
	tree = get_tree()
	pause_mode = Node.PAUSE_MODE_PROCESS
	var root = tree.root
	get_parent().remove_child(self)
	root.add_child(self)
	tree.current_scene = null
	for argument in OS.get_cmdline_args():
		if argument.begins_with("--case="):
			case_name = argument.substr(7)
	if not has_method("case_" + case_name):
		print("FAIL unknown case: " + case_name)
		tree.quit(1)
		return
	if tree.change_scene(ARENA) != OK:
		print("FAIL " + case_name + ": arena does not load")
		tree.quit(1)
		return
	yield(tree, "idle_frame")
	GameManager.restart_level()
	yield(wait_for_fight(), "completed")
	yield(call("case_" + case_name), "completed")
	print(("PASS " if failures == 0 else "FAIL ") + case_name)
	tree.quit(0 if failures == 0 else 1)

# --- helpers

func arena():
	return tree.current_scene

func player():
	return GameManager.player

func boss():
	return arena().boss

func check(condition: bool, text: String) -> void :
	print(("  ok   " if condition else "  FAIL ") + text)
	if not condition:
		failures += 1

func frames(amount: int):
	for _i in amount:
		yield(tree, "physics_frame")

# Real input events, because the pause menu and X's weapons listen for those.
func press(action: String, pressed: = true) -> void :
	var event = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)

func release(action: String) -> void :
	if Input.is_action_pressed(action):
		press(action, false)

func tap(action: String, held: = 3):
	press(action)
	yield(frames(held), "completed")
	release(action)
	yield(frames(1), "completed")

func wait_for_fight():
	yield(frames(2), "completed")
	for _i in 600:
		if is_instance_valid(arena()) and arena().state == arena().FIGHTING:
			break
		yield(frames(1), "completed")
	check(arena().state == arena().FIGHTING, "the fight starts without intro or dialogue")
	yield(frames(5), "completed")

func wait_for_state(state: int, limit: int):
	yield(frames(1), "completed")
	for _i in limit:
		if arena().state == state:
			break
		yield(frames(1), "completed")

# The boss stands still and harmless, so that one thing can be measured at a time.
func freeze_boss() -> void :
	boss().get_node("BossAI").active = false
	boss().get_node("DamageOnTouch").deactivate()

func stand(x: float, facing: int):
	player().global_position.x = x
	yield(tap("move_right" if facing > 0 else "move_left", 2), "completed")
	yield(frames(10), "completed")

func save_bytes() -> PoolByteArray:
	var file = File.new()
	if file.open(SAVE, File.READ) != OK:
		return PoolByteArray()
	var bytes = file.get_buffer(file.get_len())
	file.close()
	return bytes

func shot(name: String):
	yield(tree, "idle_frame")
	var folder = OS.get_environment("SHOTS")
	if folder != "":
		yield(tree, "idle_frame")
		var image = tree.root.get_texture().get_data()
		image.flip_y()
		image.save_png(folder + "/" + name + ".png")

# --- cases

func pad(button: int, pressed: = true) -> void :
	var event = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	Input.parse_input_event(event)

func pad_does(button: int, action: String, ability: String):
	yield(stand(100, 1), "completed")
	pad(button)
	yield(frames(4), "completed")
	check(Input.is_action_pressed(action), "pad button %d presses %s" % [button, action])
	check(player().get_node(ability).executing, "pad button %d starts %s" % [button, ability])
	pad(button, false)
	yield(frames(90), "completed")

func case_pad():
	freeze_boss()
	yield(pad_does(JOY_XBOX_A, "jump", "Jump"), "completed")
	yield(pad_does(JOY_XBOX_X, "fire", "FireKick"), "completed")
	yield(pad_does(JOY_L2, "alt_fire", "FireKnee"), "completed")
	yield(pad_does(JOY_R2, "dash", "Dash"), "completed")
	yield(pad_does(JOY_SELECT, "select_special", "FireSpecial"), "completed")
	pad(JOY_XBOX_B)
	pad(JOY_XBOX_Y)
	yield(frames(4), "completed")
	check( not Input.is_action_pressed("dash") and not Input.is_action_pressed("alt_fire"), "the old buttons are free")
	pad(JOY_XBOX_B, false)
	pad(JOY_XBOX_Y, false)
	# In the normal game this pair resets the checkpoint.
	pad(JOY_SELECT)
	pad(JOY_L2)
	yield(frames(4), "completed")
	check( not (Input.is_action_pressed("debug") and Input.is_action_pressed("debug2")), "Select + L2 is not the debug shortcut")
	pad(JOY_SELECT, false)
	pad(JOY_L2, false)
	yield(frames(60), "completed")
	pad(JOY_START)
	yield(frames(5), "completed")
	pad(JOY_START, false)
	check(tree.paused, "Start pauses")
	GameManager.restart_level()
	yield(wait_for_fight(), "completed")
	yield(pad_does(JOY_R2, "dash", "Dash"), "completed")
	# Leaving the arena gives the normal game its own buttons back.
	arena().queue_free()
	yield(frames(3), "completed")
	pad(JOY_XBOX_B)
	yield(frames(3), "completed")
	check(Input.is_action_pressed("dash"), "outside the arena the normal buttons are back")
	pad(JOY_XBOX_B, false)

func case_move():
	freeze_boss()
	yield(stand(100, 1), "completed")
	check(player().get_node("animatedSprite").self_modulate.a == 0.0, "X is not drawn")
	check(player().get_node("MaverickSprite").visible, "Rooster is drawn")
	var start = player().global_position
	press("move_right")
	yield(frames(20), "completed")
	yield(shot("move"), "completed")
	yield(frames(10), "completed")
	release("move_right")
	check(player().global_position.x > start.x + 30, "walks right")
	yield(frames(5), "completed")
	var right = player().global_position.x
	yield(tap("move_left", 20), "completed")
	check(player().global_position.x < right - 15, "walks left")
	check(player().get_node("MaverickSprite").scale.x == -1, "Rooster faces left")
	press("jump")
	yield(frames(22), "completed")
	check(player().global_position.y < start.y - 30, "jumps")
	yield(shot("jump"), "completed")
	release("jump")
	yield(frames(60), "completed")
	check(player().is_on_floor() and abs(player().global_position.y - start.y) < 2, "lands")
	var before = player().global_position.x
	yield(tap("dash", 20), "completed")
	check(before - player().global_position.x > 40, "dashes")

func case_knee():
	freeze_boss()
	var knee = player().get_node("FireKnee")
	yield(stand(boss().global_position.x - 110, 1), "completed")
	var health = boss().current_health
	var own_health = player().current_health
	boss().get_node("DamageOnTouch").activate()
	yield(tap("alt_fire"), "completed")
	check(knee.executing, "alt fire starts the knee")
	for _i in 60:
		if boss().current_health < health:
			break
		yield(frames(1), "completed")
	yield(shot("knee"), "completed")
	while knee.executing:
		yield(frames(1), "completed")
	check(is_equal_approx(health - boss().current_health, knee.get_node("FireHitbox").damage_to_bosses), "the knee hits exactly once")
	check(player().current_health == own_health, "the knee passes through the boss unharmed")
	boss().get_node("DamageOnTouch").deactivate()
	# The boss version always turns to its target. This one must not.
	yield(stand(boss().global_position.x - 60, -1), "completed")
	health = boss().current_health
	var start = player().global_position.x
	yield(tap("alt_fire"), "completed")
	yield(frames(50), "completed")
	check(player().global_position.x < start - 20 and boss().current_health == health, "the knee follows the facing direction, away from the boss")

func case_kick():
	freeze_boss()
	var kick = player().get_node("FireKick")
	var kick_damage = kick.get_node("FireHitbox").damage_to_bosses
	yield(stand(50, 1), "completed")
	var health = boss().current_health
	yield(tap("fire"), "completed")
	check(kick.executing, "fire starts the kick")
	yield(frames(11), "completed")
	yield(shot("kick"), "completed")
	yield(frames(60), "completed")
	var shot_damage = health - boss().current_health
	check(shot_damage > 0, "the fire projectile reaches a distant boss")
	yield(stand(boss().global_position.x - 50, 1), "completed")
	health = boss().current_health
	yield(tap("fire"), "completed")
	yield(frames(60), "completed")
	check(is_equal_approx(health - boss().current_health, kick_damage + shot_damage), "up close both kick and projectile hit, once each")
	press("jump")
	yield(frames(8), "completed")
	var height = player().global_position.y
	yield(tap("fire"), "completed")
	yield(frames(3), "completed")
	check(kick.executing and player().global_position.y < height, "kicking in the air keeps the jump going")
	release("jump")
	yield(frames(60), "completed")
	check(player().is_on_floor() and not kick.executing, "and lands normally")
	# The end of a kick in the air: a high start gives it time to finish there.
	player().global_position.y -= 125
	yield(tap("fire", 1), "completed")
	var speed = Vector2.ZERO
	while kick.executing:
		speed = player().velocity
		yield(frames(1), "completed")
	check( not player().is_on_floor() and player().velocity.y > speed.y * 0.8, "a kick that ends in the air keeps falling")
	yield(frames(60), "completed")
	yield(slide_attack("fire", "FireKick"), "completed")
	yield(slide_attack("alt_fire", "FireKnee"), "completed")

# Sliding needs the direction button held towards the wall.
func slide_attack(action: String, ability: String):
	yield(stand(60, -1), "completed")
	press("move_left")
	yield(frames(40), "completed")
	yield(tap("jump", 12), "completed")
	for _i in 60:
		if player().get_node("WallSlide").executing:
			break
		yield(frames(1), "completed")
	check(player().get_node("WallSlide").executing, "slides down the wall")
	yield(tap(action, 2), "completed")
	check(player().get_node(ability).executing and player().get_facing_direction() == 1, ability + " from a wall goes away from the wall")
	release("move_left")
	yield(frames(90), "completed")

func case_special():
	freeze_boss()
	yield(stand(80, 1), "completed")
	var quarter = boss().max_health * 0.25
	var health = boss().current_health
	yield(tap("select_special"), "completed")
	check(player().is_invulnerable(), "no damage is taken during the special")
	yield(frames(75), "completed")
	yield(shot("special"), "completed")
	yield(frames(120), "completed")
	check(is_equal_approx(health - boss().current_health, quarter), "the special takes 25% of the boss's health")
	check(not player().is_invulnerable(), "the protection ends")
	health = boss().current_health
	yield(tap("select_special"), "completed")
	yield(frames(150), "completed")
	check(boss().current_health == health, "it works once per boss")
	Event.emit_signal("boss_start", boss())
	boss().emit_signal("damage_reduction", 0.5)
	yield(tap("select_special"), "completed")
	yield(frames(150), "completed")
	check(is_equal_approx(health - boss().current_health, quarter), "the next boss refills it, and damage reduction does not weaken it")

func case_hurt():
	freeze_boss()
	boss().get_node("DamageOnTouch").activate()
	var health = player().current_health
	check(health == 32, "starts with 32 health")
	player().global_position.x = boss().global_position.x - 20
	yield(frames(12), "completed")
	yield(shot("hurt"), "completed")
	check(player().current_health == health - 6, "touching the boss costs 6 health")
	check(player().is_executing("Damage"), "and knocks Rooster back")
	yield(frames(40), "completed")
	check(player().current_health == health - 6, "with a moment of protection afterwards")

func case_desperation():
	yield(stand(80, 1), "completed")
	freeze_boss()
	yield(frames(60), "completed")
	var slash = boss().get_node("BambooSlash")
	for move in boss().executing_moves.duplicate():
		move.EndAbility()
	slash.ExecuteOnce()
	yield(frames(5), "completed")
	while slash.executing:
		yield(frames(1), "completed")
	print("       health left: " + str(player().current_health))
	check(player().current_health < player().max_health, "the desperation attack hits a player who stands still")
	check(player().has_health() and player().current_health > 1, "but does not kill from full health")

func case_pause():
	freeze_boss()
	yield(tap("pause"), "completed")
	yield(frames(60), "completed")
	check(tree.paused, "start pauses the fight")
	yield(tap("pause"), "completed")
	yield(frames(60), "completed")
	check(not tree.paused and arena().state == arena().FIGHTING, "and continues it")
	var start = player().global_position.x
	yield(tap("move_right", 20), "completed")
	check(player().global_position.x > start + 15, "Rooster can still move")

func case_lose():
	var save = save_bytes()
	var lives = GlobalVariables.get("player_lives")
	freeze_boss()
	boss().get_node("DamageOnTouch").activate()
	player().current_health = 2
	player().global_position.x = boss().global_position.x - 20
	yield(wait_for_state(arena().LOST, 400), "completed")
	check(arena().state == arena().LOST, "losing all health loses the fight")
	yield(shot("lose"), "completed")
	check(GlobalVariables.get("player_lives") == lives, "no lives are lost")
	check(save_bytes() == save, "the save file is unchanged")
	yield(tap("pause"), "completed")
	yield(wait_for_fight(), "completed")
	check(player().current_health == 32 and boss().current_health == boss().max_health, "retry starts a fresh fight")

# A simple bot that only presses buttons: it keeps its distance, kicks, and uses the special.
func case_win():
	var save = save_bytes()
	var collectibles = GameManager.collectibles.duplicate()
	var ticks = 0
	var taken = false
	while arena().state == arena().FIGHTING and ticks < 60 * 120:
		ticks += 1
		var me = player()
		var target = boss()
		var away = me.global_position.x - target.global_position.x
		var distance = abs(away)
		var towards = "move_left" if away > 0 else "move_right"
		for action in ["move_left", "move_right", "fire", "alt_fire", "select_special"]:
			release(action)
		if ticks % 30 == 0:
			press("jump")
		elif ticks % 30 == 20:
			release("jump")
		if me.get_facing_direction() == sign(away):
			press(towards)
		elif target.current_health <= 80 and me.is_on_floor():
			press("select_special")
		elif distance < 130 and ticks % 90 < 45:
			press("alt_fire" if ticks % 2 else "jump")
		elif ticks % 2:
			press("fire")
		if not taken and target.current_health < 110:
			taken = true
			yield(shot("fight"), "completed")
		yield(frames(1), "completed")
	for action in ["move_left", "move_right", "fire", "alt_fire", "select_special", "jump"]:
		release(action)
	print("       fight time: %.1f s, health left: %s" % [ticks / 60.0, player().current_health])
	yield(frames(4), "completed")
	check( not player().get_node("CrushCheck").is_physics_processing(), "nothing can crush the winner")
	yield(frames(16), "completed")
	yield(shot("boss_defeated"), "completed")
	yield(wait_for_state(arena().WON, 400), "completed")
	check(arena().state == arena().WON, "Rooster beats the boss with button presses only")
	yield(frames(30), "completed")
	yield(shot("win"), "completed")
	check(arena().filename == ARENA, "no stage-end cutscene takes over")
	check(GameManager.collectibles == collectibles, "no weapon is unlocked")
	check(save_bytes() == save, "the save file is unchanged")
	press("fullscreen")
	press("pause")
	yield(frames(3), "completed")
	release("fullscreen")
	release("pause")
	check(arena().state == arena().WON, "Alt+Enter only switches fullscreen")
	yield(frames(5), "completed")
	yield(tap("pause"), "completed")
	yield(wait_for_fight(), "completed")
	check(player().current_health == 32 and boss().current_health == boss().max_health, "retry starts a fresh fight")
