extends Node
## Kusa'ya özel iç mekânlar: çay evi, han, silah dükkânı, eczane, ev (oyuncu evi / köy evi) — kişiler, etkileşimler, görüntü
var main: Node
var VV := "kusa"


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _door(room: String) -> Dictionary:
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == room and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == VV:
			return it
	return {}


func _ready() -> void:
	await get_tree().process_frame
	if OS.get_environment("VID") != "":
		VV = OS.get_environment("VID")
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "tenro" if VV == "kusa" else "none", "element": "katon", "village": VV, "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 70
	var plan := {"teahouse": [Vector3(-4.5, 2.4, 0.8), Vector3(1.5, 1.0, 8.0)], "inn": [Vector3(4.0, 2.4, 0.8), Vector3(-3.0, 1.0, 10.0)],
		"weapon_shop": [Vector3(-3.5, 2.4, 0.8), Vector3(2.0, 1.2, 7.0)], "pharmacy": [Vector3(-3.0, 2.2, 0.8), Vector3(1.0, 1.4, 6.8)],
		"home_player": [Vector3(-2.8, 2.0, 0.8), Vector3(1.5, 1.0, 7.0)], "secret_hq": [Vector3(-4.5, 2.6, 0.8), Vector3(2.0, 1.0, 8.0)],
		"academy": [Vector3(0, 2.4, 0.8), Vector3(0, 1.4, 12.0)], "kage": [Vector3(5.0, 2.6, 1.6), Vector3(-1.5, 1.6, 15.0)], "hokage": [Vector3(5.0, 2.6, 1.6), Vector3(-1.5, 1.6, 15.0)], "hospital": [Vector3(0, 2.0, 0.8), Vector3(0, 1.4, 8.0)]}
	if OS.get_environment("ONLY") != "":
		var keep := OS.get_environment("ONLY").split(",")
		for k in plan.keys():
			if not k in keep:
				plan.erase(k)
	for room in plan:
		var d := _door(room)
		print("KS %s kapi=%s" % [room, not d.is_empty()])
		if d.is_empty():
			continue
		pl.global_position = d["pos"] + Vector3(0, 0.3, 0)
		await _w(0.5)
		await Interiors.inst.enter(d)
		await _w(2.0)
		var IN = Interiors.inst
		print("KS %s oda=%s kisi=%d etk=%s" % [room, IN.inside, IN.npcs.filter(func(n): return is_instance_valid(n)).size(), IN.items.map(func(it): return it["kind"])])
		if OS.get_environment("LOFT") != "" and room in ["kage", "hokage"]:   # arşiv balkonu merdiveni: oyuncuyu bırak, durduğu yükseklik
			var R: float = 11.0 if VV == "kumo" else 10.0
			for pt in [Vector2(-R + 3.85, 4.1), Vector2(-R + 1.5, 9.0)]:
				pl.global_position = IN.L(pt.x, 4.5, pt.y)
				pl.velocity = Vector3.ZERO
				await _w(1.5)
				print("KS %s balkon nokta=%s y=%.2f" % [room, pt, pl.global_position.y - IN.L(0, 0, 0).y])
		cam.current = true
		cam.global_position = IN.L(plan[room][0].x, plan[room][0].y, plan[room][0].z)
		cam.look_at(IN.L(plan[room][1].x, plan[room][1].y, plan[room][1].z))
		await _w(1.2)
		await main.shot("ks_%s_%s" % [VV, room])
		if OS.get_environment("SHOT2") != "":   # ikinci açı: arkadan kapıya doğru
			cam.global_position = IN.L(plan[room][1].x, 2.3, plan[room][1].z)
			cam.look_at(IN.L(0, 1.0, 1.5))
			await _w(1.0)
			await main.shot("ks_%s_%s_b" % [VV, room])
		if OS.get_environment("FPS") != "":   # oyuncu gözünden 2 sn ortalama FPS (oda içinde)
			cam.current = false
			var acc := 0.0
			for q in 20:
				await _w(0.1)
				acc += Engine.get_frames_per_second()
			print("KS %s fps=%.0f" % [room, acc / 20.0])
		cam.current = false
		Interiors.inst.exit()
		await _w(2.0)
		print("KS %s cikis=%s uzaklik=%.1f" % [room, Interiors.inst.inside == "", pl.global_position.distance_to(d["pos"])])
	get_tree().quit()
