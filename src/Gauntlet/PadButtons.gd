extends Node
# The gauntlet's own controller buttons. They only apply while this node is in the
# scene: the normal game's buttons come back afterwards, and this mapping is not saved.

const BUTTONS: = {
	"jump": JOY_XBOX_A, 
	"fire": JOY_XBOX_X, 
	"alt_fire": JOY_L2, 
	"dash": JOY_R2, 
	"select_special": JOY_SELECT, 
	"pause": JOY_START, 
}
# Select + L2 resets the checkpoint in debug mode, and is special + knee here.
const UNUSED: = ["debug", "debug2"]
const ANY_PAD: = -1

var replaced: = {}

func _enter_tree() -> void :
	for action in BUTTONS:
		remove_pad_events(action)
		var event = InputEventJoypadButton.new()
		event.device = ANY_PAD
		event.button_index = BUTTONS[action]
		InputMap.action_add_event(action, event)
	for action in UNUSED:
		remove_pad_events(action)

func _exit_tree() -> void :
	for action in replaced:
		remove_events(action)
		for event in replaced[action]:
			InputMap.action_add_event(action, event)
	replaced.clear()

func remove_pad_events(action: String) -> void :
	replaced[action] = []
	for event in InputMap.get_action_list(action):
		if is_pad(event):
			replaced[action].append(event)
	remove_events(action)

func remove_events(action: String) -> void :
	for event in InputMap.get_action_list(action):
		if is_pad(event):
			InputMap.action_erase_event(action, event)

func is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion
