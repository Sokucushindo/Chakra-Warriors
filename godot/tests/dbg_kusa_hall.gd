extends Node
## Kusa meclis salonu (iç): giriş, merdivenden üst kata çıkış (rampa çarpışması), makam, pencere ilüzyonu; insanlar ve etkileşimler
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	if OS.get_environment("LEADER") != "":
		Game.profile["rank"] = 6
	var d = Interact.items.filter(func(it): return String(it.get("room", "")) == "kage" and String(it.get("vid", "")) == "kusa")
	print("KH kapi=%d %s" % [d.size(), d.map(func(it): return it["pos"])])
	pl.global_position = d[0]["pos"] + Vector3(0, 0.3, 0)
	await _w(0.5)
	await Interiors.inst.enter(d[0])
	await _w(2.5)
	var IN = Interiors.inst
	print("KH oda=%s" % IN.inside)
	var who := []
	for n in IN.npcs:
		if is_instance_valid(n):
			who.append("%s@%.1f" % [n.get("display_override"), n.global_position.y - IN.origin.y])
	print("KH kisiler=", who)
	print("KH etkilesim=", IN.items.map(func(it): return "%s@%.1f" % [it["kind"], (it["pos"] as Vector3).y - IN.origin.y]))
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 70
	# merdiven çıkışı: rampanın ortasına koy, düşüyor mu
	pl.global_position = IN.L(0, 3.2, 17.0)
	await _w(1.2)
	print("KH rampa_ortasi_y=%.2f (beklenen ~2.6)" % (pl.global_position.y - IN.origin.y))
	pl.global_position = IN.L(0, 6.0, 28.0)
	await _w(1.0)
	print("KH ust_kat_y=%.2f (beklenen ~5.2)" % (pl.global_position.y - IN.origin.y))
	cam.current = true
	for k in [["giris", Vector3(0, 2.2, 1.5), Vector3(0, 4.5, 20.0)], ["merdiven", Vector3(-10.0, 3.0, 6.0), Vector3(0, 3.5, 20.0)],
			["ust", Vector3(9.0, 7.2, 23.0), Vector3(-2.0, 6.5, 33.0)], ["balkon", Vector3(12.5, 7.0, 6.0), Vector3(-6.0, 3.0, 20.0)], ["pencere", Vector3(-3.0, 6.9, 29.0), Vector3(-14.9, 7.2, 27.0)]]:
		cam.global_position = IN.L(k[1].x, k[1].y, k[1].z)
		cam.look_at(IN.L(k[2].x, k[2].y, k[2].z))
		await _w(1.5)
		print("KH fps %s=%d" % [k[0], Engine.get_frames_per_second()])
		await main.shot("kh_" + k[0])
	get_tree().quit()
