extends Node
## Yolda görev takımı (Discord sunakoyu.png): takım yalnız köyü ile görev yeri arasındaki hatta görülür. Çıktı "RT ..."
var main: Node


func _try(where: String, pm: Vector2) -> void:
	var pl = main.player
	var w := Game.from_map(pm)
	pl.respawn(Vector3(w.x, Game.ground_height(w.x, w.z) + 1.0, w.z))
	await get_tree().create_timer(2.0).timeout
	var got := 0
	var vids := {}
	for i in 30:
		WorldDay._road_t = 0.0
		WorldDay._road(0.1)
		for g in WorldDay._groups:
			for n in g["nodes"]:
				if is_instance_valid(n) and n.has_meta("world_person"):
					var p = WorldPeople.get_p(String(n.get_meta("world_person")))
					vids[String(p.get("village", "?"))] = true
					got += 1
		if got > 0:
			break
	print("RT %s: takım=%d köyleri=%s" % [where, got, str(vids.keys())])
	for g in WorldDay._groups:
		for n in g["nodes"]:
			if is_instance_valid(n):
				n.queue_free()
	WorldDay._groups.clear()
	WorldDay._stage.clear()


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	for i in 40:
		if WorldPeople.data().get("init", false):
			break
		await get_tree().create_timer(0.5).timeout
	Game.profile.erase("active_mission")
	WorldDay.D()["runs"] = []
	var run = WorldDay.dispatch("konoha", true)
	print("RT konoha takımı görev: %s yer=%s" % [run.get("what", "?"), str(run.get("dest", "?"))])
	var sv: Dictionary = Game.village("suna")
	var kv: Dictionary = Game.village("konoha")
	var sc := Vector2(float(sv["x"]), float(sv["y"]))
	var kc := Vector2(float(kv["x"]), float(kv["y"]))
	var dst := Vector2(float(run["dest"][0]), float(run["dest"][1]))
	# hattan uzak çöl noktası: Suna'nın dışında, hattın ters yanında
	var far := sc + (sc - kc).normalized().rotated(1.2) * (float(sv.get("r", 300)) + 500.0)
	print("RT çöl noktası hatta uzaklık=%.0f" % WorldDay._run_dist(run, far))
	await _try("suna_çölü", far)
	await _try("hattın_üstü", kc.lerp(dst, 0.6))
	get_tree().quit()
