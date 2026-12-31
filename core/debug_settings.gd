class_name DebugSettings
## Playtesting toggles shared by the match, the fighters and the UI.

## Draw active hitboxes (red), hurtboxes (yellow) and intangibility.
static var show_hitboxes := false
## Show the training overlay with states, velocities and the last hit's numbers.
static var show_training_info := false
## Show each CPU's situation, tactic and plan in the training overlay, and
## draw what it perceives (F3).
static var show_ai_debug := false


static func toggle(action: StringName) -> void:
	match action:
		InputActions.TOGGLE_HITBOXES:
			show_hitboxes = not show_hitboxes
		InputActions.TOGGLE_TRAINING_INFO:
			show_training_info = not show_training_info
		InputActions.TOGGLE_AI_DEBUG:
			show_ai_debug = not show_ai_debug
			if show_ai_debug:
				show_training_info = true


static func handle_shortcut(event: InputEvent) -> bool:
	for action: StringName in [InputActions.TOGGLE_HITBOXES, InputActions.TOGGLE_TRAINING_INFO, InputActions.TOGGLE_AI_DEBUG]:
		if event.is_action_pressed(action):
			toggle(action)
			return true
	return false
