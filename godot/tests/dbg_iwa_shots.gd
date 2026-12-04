extends Node
## Iwa yeni köy denetimi: köy kurulumunu bekler, Kage locası / kapılar / dükkân noktalarını yazar, CAMS ile çekim.
## CAMS="x,n,yükseklik,hx,hn;..." (köy yereli; yükseklik zeminden). ABS=1: yükseklik mutlak (köy tabanından).
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "iwa", "element": "doton", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.5, 0.3, 0.2), "eye": Color(0.2, 0.2, 0.2), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var v = Game.village("iwa")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	var vs = get_tree().current_scene.find_child("VillageStream", true, false)
	if vs != null:
		var rec = vs.request("iwa")
		var t = 0.0
		while not rec.get("done", false) and t < 240.0:
			await get_tree().create_timer(0.5).timeout
			t += 0.5
		print("IWAT koy hazir %.1f sn" % t)
	await get_tree().create_timer(4.0).timeout
	var kb = Stadium.kage_box("iwa")
	if kb == null:
		print("IWAT kage_box YOK")
	else:
		var m = Game.to_map(kb.global_position)
		print("IWAT kage_box %s yerel %d %d y%.1f koltuk %d yuz %s" % [kb.name, int(m.x - v["x"]), int(m.y - v["y"]), kb.global_position.y - float(v["base"]), (kb.get_meta("seats") as Array).size(), str(kb.get_meta("face"))])
	for it in Interact.items:
		var p: Vector3 = it["pos"]
		var mm = Game.to_map(p)
		if mm.distance_to(Vector2(v["x"], v["y"])) < 1300:
			print("IWAI %s %s %d %d y%.1f" % [it.get("kind", ""), String(it.get("label", "")).left(40), int(mm.x - v["x"]), int(mm.y - v["y"]), p.y - float(v["base"])])
	# kapı önleri: kapıdan 3 m dışarı -> kapıya ışın (arada katı engel var mı)
	var space = get_tree().current_scene.get_world_3d().direct_space_state
	for it in Interact.items:
		var p: Vector3 = it["pos"]
		var mm = Game.to_map(p)
		if mm.distance_to(Vector2(v["x"], v["y"])) > 1000 or it.get("kind", "") != "enter":
			continue
		var blocked := 0
		for k in 8:
			var a = TAU * k / 8.0
			var q = p + Vector3(sin(a) * 3.5, 1.0, cos(a) * 3.5)
			var rq = PhysicsRayQueryParameters3D.create(q, p + Vector3(0, 1.0, 0))
			rq.collision_mask = 1
			if not space.intersect_ray(rq).is_empty():
				blocked += 1
		print("IWAD %s kapali_yon %d/8" % [String(it.get("label", "")).left(36), blocked])
	# LAND="x,n,yükseklik;..." oyuncuyu köy tabanından o yüksekliğe bırakır, 3 sn sonra durduğu yüksekliği yazar (yürünür yüzey var mı)
	var lands: Array = Array(OS.get_environment("LAND").split(";", false))
	if OS.get_environment("LAND_BR") != "":
		var brs: Array = load("res://scripts/world/iwa_b/village.gd").dbg_bridges
		print("IWAB kopru sayisi (ilk 40) %d" % brs.size())
		for k in mini(8, brs.size()):
			var m: Vector3 = brs[k * maxi(1, brs.size() / 8)]
			lands.append("%.1f,%.1f,%.1f" % [m.x, m.z, m.y + 4.0])
	for spec in lands:
		var f = spec.split(",")
		var p = Vector3(c.x + float(f[0]), float(v["base"]) + float(f[2]), c.z - float(f[1]))
		main.player.respawn(p)
		await get_tree().create_timer(3.0).timeout
		var q: Vector3 = main.player.global_position
		print("IWAL %s,%s bırak y%.1f -> dur y%.1f kayma %.1f" % [f[0], f[1], float(f[2]), q.y - float(v["base"]), Vector2(q.x - p.x, q.z - p.z).length()])
	if OS.get_environment("CAMS") == "":
		get_tree().quit()
		return
	Hud.show_game_hud(false)
	main.world.env.time_of_day = 0.42
	WorldDay.auto = false
	var cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 5000.0
	get_tree().current_scene.add_child(cam)
	var i = 0
	var absy = OS.get_environment("ABS") != ""
	for spec in OS.get_environment("CAMS").split(";", false):
		var f = spec.split(",")
		var p = Vector3(c.x + float(f[0]), 0, c.z - float(f[1]))
		var tt = Vector3(c.x + float(f[3]), 0, c.z - float(f[4]))
		main.player.respawn(Vector3(p.x, Game.terrain_height(p.x, p.z) + 1.0, p.z))
		await get_tree().create_timer(2.5).timeout
		main.player.visible = false
		p.y = (float(v["base"]) if absy else Game.terrain_height(p.x, p.z)) + float(f[2])
		tt.y = (float(v["base"]) + float(f[5]) if f.size() > 5 else Game.terrain_height(tt.x, tt.z) + 4.0)
		cam.global_position = p
		cam.look_at(tt, Vector3.UP)
		cam.current = true
		await get_tree().create_timer(1.0).timeout
		await main.shot("iw_%02d" % i)
		if OS.get_environment("FPS") != "":
			var f0 = Engine.get_frames_drawn(); var t0 = Time.get_ticks_msec()
			await get_tree().create_timer(float(OS.get_environment("FPS"))).timeout
			print("IWFPS %d %.1f" % [i, (Engine.get_frames_drawn() - f0) * 1000.0 / float(Time.get_ticks_msec() - t0)])
		i += 1
	# HOLD=sn: oyun kamerasıyla köy içinde (ana yol, merkeze bakar) bekle; oyunun kendi "FPS n dk" log satırları için
	if OS.get_environment("HOLD") != "":
		cam.current = false
		main.player.visible = true
		Hud.show_game_hud(true)
		var hp := Vector2(420.0, -130.0)
		main.player.respawn(Vector3(c.x + hp.x, Game.terrain_height(c.x + hp.x, c.z - hp.y) + 1.0, c.z - hp.y))
		main.player.yaw = rad_to_deg(atan2(hp.x, -hp.y))
		var t0 := Time.get_ticks_msec()
		var f0 := Engine.get_frames_drawn()
		while Time.get_ticks_msec() - t0 < int(float(OS.get_environment("HOLD")) * 1000.0):
			await get_tree().create_timer(10.0).timeout
			print("IWAHOLD %.0f sn FPS %.1f" % [(Time.get_ticks_msec() - t0) / 1000.0, Engine.get_frames_per_second()])
		print("IWAHOLD ortalama FPS %.1f" % ((Engine.get_frames_drawn() - f0) * 1000.0 / float(Time.get_ticks_msec() - t0)))
	get_tree().quit()
