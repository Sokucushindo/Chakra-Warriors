extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	WorldAkatsuki.world_tick()
	var it: Dictionary = {}
	for x in Interact.items:
		if String(x.get("kind", "")) == "hideout":
			it = x
	print("OH eski kapı kaydı=", not it.is_empty(), " örgüt=", WorldAkatsuki.exists())
	Progress.interact(it if not it.is_empty() else {"kind": "hideout", "pos": Vector3.ZERO})
	print("OH üye değil: ", Hud.last_dialog.substr(0, 80))
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = "x"
	d["slots"] = ["player", "", "", "", "", "", "", "", "", ""]
	if (d["cave"] as Array).size() < 2:
		d["cave"] = WorldAkatsuki._pick_cave()
	Lang.apply("en")
	main.player.respawn(it["pos"])
	await _w(1.0)
	Progress.interact(it)
	await _w(2.5)
	print("OH üye kapıdan girdi: oda=", Interiors.inst.inside)
	Interiors.inst.exit()
	await _w(2.0)
	print("OH çıkınca kapıya uzaklık=%.1f" % main.player.global_position.distance_to(it["pos"]))
	d["slots"] = ["", "", "", "", "", "", "", "", "", ""]
	d["me"] = {"test": "go"}
	Progress.interact(it)
	var wp = Game.profile.get("waypoint", [])
	print("OH sınavda: ", Hud.last_dialog.substr(0, 80), " işaret=", wp.slice(3) if wp is Array else wp, " mağaraya=%.0f" % (Vector3(float(wp[0]), 0, float(wp[2])).distance_to(WorldAkatsuki.cave_pos() * Vector3(1, 0, 1)) if wp is Array else -1.0))
	Hud.close_dialog()
	Menus.region_map(main)
	await _w(1.0)
	var found := false
	for l in get_tree().root.find_children("*", "Label", true, false):
		if "Akatsuki" in String(l.text) and l.is_visible_in_tree():
			found = true
			print("OH haritada: ", l.text)
	print("OH haritada mağara=", found)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
