extends Node
## Konoha düzeltmeleri: Hokage kapısı, oyuncu evinin girişi, kanal kıvrımları (eklem taşları)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _inward(dp: Vector3) -> Vector3:
	var inward := Vector3.FORWARD
	var best := 1e9
	for k in 16:
		var dv := Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0))
		var q := PhysicsRayQueryParameters3D.create(dp + Vector3(0, 3.5, 0), dp + Vector3(0, 3.5, 0) + dv * 12.0)
		var r := get_viewport().get_world_3d().direct_space_state.intersect_ray(q)
		if not r.is_empty() and (r["position"] as Vector3).distance_to(dp) < best:
			best = (r["position"] as Vector3).distance_to(dp)
			inward = dv
	return inward


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(6.0)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 60
	cam.current = true
	var doors := {}
	for it in Interact.items:
		var rm := String(it.get("room", ""))
		if rm in ["kage", "hokage"] and LazyFx.g("VillageFall").vid_at(it["pos"], 1.2) == "konoha":
			doors["kage"] = it["pos"]
		if rm == "home_player" and String(it.get("home_of", "")) == "konoha":
			doors["home"] = it["pos"]
	if OS.get_environment("KAGEDOOR") != "":   # Hokage kapısı: önden, 45 derece, neredeyse yandan (gövdeye oturuşu)
		var dk: Vector3 = doors["kage"]
		pl.global_position = dk + Vector3(40, 0, 40)
		await _w(2.0)
		var inw := _inward(dk)
		var side := inw.cross(Vector3.UP)
		var ang := [0.0, 45.0, 78.0]
		for k in 3:
			var a := deg_to_rad(ang[k])
			var dirv: Vector3 = (-inw * cos(a) + side * sin(a)).normalized()
			cam.global_position = dk + dirv * [13.0, 10.0, 8.0][k] + Vector3(0, 2.0, 0)
			cam.look_at(dk + inw * 1.5 + Vector3(0, 2.6, 0))
			await _w(1.2)
			await main.shot("kd_%d" % k)
		get_tree().quit()
		return
	for key in doors:
		var dp: Vector3 = doors[key]
		pl.global_position = dp + Vector3(40, 0, 40)
		await _w(2.0)
		# önü açık açılar: kapıya 8 m'den bakan ve arada engel olmayan iki yön
		var picks := []
		for k in 16:
			var dv := Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0))
			var cp: Vector3 = dp + dv * (12.0 if key == "kage" else 8.0) + Vector3(0, 2.4, 0)
			var q := PhysicsRayQueryParameters3D.create(cp, dp + Vector3(0, 1.5, 0))
			q.exclude = [pl.get_rid()]
			if get_viewport().get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				picks.append(cp)
		print("KF %s acik aci=%d" % [key, picks.size()])
		for k in 2:
			if picks.is_empty():
				break
			cam.global_position = picks[(k * picks.size() / 2) % picks.size()]
			cam.look_at(dp + Vector3(0, 1.8, 0))
			await _w(1.2)
			await main.shot("kf_%s_%d" % [key, k])
	get_tree().quit()
	return
	# kanal kıvrımları: ardışık kanal su kayıtlarında en büyük yön değişimi
	var ws: Array = Game.water_list.filter(func(e): return absf((e[2] as Vector2).x - 6.0) < 0.1 or absf((e[2] as Vector2).x - 3.0) < 0.1)
	var bends := []
	for i in range(1, ws.size()):
		var d := absf(wrapf(float(ws[i][3]) - float(ws[i - 1][3]), -PI, PI))
		if d > 0.12 and d < 1.0 and (ws[i][1] as Vector2).distance_to(ws[i - 1][1]) < 6.0:
			bends.append([d, ws[i]])
	bends.sort_custom(func(a, b): return a[0] > b[0])
	print("KF kanal kayit=%d kivrim=%d" % [ws.size(), bends.size()])
	for k in mini(4, bends.size()):
		var e: Array = bends[k * maxi(1, bends.size() / 4)][1] if k * maxi(1, bends.size() / 4) < bends.size() else bends[k][1]
		var c := Vector3((e[1] as Vector2).x, float(e[4]), (e[1] as Vector2).y)
		pl.global_position = c + Vector3(30, 5, 30)
		await _w(2.0)
		var yw: float = e[3]
		var perp := Vector3(cos(yw), 0, -sin(yw))
		cam.global_position = c + perp * 11.0 + Vector3(0, 5.0, 0)
		cam.look_at(c)
		await _w(1.2)
		await main.shot("kf_kanal_%d" % k)
	get_tree().quit()
