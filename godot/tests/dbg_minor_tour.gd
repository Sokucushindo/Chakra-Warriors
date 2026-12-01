extends Node
## Küçük köyler turu: her köyde etkileşim sayıları (tür), insan sayısı, kuşbakışı + sokak görüntüsü
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	Cheats.set_on("god", true)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 60
	cam.far = 3000
	var vids := OS.get_environment("VIDS").split(",", false) if OS.get_environment("VIDS") != "" else PackedStringArray(["ame", "kusa", "taki", "oto", "yu", "shimo", "tani", "nami", "konoha"])
	for vid in vids:
		await main.fast_travel(vid)
		await _w(6.0)
		Game.world.env.time_of_day = 0.45
		var pl = main.player
		var kinds := {}
		for it in Interact.items:
			if LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == vid:
				var k := String(it.get("kind", "")) + ":" + String(it.get("label", "")).get_slice(":", 0).substr(0, 18)
				kinds[k] = int(kinds.get(k, 0)) + 1
		var ppl := 0
		for n in get_tree().get_nodes_in_group("villagers"):
			if (n as Node3D).global_position.distance_to(pl.global_position) < 250.0:
				ppl += 1
		print("MT %s insan=%d etkilesim=%s" % [vid, ppl, str(kinds)])
		var c: Vector3 = pl.global_position
		cam.current = true
		cam.global_position = c + Vector3(60, 70, 60)
		cam.look_at(c)
		await _w(1.0)
		await main.shot("mt_%s_kus" % vid)
		cam.global_position = c + Vector3(0, 1.8, 0)
		cam.look_at(c + pl.face_dir() * 20.0 + Vector3.UP * 1.5)
		await _w(0.6)
		await main.shot("mt_%s_sokak" % vid)
		pl.cam.make_current()
	get_tree().quit()
