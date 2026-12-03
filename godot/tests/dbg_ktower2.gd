extends Node
## Konoha yuvarlak kule: içeri gir, alanları çok açıdan çek, merdiven / döşeme yüksekliklerini ışınla ölç, kişileri say
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	var door := {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["kage", "hokage"] and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == "konoha":
			door = it
	pl.global_position = door["pos"] + Vector3(0, 0.3, 0)
	if OS.get_environment("TOD") != "":
		Game.world.env.time_of_day = float(OS.get_environment("TOD"))
		await _w(1.5)
	await _w(0.5)
	if OS.has_environment("OUTX"):
		var tl0 := Time.get_ticks_usec()
		for f in 900:
			await get_tree().process_frame
			var tn0 := Time.get_ticks_usec()
			if (tn0 - tl0) / 1000.0 > 60.0:
				print("KT2 DIS uzun kare #%d %.0f ms" % [f, (tn0 - tl0) / 1000.0])
			tl0 = tn0
	var t0 := Time.get_ticks_msec()
	await Interiors.inst.enter(door)
	print("KT2 giris suresi %d ms" % (Time.get_ticks_msec() - t0))
	var worst := 0.0
	var tl := Time.get_ticks_usec()
	for f in 180:
		await get_tree().process_frame
		var tn := Time.get_ticks_usec()
		if (tn - tl) / 1000.0 > 60.0:
			print("KT2 uzun kare #%d %.0f ms kuyruk=%d" % [f, (tn - tl) / 1000.0, Interiors.inst.spawn_q.size()])
		worst = maxf(worst, (tn - tl) / 1000.0)
		tl = tn
	print("KT2 giris sonrasi 3 sn: en uzun kare %.0f ms, FPS %d" % [worst, Engine.get_frames_per_second()])
	var IN = Interiors.inst
	print("KT2 kisi=%d" % IN.npcs.size())
	var ss = get_viewport().get_world_3d().direct_space_state
	# merdiven / döşeme profili
	for line in [["sol_merdiven", -9.0, 3.5, 13.5, 0.0], ["sag_merdiven", 9.0, 3.5, 13.5, 0.0], ["makam_merdiveni", 0.0, 17.0, 28.0, 4.6], ["koridor", -12.0, 13.0, 16.5, 4.6]]:
		var ys := []
		var d: float = line[2]
		while d <= float(line[3]) + 0.01:
			var q := PhysicsRayQueryParameters3D.create(IN.L(line[1], float(line[4]) + 4.5, d), IN.L(line[1], float(line[4]) - 0.6, d))
			q.exclude = [pl.get_rid()]
			var r := ss.intersect_ray(q)
			ys.append("%.1f" % ((r["position"].y - IN.origin.y) if not r.is_empty() else -9.0))
			d += 1.0
		print("KT2 %s: %s" % [line[0], " ".join(ys)])
	Hud.show_game_hud(false)
	var cam := Camera3D.new()
	IN.room.add_child(cam)
	cam.fov = 70
	cam.current = true
	pl.visible = false
	# (ad, göz x,y,d, bakış x,y,d)
	var md2y := 21.5
	var shots := [
		["giris", 0, 1.7, 1.2, 0, 2.5, 12],
		["salon_tavan", 0, 1.6, 3.0, 0, 6.5, 9],
		["tezgah", 0, 1.7, 5.0, -7, 1.0, 9],
		["bekleme", -2, 1.7, 4.5, 7, 0.8, 7],
		["merdiven_sol", -4.0, 2.0, 3.0, -9, 2.6, 9],
		["merdiven_sag_yan", 4.0, 3.0, 9.0, 9, 2.3, 7.0],
		["gorev_salonu", 0, 1.8, 16.0, 0, 1.0, 22],
		["gorev_salonu2", -8, 2.2, 27.0, 1, 0.8, 19],
		["kat1_koridor", -13, 6.3, 14.8, 4, 5.4, 14.8],
		["kat1_salona", 0, 6.4, 13.2, 0, 1.0, 4],
		["toplanti", -5.0, 6.6, 18.0, -10, 5.0, 24],
		["bekleme_oda", 13.5, 6.4, 18.0, 8, 5.0, 21],
		["arsiv", 11.0, 6.4, 24.0, 6.5, 5.2, 26.5],
		["makam_merdiveni", 0, 6.4, 15.0, 0, 7.5, 24],
		["kat2_hol", 0, 11.0, 18.6, 0, 9.6, 29],
		["kat2_galeri", -12, 10.9, 14.0, 6, 9.6, 16.5],
		["kat2_salona", 0, 10.8, 13.4, 0, 2.0, 5],
		["tavan", 0, 2.0, 9.0, 0, 13.8, 15],
		["danisman", -6.0, 10.9, 19.0, -11, 9.0, 25],
		["kutuphane", 12.5, 10.9, 19.0, 6, 9.5, 24.5],
		["makam", 0, 11.0, 31.5, 0, 10.0, 42],
		["pencere_zemin", -11.5, 2.0, 15.0, -20, 2.4, 13],
		["pencere_kat2", -11.0, 10.9, 13.0, -20, 10.4, 7],
		["pencere_salon", 0, 1.7, 8.0, 12, 6.5, 2],
		["pencere_kutuphane", 9.5, 10.9, 24.0, 14, 10.8, 28.5],
		["otur_memur", 0.6, 1.3, md2y - 1.7, 0, 0.8, md2y + 0.9],
		["otur_toplanti", -7.6, 6.2, 20.0, -9.6, 5.3, 22.6],
		["otur_jonin", 7.4, 5.9, 20.0, 8.6, 5.2, 21.85],
		["otur_kutuphane", 9.3, 10.3, 21.6, 11.45, 9.6, 22.8],
		["otur_sekreter", -2.4, 10.4, 26.4, -3.4, 9.8, 28.6],
		["otur_danisman", -11.8, 10.4, 21.4, -10.0, 9.5, 23.5],
		["otur_bank", 4.7, 1.5, 3.9, 6.3, 0.6, 5.1],
	]
	if OS.has_environment("FPSX"):
		cam.global_position = IN.L(0, 1.7, 1.2)
		cam.look_at(IN.L(0, 2.5, 12))
		var lights := []
		var meshes := []
		for n in IN.room.find_children("*", "Light3D", true, false):
			lights.append(n)
		for n in IN.room.find_children("*", "MeshInstance3D", true, false):
			meshes.append(n)
		print("KT2 isik=%d golgeli=%d mesh=%d" % [lights.size(), lights.filter(func(l): return l.shadow_enabled).size(), meshes.size()])
		for step in ["hepsi", "golge_yok", "isik_yok", "mesh_yok"]:
			match step:
				"golge_yok":
					for l in lights: l.shadow_enabled = false
				"isik_yok":
					for l in lights: l.visible = false
				"mesh_yok":
					for m in meshes: m.visible = false
			await _w(2.5)
			print("KT2 FPS %s %d" % [step, Engine.get_frames_per_second()])
		get_tree().quit()
		return
	var only := OS.get_environment("ONLY")
	for s in shots:
		if only != "" and not String(s[0]) in only.split(","):
			continue
		cam.global_position = IN.L(s[1], s[2], s[3])
		cam.look_at(IN.L(s[4], s[5], s[6]))
		await _w(0.6)
		await main.shot("kt2_" + String(s[0]))
	get_tree().quit()
