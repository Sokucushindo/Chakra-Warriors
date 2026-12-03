extends Node
## Ame savaş yetimi başlangıcı: Rinnegan, aile, yetim arkadaşlar takımda, köy kapıları; görüntü
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Yetim", "gender": "m", "clan": "none", "element": "suiton", "village": "ame", "origin": "orphan", "hair_style": "uzun", "hair": Color(0.7, 0.15, 0.18), "top": Color(0.3, 0.3, 0.34), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.85, 0.78), "eye": Color(0.5, 0.45, 0.6), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(8.0)
	Hud.close_dialog()
	var pr = Game.profile
	var lk: Dictionary = pr.get("look", {})
	print("AO home=%s yetim=%s goz_r=%s goz_l=%s" % [Progress.home(), pr.get("orphan_start"), lk.get("eye_r"), lk.get("eye_l")])
	var fam := []
	for rel in ["baba", "anne", "kardeş"]:
		var id: String = LazyFx.g("Kin").id_of(rel)
		fam.append("%s:%s" % [rel, Friends.all().get(id, {}).get("status", "?")])
	print("AO aile=", fam)
	print("AO yetimler=", pr.get("orphans"), " heir=", pr.get("aka_heir"))
	print("AO takim=", Friends.party_ids().map(func(i): return Friends.all()[i]["name"]))
	var kinds := {}
	for it in Interact.items:
		if LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == "ame":
			var k := String(it.get("kind", "")) + ":" + String(it.get("room", ""))
			kinds[k] = int(kinds.get(k, 0)) + 1
	print("AO ame etkilesim=", kinds)
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 55
	cam.global_position = pl.global_position - pl.face_dir() * -5.0 + Vector3(2, 2.2, 0)
	cam.global_position = pl.global_position + pl.face_dir() * 5.0 + Vector3(1.5, 1.8, 0)
	cam.look_at(pl.global_position + Vector3.UP * 1.0)
	await _w(1.0)
	await main.shot("ao_baslangic")
	var hp: Vector3 = pl.global_position + Vector3.UP * 1.45
	cam.fov = 24
	cam.global_position = hp + pl.face_dir() * 1.1
	cam.look_at(hp)
	await _w(0.6)
	await main.shot("ao_goz")
	get_tree().quit()
