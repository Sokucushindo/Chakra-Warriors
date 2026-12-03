extends Node
## Kusa iç mekânları: hastane (hol, koridor, koğuş, tedavi, ameliyathane, merdiven, üst kat) + meclis salonu iç tasarımı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _room(kind: String, shots: Array, tag: String) -> void:
	var d = Interact.items.filter(func(it): return String(it.get("room", "")) == kind and String(it.get("vid", "")) == "kusa")
	print("KR %s kapi=%d" % [kind, d.size()])
	if d.is_empty():
		return
	var pl = main.player
	pl.global_position = d[0]["pos"] + Vector3(0, 0.3, 0)
	await _w(0.5)
	await Interiors.inst.enter(d[0])
	await _w(2.5)
	var IN = Interiors.inst
	var who := []
	for n in IN.npcs:
		if is_instance_valid(n):
			var lq: Vector3 = n.global_position - IN.origin
			who.append("%s(%.1f,%.1f,%.1f)" % [n.get("display_override"), lq.x, lq.y, -lq.z])
	print("KR %s kisiler(%d)=%s" % [kind, who.size(), who])
	print("KR %s etkilesim=%s" % [kind, IN.items.map(func(it): return "%s@%.1f" % [it["kind"], (it["pos"] as Vector3).y - IN.origin.y])])
	if kind == "hospital":
		IN._prev[pl.get_instance_id()] = IN.L(11.3, 2.6, 28.7)   # ışınlama: duvardan geçme koruması geri çekmesin
		pl.global_position = IN.L(11.3, 2.6, 28.7)
		for q in 6:
			await _w(0.1)
			var lp: Vector3 = pl.global_position - IN.origin
			print("KR adim x=%.2f y=%.2f d=%.2f zemin=%s v=%s" % [lp.x, lp.y, -lp.z, pl.is_on_floor(), pl.velocity])
		var sp = pl.get_world_3d().direct_space_state
		var hit: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(IN.L(11.3, 6.0, 28.7), IN.L(11.3, -1.0, 28.7)))
		print("KR isin=%s" % [(hit["position"] as Vector3).y - IN.origin.y if not hit.is_empty() else "yok"])
		var hit2: Dictionary = sp.intersect_ray(PhysicsRayQueryParameters3D.create(IN.L(0.0, 6.0, 17.0), IN.L(0.0, -1.0, 17.0)))
		await _w(0.6)
		print("KR merdiven_ortasi_y=%.2f (beklenen ~1.9)" % (pl.global_position.y - IN.origin.y))
		IN._prev[pl.get_instance_id()] = IN.L(-7.0, 5.0, 12.5)
		pl.global_position = IN.L(-7.0, 5.0, 12.5)
		await _w(1.0)
		print("KR ust_kat_y=%.2f (beklenen 3.8)" % (pl.global_position.y - IN.origin.y))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 70
	cam.current = true
	for k in shots:
		cam.global_position = IN.L(k[1].x, k[1].y, k[1].z)
		cam.look_at(IN.L(k[2].x, k[2].y, k[2].z))
		await _w(1.6)
		print("KR fps %s_%s=%d" % [tag, k[0], Engine.get_frames_per_second()])
		await main.shot("%s_%s" % [tag, k[0]])
	cam.queue_free()
	Interiors.inst.exit()
	await _w(2.0)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	await _room("hospital", [["hol", Vector3(0, 2.0, 0.8), Vector3(0, 1.4, 8.0)], ["hol2", Vector3(-11, 2.4, 1.0), Vector3(6, 1.0, 5.0)],
		["koridor", Vector3(0, 1.7, 8.6), Vector3(0, 1.6, 30.0)], ["kogus", Vector3(-2.6, 2.4, 9.0), Vector3(-9.0, 0.6, 17.0)],
		["tedavi", Vector3(2.6, 2.2, 9.0), Vector3(9.0, 0.8, 13.0)], ["ameliyat", Vector3(2.8, 2.6, 16.6), Vector3(9.0, 0.8, 20.5)],
		["merdiven", Vector3(4.0, 2.4, 25.0), Vector3(11.0, 2.5, 32.0)], ["ust", Vector3(-2.6, 5.9, 9.0), Vector3(-9.0, 4.2, 16.0)],
		["yogun", Vector3(-2.6, 5.9, 22.0), Vector3(-9.0, 4.2, 30.0)]], "kh")
	await _room("kage", [["giris", Vector3(0, 2.2, 1.5), Vector3(0, 4.5, 20.0)], ["makam", Vector3(4.0, 7.0, 24.0), Vector3(0, 7.0, 33.9)],
		["yan", Vector3(-12.0, 7.0, 6.0), Vector3(13.0, 3.0, 20.0)], ["altkat", Vector3(-8.0, 2.0, 2.0), Vector3(14.0, 2.5, 12.0)]], "km")
	get_tree().quit()
