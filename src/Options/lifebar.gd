extends NinePatchRect
onready var current: TextureProgress = $current

onready var original_pos = Vector2(rect_position.x, rect_size.x)
var original_max_health = 16

# Pause.tscn geometry: frame is 39px wide with patch_margin_left 4 +
# patch_margin_right 3 = 7px of chrome, over a 64px fill rect at max_value 32.
const PIXELS_PER_HP: = 2.0
const CHROME_WIDTH: = 7.0
const FILL_LEFT_MARGIN: = 4.0

func _ready() -> void :
	pass

func _process(_delta: float) -> void :
	if visible and GameManager.player:
		var max_health = GameManager.player.max_health
		current.max_value = max_health
		current.value = GameManager.player.current_health

		# Same pre-sized-for-32-HP arrangement as the in-game X Bar: the fill
		# rect is 64px wide at max_value 32 (2px per HP) and the frame grows
		# around it. The original only handled growth (s > 0), so 1 max HP left
		# a full-width frame holding a 2px sliver. Size both to the actual max
		# instead, keeping the bar centred where it has always been.
		var fill_width = max_health * PIXELS_PER_HP
		var frame_width = CHROME_WIDTH + fill_width
		if rect_size.x != frame_width:
			rect_size.x = frame_width
			rect_position.x = original_pos.x - (max_health - original_max_health)
			current.margin_left = FILL_LEFT_MARGIN
			current.margin_right = FILL_LEFT_MARGIN + fill_width
		
