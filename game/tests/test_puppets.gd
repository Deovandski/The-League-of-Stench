extends TestSuite
## Every hero builds into a puppet with the parts its rig lists.


func test_puppets_build() -> void:
	for h in GameData.heroes:
		var p := HeroPuppet.new().setup(str(h["id"]))
		var rig := GameData.rig(str(h["id"]))
		var root: Node2D = p.get_child(0)
		for part in rig["order"]:
			check(root.get_node_or_null(str(part)) != null, "%s has its %s" % [h["id"], part])
		var head := root.get_node_or_null("head")
		check(head != null and head.get_child_count() == 2, "%s has idle and action faces" % h["id"])
		p.free()


func test_selecting_starts_the_action() -> void:
	var p := HeroPuppet.new().setup("bafo")
	p.selected = true
	check(p.selected, "selected")
	p.selected = false
	p.dim = 1.0
	check(p.modulate.r < 0.7, "dimmed when another hero is picked")
	p.free()


func test_every_hero_has_a_move_style() -> void:
	for h in GameData.heroes:
		check(HeroPuppet.MOVES.has(h["id"]) and HeroPuppet.MOVES[h["id"]].has("style"), "%s has a move style" % h["id"])
