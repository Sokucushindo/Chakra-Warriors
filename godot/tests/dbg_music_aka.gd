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
	Sfx.music("koy")
	var g := {}
	for k in Sfx.music_groups:
		g[k] = (Sfx.music_groups[k] as Array).size()
	print("MU gruplar=", g)
	print("MU normal köyde=", main._music_state())
	var d: Dictionary = WorldAkatsuki.D()
	if not WorldAkatsuki.exists():
		var cs = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["level"]) >= 60)
		d["leader"] = String(cs[0]["id"])
		d["slots"] = [String(cs[0]["id"]), String(cs[1]["id"]), "", "", "", "", "", "", "", ""]
		d["cave"] = WorldAkatsuki._pick_cave()
	var cp: Vector3 = WorldAkatsuki.cave_pos()
	main.player.respawn(cp + Vector3(60, 2, 60))
	await _w(2.0)
	print("MU normal mağara yakını=", main._music_state())
	Interiors.inst.enter({"pos": main.player.global_position, "out": main.player.global_position, "room": "akatsuki_cave", "kind": "enter"})
	await _w(4.0)
	print("MU mağara içi=", main._music_state())
	Interiors.inst.exit()
	await _w(3.0)
	Orgs.flags()["rogue"] = true
	var was_rogue: bool = Orgs.is_rogue()
	if not was_rogue:
		Orgs.defect()
		Hud.close_dialog()
	main.player.respawn(Game.from_map(Vector2(Game.village("konoha")["x"], Game.village("konoha")["y"])) + Vector3(0, 5, 0))
	await _w(2.0)
	print("MU kaçak köyde=", main._music_state(), " (kaçak=", Orgs.is_rogue(), ")")
	main._fight_t = Time.get_ticks_msec() / 1000.0
	print("MU kaçak dövüşte=", main._music_state())
	main._fight_t = 0.0
	(d["slots"] as Array)[2] = "player"
	print("MU Akatsuki üyesi dışarıda=", main._music_state())
	Sfx.music(main._music_state())
	await _w(1.0)
	print("MU çalan grup=", Sfx.music_name)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
