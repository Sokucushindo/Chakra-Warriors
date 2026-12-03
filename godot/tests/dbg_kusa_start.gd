extends Node
## Kusa'da Tenrō klanıyla yeni oyun: doğuş yeri, akademi / hastane / eğitmen kapıları, hikâye adımı, klan teknikleri, hata yok mu
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Kusa Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(8.0)
	Hud.close_dialog()
	var pl = main.player
	var v: Dictionary = Game.village("kusa")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	print("KS home=%s klan=%s koy_merkezine=%.0f m" % [Progress.home(), Game.profile.get("clan"), Vector2(pl.global_position.x - c.x, pl.global_position.z - c.z).length()])
	var kinds := {}
	for it in Interact.items:
		if LazyFx.g("VillageFall").vid_at(it["pos"], 1.3) == "kusa":
			var k := String(it.get("kind", "")) + ":" + String(it.get("room", ""))
			kinds[k] = int(kinds.get(k, 0)) + 1
	print("KS kusa etkilesim=", kinds)
	print("KS hikaye adimi=%s gorev=%s" % [Game.profile.get("story", -1), Progress.objective_text() if Progress.has_method("objective_text") else ""])
	print("KS klan teknikleri=", ClanWorld.clan_jutsu_ids("tenro"))
	print("KS ogrenilen=", Game.profile.get("learned", []))
	print("KS hastane=%s" % [Progress.hospital_pos() - c if Progress.has_method("hospital_pos") else "?"])
	var ad = Interact.items.filter(func(it): return String(it.get("room", "")) == "academy" and String(it.get("vid", "")) == "kusa")
	if not ad.is_empty():
		pl.global_position = ad[0]["pos"] + Vector3.UP * 0.3
		await _w(0.5)
		await Interiors.inst.enter(ad[0])
		await _w(2.0)
		var tchr := []
		for n in Interiors.inst.npcs:
			if is_instance_valid(n) and String(n.role) in ["sitter", "teacher"]:
				tchr.append(String(n.get("display_override")))
		print("KS akademi hocalari=", tchr)
		await main.shot("ks_akademi")
		Interiors.inst.exit()
		await _w(2.0)
	await main.shot("ks_disari")
	get_tree().quit()
