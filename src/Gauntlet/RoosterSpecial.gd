extends "res://src/Gauntlet/MaverickAttack.gd"
# Fire walls, once per boss. Always takes the same share of the boss's health,
# so that every Maverick the audience can choose has an equally strong special.

signal changed

const WALL_TIME: = 1.2

export var fire_wall: PackedScene
export var health_share: = 0.25
onready var roar: AudioStreamPlayer2D = $rage
onready var explosion: AudioStreamPlayer2D = $explosion
var available: = true
var unhit_bosses: = []

# Read by the boss when it takes the damage.
var damage_to_bosses: = 0.0
var damage_to_weakness: = 0.0
var break_guards: = true
var bypass_shield: = true

func _ready() -> void :
	Event.listen("boss_start", self, "refill")

func refill(_boss = null) -> void :
	set_available(true)

func set_available(value: bool) -> void :
	available = value
	emit_signal("changed")

func _StartCondition() -> bool:
	return available and ._StartCondition()

func _Setup() -> void :
	._Setup()
	set_available(false)
	character.add_invulnerability(name)
	sprite.play_from("rage_prepare", 2)
	roar.play()

func _Update(delta: float) -> void :
	process_gravity(delta)
	if stage == 0 and sprite.is_done("rage_prepare"):
		sprite.play_from("rage_loop")
		Event.emit_signal("screenshake", 2.0)
		next_stage()
	elif stage == 1 and timer > 0.35:
		sprite.play_from("spit_prepare", 5)
		next_stage()
	elif stage == 2 and sprite.is_done("spit_prepare"):
		sprite.play_from("spit_loop")
		strike()
		next_stage()
	elif stage == 3:
		damage_bosses()
		if timer > 0.5 and unhit_bosses.empty():
			sprite.play_from("spit_end")
			next_stage()
	elif stage == 4 and sprite.is_done("spit_end"):
		EndAbility()

func _Interrupt() -> void :
	unhit_bosses.clear()
	# A short grace period, in case the boss has walked into Rooster meanwhile.
	Tools.timer_p(0.4, "remove_invulnerability", character, name)
	._Interrupt()

func strike() -> void :
	Event.emit_signal("screenshake", 2.0)
	explosion.play()
	var center: Vector2 = GameManager.camera.get_camera_screen_center()
	create_wall(Vector2(center.x - 151, center.y + 4))
	create_wall(Vector2(center.x + 151, center.y + 4))
	for boss in get_tree().get_nodes_in_group("Bosses"):
		if boss is Actor and boss.has_health():
			unhit_bosses.append(boss)
			create_wall(Vector2(boss.global_position.x, center.y + 4))

func damage_bosses() -> void :
	for boss in unhit_bosses.duplicate():
		if not is_instance_valid(boss) or not boss.has_health():
			unhit_bosses.erase(boss)
			continue
		var receiver = boss.get_node("Damage")
		var health = boss.current_health
		# Bosses halve damage during their own desperation attack. Cancel that out.
		damage_to_bosses = boss.max_health * health_share / receiver.damage_reduction
		receiver.damage(damage_to_bosses, self)
		if boss.current_health < health:
			unhit_bosses.erase(boss)

# Rooster's own fire wall, made harmless to both sides: strike() deals the damage.
func create_wall(wall_position: Vector2) -> void :
	var wall = fire_wall.instance()
	wall.get_node("DamageOnTouch").damage_group = "Nobody"
	wall.get_node("Damage").active = false
	get_tree().current_scene.add_child(wall)
	wall.global_position = wall_position
	Tools.timer(WALL_TIME, "on_boss_death", wall)
