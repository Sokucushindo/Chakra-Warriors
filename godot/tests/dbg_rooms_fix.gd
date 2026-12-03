extends Node
## 2026-12-01 Discord hataları: restoranda arkadaşla oturma (gerçek oturak) + akademi sınıfı (giriş, koridor, sabit hocalar)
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
	var pl = main.player
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 70
	for room in ["bbq", "teahouse"]:
		var ds = Interact.items.filter(func(it): return String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == room)
		if ds.is_empty():
			print("RF %s kapisi yok" % room)
			continue
		var best = ds[0]
		for d in ds:
			if d["pos"].distance_to(pl.global_position) < best["pos"].distance_to(pl.global_position):
				best = d
		pl.global_position = best["pos"] + Vector3.UP * 0.3
		await _w(0.4)
		await Interiors.inst.enter(best)
		await _w(0.8)
		var vg = Villager.new()
		vg.role = "customer"
		vg.interior = true
		Interiors.inst.room.add_child(vg)
		vg.global_position = pl.global_position + Vector3(0, 0, -1.6)
		var ok: bool = Interiors.inst.seat_pair(vg)
		vg.home = vg.global_position
		vg.eat_mode = true
		vg.fixed_face = true
		vg.stand_face = vg.facing
		pl.model.play("sit", 0.2)
		pl.input_locked = 10.0
		await _w(1.5)
		var o: Vector3 = Interiors.inst.origin
		print("RF %s cift=%s oyuncu=%s arkadas=%s kalan_cift=%d" % [room, ok, pl.global_position - o, vg.global_position - o, Interiors.inst.pair_seats.size()])
		var mid: Vector3 = (pl.global_position + vg.global_position) * 0.5
		cam.current = true
		cam.global_position = mid + Vector3(2.4, 1.8, 0.4)
		cam.look_at(mid + Vector3.UP * 0.5)
		await _w(0.3)
		await main.shot("rf_%s" % room)
		cam.current = false
		pl.cam.make_current()
		pl.input_locked = 0.0
		Interiors.inst.exit()
		await _w(2.0)
	# akademi
	var ad = Interact.items.filter(func(it): return String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "academy")
	pl.global_position = ad[0]["pos"] + Vector3.UP * 0.3
	await _w(0.4)
	await Interiors.inst.enter(ad[0])
	var o2: Vector3 = Interiors.inst.origin
	print("RF akademi giris=%s" % [pl.global_position - o2])
	await _w(3.0)
	print("RF akademi 3sn=%s" % [pl.global_position - o2])
	var tpos := []
	for n in Interiors.inst.npcs:
		if is_instance_valid(n) and String(n.role) in ["sitter", "teacher"]:
			tpos.append([n.role, n.global_position - o2])
	print("RF hocalar ", tpos)
	await _w(4.0)
	var tpos2 := []
	for n in Interiors.inst.npcs:
		if is_instance_valid(n) and String(n.role) in ["sitter", "teacher"]:
			tpos2.append([n.role, n.global_position - o2])
	print("RF hocalar 4sn sonra ", tpos2)
	cam.current = true
	cam.global_position = o2 + Vector3(0, 3.4, -0.8)
	cam.look_at(o2 + Vector3(0, 0.8, -9.0))
	await _w(0.3)
	await main.shot("rf_akademi")
	get_tree().quit()
