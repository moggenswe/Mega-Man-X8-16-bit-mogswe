extends "res://src/Actors/Player.gd"
# X's movement, collision and health with a Maverick drawn on top.
# Upgrades from the save file are ignored, so every attempt starts the same.

func _ready() -> void :
	# Only X's own sprite is hidden: dash smoke and similar effects are its children.
	animatedSprite.self_modulate.a = 0.0
	for part in armor_sprites:
		part.visible = false
	# X's weapons are never used. Some of them run every frame and fail until the
	# level start has filled the weapon list, which is late when started with F6.
	for weapon in get_node("Shot").get_children():
		weapon.set_physics_process(false)

func equip_parts(_collectible: String) -> void :
	pass
