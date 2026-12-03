extends Node
## Kusa baskını: savunan / ayaklanan ninjaların klanları ve adları (Konoha klanı gelmemeli)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _desc(e) -> String:
	return "%s[%s eye=%s]" % [e.display_name, String(e.arch.get("clan", "")) if e.get("arch") is Dictionary else "?", e.get_meta("eyes").get("kind", 0) if e.has_meta("eyes") else 0]


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	Cheats.set_on("god", true)
	var kc := {}
	for p in WorldPeople.all().values():
		if String(p["village"]) == "kusa":
			kc[String(p["clan"])] = int(kc.get(String(p["clan"]), 0)) + 1
	print("KR kusa dunya kisileri klan=", kc)
	Kage.start_raid("iwa")
	await _w(6.0)
	print("KR savunan=", (Kage.raid["allies"] as Array).filter(func(e): return is_instance_valid(e)).map(func(e): return _desc(e)))
	print("KR akinci=", (Kage.raid["nodes"] as Array).filter(func(e): return is_instance_valid(e)).map(func(e): return _desc(e)).slice(0, 4))
	for e in Kage.raid["nodes"] + Kage.raid["allies"]:
		if is_instance_valid(e):
			e.queue_free()
	Kage.raid = {}
	# kaçak baskını (oyuncu köye saldırır): klan dalgası
	Orgs._raid = {"nodes": [], "t": 0.0}
	Orgs._raid_clans("kusa", 6)
	await _w(3.0)
	print("KR ayaklanan=", Orgs._spawned.filter(func(e): return is_instance_valid(e)).map(func(e): return _desc(e)), (Orgs._raid.get("nodes", []) as Array).filter(func(e): return is_instance_valid(e)).map(func(e): return _desc(e)))
	get_tree().quit()
