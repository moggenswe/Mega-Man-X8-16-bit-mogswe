extends Node2D
# One fight, Maverick against boss: starts it, notices who won, and offers a retry.

enum {STARTING, FIGHTING, ENDING, WON, LOST}

export var boss_scene: PackedScene
# Percent taken off a boss's desperation attack: it must never kill from full health.
export var desperation_protection: = 50.0
var state: = STARTING
var boss
onready var player = $X
onready var special = $X / FireSpecial
onready var result: Label = $Interface / result
onready var special_label: Label = $Interface / special

func _ready() -> void :
	show_background()
	boss = create_boss()
	Event.listen("gameplay_start", self, "start_fight")
	player.get_node("Death").connect("finished", self, "show_result", [LOST, "YOU LOSE"])
	special.connect("changed", self, "update_special_label")
	update_special_label()

# The windows from Panda's gateway room, without that room's walls.
func show_background() -> void :
	var room = preload("res://src/Levels/Gateway/gateway_panda.tscn").instance()
	var background = room.get_node("Background")
	room.remove_child(background)
	room.free()
	background.collision_layer = 0
	background.collision_mask = 0
	background.z_index = -10
	background.modulate = Color(0.6, 0.6, 0.6)
	background.position = Vector2(-400, -272)
	$Scenery.add_child(background)

func create_boss():
	var new_boss = boss_scene.instance()
	use_short_death(new_boss.get_node("BossDeath"))
	# Without its intro the boss is simply there, with no dialogue or cutscene.
	new_boss.get_node("Intro").active = false
	new_boss.get_node("Intro").manual_start = true
	new_boss.get_node("animatedSprite").animation = "idle"
	var achievements = new_boss.get_node_or_null("AchievementHandler")
	if achievements:
		achievements.free()
	$Objects.add_child(new_boss)
	new_boss.global_position = $BossPosition.global_position
	new_boss.connect("zero_health", self, "on_boss_defeated")
	new_boss.get_node("BossDeath").connect("finished", self, "show_result", [WON, "YOU WIN"])
	protect_from_desperation(new_boss)
	return new_boss

func protect_from_desperation(new_boss) -> void :
	var damage = player.get_node("Damage")
	for ability in new_boss.get_children():
		if ability is AttackAbility and ability.desperation_attack:
			ability.connect("ability_start", self, "set_damage_reduction", [damage, desperation_protection])
			ability.connect("ability_end", self, "set_damage_reduction", [damage, 0.0])

func set_damage_reduction(_ability, damage: Node, percent: float) -> void :
	damage.damage_reduction = percent

# Changing the script resets its exported values, so carry them over.
func use_short_death(death: Node) -> void :
	var values: = {}
	for property in death.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and property.usage & PROPERTY_USAGE_STORAGE:
			values[property.name] = death.get(property.name)
	death.set_script(preload("res://src/Gauntlet/ShortBossDeath.gd"))
	for property_name in values:
		death.set(property_name, values[property_name])

func start_fight() -> void :
	state = FIGHTING
	Event.emit_signal("play_boss_music")
	Event.emit_signal("boss_health_appear", boss)
	Event.emit_signal("boss_start", boss)
	boss.emit_signal("intro_concluded")

func on_boss_defeated() -> void :
	if state == FIGHTING and player.has_health():
		state = ENDING
		# Nothing that is still in the air may turn the win into a loss.
		player.get_node("Damage").deactivate()
		player.get_node("CrushCheck").set_physics_process(false)
		Event.emit_signal("disable_unneeded_objects")

func show_result(new_state: int, text: String) -> void :
	if state == WON or state == LOST:
		return
	state = new_state
	# Also keeps the pause menu closed, so that its button can mean retry.
	player.stop_listening_to_inputs()
	result.text = text + "\nPRESS START TO RETRY"
	result.visible = true

func update_special_label() -> void :
	special_label.text = "SPECIAL READY" if special.available else ""

func _process(_delta: float) -> void :
	# Alt+Enter is fullscreen, but also counts as the Enter of "pause".
	if (state == WON or state == LOST) and Input.is_action_just_pressed("pause") and not Input.is_action_pressed("fullscreen"):
		GameManager.restart_level()
