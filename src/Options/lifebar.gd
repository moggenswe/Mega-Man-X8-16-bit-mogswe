extends NinePatchRect
onready var current: TextureProgress = $current

onready var original_pos = Vector2(rect_position.x, rect_size.x)
var original_max_health = 16

# Pause.tscn geometry: frame is 39px wide with patch_margin_left 4 +
# patch_margin_right 3 = 7px of chrome, over a 64px fill rect at max_value 32.
const PIXELS_PER_HP: = 2.0
const CHROME_WIDTH: = 7.0

func _ready() -> void :
	pass

func _process(_delta: float) -> void :
	if visible and GameManager.player:
		var max_health = GameManager.player.max_health
		# Equivalent to the original 32 * inverse_lerp(0, 32, current_health),
		# which simplifies to current_health. max_value stays at the scene's 32:
		# bar_fill.png is 64px wide for 32 HP, i.e. 2px per HP, and is drawn at
		# native size rather than stretched to the control - see HUD.gd.
		current.value = GameManager.player.current_health

		# Only the frame is resized. The original handled growth alone
		# (s > 0), so a below-default max health left a full-width frame around
		# a 2px fill; stating the geometry directly covers both directions.
		var frame_width = CHROME_WIDTH + max_health * PIXELS_PER_HP
		if rect_size.x != frame_width:
			rect_size.x = frame_width
			rect_position.x = original_pos.x - (max_health - original_max_health)
		
