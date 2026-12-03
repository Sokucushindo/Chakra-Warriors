extends Node
## Kusa meclis binası (ön, yan, harita yazısı, kapıya girince ofis) + kapı yeri (sursuz: levha + nöbetçi)
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	var d = Interact.items.filter(func(it): return String(it.get("room", "")) == "kage" and String(it.get("vid", "")) == "kusa")
	print("KCO kapi=%d" % d.size())
	var dp: Vector3 = d[0]["pos"]
	pl.global_position = dp + Vector3(0, 0.3, 4.0)
	await _w(3.0)
	print("KCO harita=", Interact.landmarks(pl.global_position, 60.0).map(func(x): return x["name"]))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 60
	for k in [["on", Vector3(0, 3.0, 20.0)], ["yan", Vector3(-22.0, 6.0, 14.0)], ["ust", Vector3(8.0, 30.0, 30.0)]]:
		cam.global_position = dp + k[1]
		cam.look_at(dp + Vector3(0, 4.0, -4.0))
		await _w(0.6)
		await main.shot("kco_" + k[0])
	cam.current = false
	pl.global_position = dp + Vector3(0, 0.3, 0.5)
	await _w(0.5)
	await Interiors.inst.enter(d[0])
	await _w(2.0)
	print("KCO ofis=", Interiors.inst.inside)
	Interiors.inst.exit()
	await _w(2.0)
	# kapı yeri
	var v: Dictionary = Game.village("kusa")
	var ga: float = deg_to_rad(float(v["gates"][0]))
	var gp: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])) + Vector2(sin(ga), cos(ga)) * float(v["r"]) * 1.02)
	gp.y = Game.ground_height(gp.x, gp.z)
	pl.global_position = gp + Vector3.UP * 0.5
	await _w(4.0)
	cam.current = true
	var inward: Vector3 = (Game.from_map(Vector2(float(v["x"]), float(v["y"]))) - gp)
	inward.y = 0
	inward = inward.normalized()
	cam.global_position = gp - inward * 25.0 + Vector3.UP * 9.0
	cam.look_at(gp + inward * 20.0)
	await _w(0.6)
	await main.shot("kco_kapi")
	get_tree().quit()
