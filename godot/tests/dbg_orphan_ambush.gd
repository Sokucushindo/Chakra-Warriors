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
	var d: Dictionary = WorldAkatsuki.D()
	d["leader"] = ""
	d["slots"] = []
	WorldAkatsuki.world_tick()
	var o: Dictionary = Game.profile["orphans"]
	var heir: Dictionary = WorldPeople.get_p(String(Game.profile["aka_heir"]))
	var lead: Dictionary = WorldPeople.get_p(String(o["lead"]))
	var girl: Dictionary = WorldPeople.get_p(String(o["girl"]))
	print("AM adlar: ", lead["name"], " (erkek) / ", girl["name"], " (kız)")
	var pos := Vector3(float(o["pos"][0]), 0, float(o["pos"][1]))
	main.player.respawn(Missions.open_ground(Vector3(pos.x, Game.ground_height(pos.x, pos.z), pos.z) + Vector3(15, 0, 0), 10.0))
	await _w(5.0)
	Aging.set_years(heir, 18.2)
	WorldAkatsuki.orphan_tick(0.1)
	await _w(1.0)
	print("AM pusucu=", WorldAkatsuki.amb_nodes.size(), " afiş=", Hud.last_dialog.substr(0, 60))
	for e in WorldAkatsuki.amb_nodes:
		e.die({"attacker": main.player})
	await _w(1.0)
	WorldAkatsuki.orphan_tick(0.1)
	print("AM kurtarıldı=", o.get("saved", false), " oğlan canlı=", WorldPeople.alive(lead))
	Game.profile["aka_t0"] = Aging.clock() - 99999.0
	WorldAkatsuki.world_tick()
	print("AM kurtarıldıktan sonra kurucu yetim mi=", WorldAkatsuki.exists() and String(d["leader"]) == String(heir["id"]), " örgüt=", WorldAkatsuki.exists())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
