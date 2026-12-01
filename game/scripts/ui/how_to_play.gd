class_name HowToPlay
## How to play a minigame, from game/data/minigames.json: its name, its goal, and the touch and key controls.
## The minigame's intro card, its pause menu and the Practice cards' "?" all use this, so the rules read the
## same everywhere.


## Adds the rules to a column: the title (when with_title), the goal, and the Touch and Keys lines.
static func fill(box: VBoxContainer, info: Dictionary, with_title := true) -> void:
	if with_title:
		box.add_child(UiTheme.title(Lang.t(str(info.get("name", ""))).to_upper(), 50))
	var goal := UiTheme.label(Lang.t(str(info.get("goal", ""))), 22, UiTheme.CREAM)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(goal)
	for line in [[Lang.t("Touch: %s"), info.get("how_touch", "")], [Lang.t("Keys: %s"), info.get("how_keys", "")]]:
		if str(line[1]) == "":
			continue
		var l := UiTheme.label(str(line[0]) % Lang.t(str(line[1])), 20, UiTheme.LIME_LIGHT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
