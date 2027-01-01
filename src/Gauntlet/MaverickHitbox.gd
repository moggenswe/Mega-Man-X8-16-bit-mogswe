extends KinematicBody2D
# Damages bosses the way X's shots do: they look for bodies in "Player Projectile".
# Each target is hit once per activation.
# Node names must contain "Fire": Panda ignores low hits that do not.

export var damage: = 1.0
export var damage_to_bosses: = 1.0
export var damage_to_weakness: = 1.0
export var active: = false

# Read by shields and bosses.
var break_guards: = true
var bypass_shield: = true
var has_deflectable: = true

var targets: = []
var already_hit: = []
onready var shape: CollisionShape2D = $collisionShape2D
onready var shape_x: = shape.position.x

func _ready() -> void :
	shape.disabled = not active

func activate(direction: int) -> void :
	targets.clear()
	already_hit.clear()
	shape.position.x = shape_x * direction
	shape.set_deferred("disabled", false)
	active = true

func deactivate() -> void :
	shape.set_deferred("disabled", true)
	active = false

func hit(target: Node) -> void :
	if not target in targets:
		targets.append(target)

func leave(target: Node) -> void :
	targets.erase(target)

func deflect(_shield) -> void :
	pass

func get_facing_direction() -> int:
	return int(sign(shape.position.x)) if shape.position.x != 0 else 1

func _physics_process(_delta: float) -> void :
	if active:
		for target in targets.duplicate():
			if is_instance_valid(target) and not target in already_hit and deal_damage(target):
				already_hit.append(target)

# A boss is briefly invulnerable after every hit, so keep trying until the hit counts.
func deal_damage(target: Node) -> bool:
	var victim = target.get("character")
	if victim is Actor:
		var health = victim.current_health
		target.damage(damage, self)
		return victim.current_health < health
	target.damage(damage, self)
	return true
