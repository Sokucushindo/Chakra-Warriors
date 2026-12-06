extends Node
## Yolun sonu seçenekleri (lazimlo.png): MODE=duel son düello (rakip seç -> yol ağzına git -> sahne -> çocuk + intikam kaydı),
## MODE=self Sakumo'nun yolu (köyde: çocuk bulur, iz). Kareler _tmp/sonyol/<mode>_N.png, END satırı.
var main: Node
var n := 0
var mode := "duel"


func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var im = get_viewport().get_texture().get_image()
	im.resize(im.get_width() / 2, im.get_height() / 2)
	im.save_png("res://../_tmp/sonyol2/%s_%02d.png" % [mode, n])
	print("SHOT %02d %s anim=%s" % [n, tag, main.player.model.current])
	n += 1


func _ready() -> void:
	mode = OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "duel"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../_tmp/sonyol2"))
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test Baba", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.95, 0.8, 0.68), "eye": Color(0.2, 0.4, 0.8)}
	main._start_new_game()
	await _w(6.0)
	while is_instance_valid(main.loading):
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		while Interiors.inst.busy or Interiors.inst.inside != "":
			await _w(0.3)
	var env = main.world.env
	env.time_of_day = 0.45
	env.region_weather = "açık"
	env.weather_t = 9999.0
	var pl: Player = main.player
	var p: Dictionary = Game.profile
	p["rank"] = 3
	p["story"] = 5
	p["level"] = 60
	var v = Game.village("konoha")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	pl.respawn(Missions.open_ground(c + Vector3(60, 0, 140), 6.0))
	var kid = Friends._make_friend("Test Kenta", "", {"gender": "m", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12)}, 80, "Oğlun")
	var kf: Dictionary = Friends.all()[kid]
	kf["child"] = true
	kf["rank"] = 1
	kf["element"] = "katon"
	kf["village"] = "konoha"
	await _w(2.0)
	print("HEIRS ", Lineage.heirs())
	Hud.close_dialog()
	if mode == "duel":
		Legacy._duel_pick(kid)
		await _w(0.5)
		var o: Array = Hud.last_options
		print("END adaylar=", o.map(func(x): return x.get("label", "")))
		var cb: Callable = o[0]["cb"]
		Hud.close_dialog()
		cb.call()
		await _w(0.5)
		Hud.close_dialog()
		var d: Dictionary = p.get("last_duel", {})
		print("END duello=%s ok=%s" % [str(d), str(Missions.has_marker)])
		var at := Vector3(float(d["at"][0]), float(d["at"][1]), float(d["at"][2]))
		pl.respawn(at + Vector3(0, 0.5, 6))
		await _w(1.0)
		while is_instance_valid(main.loading):
			await _w(0.5)
		await _w(3.0)
		print("END kosul d=%.1f dlg=%s mis=%s in=%s gr=%s phys=%s lock=%.2f cur=%s" % [pl.global_position.distance_to(at), str(Hud.dialog_open()), str(Missions.active().is_empty()), Interiors.inst.inside, str(pl.grounded), str(pl.is_physics_processing()), float(pl.input_locked), str(Legacy.cur)])
	else:
		Legacy._self_start(kid)
	var t0 = Time.get_ticks_msec()
	while not is_instance_valid(Legacy.cur) and Time.get_ticks_msec() - t0 < 15000:
		await _w(0.5)
	print("END sahne_basladi=%s" % str(is_instance_valid(Legacy.cur)))
	while is_instance_valid(Legacy.cur) and Time.get_ticks_msec() - t0 < 150000:
		await _w(2.0)
		await _shot("sahne")
	await _w(1.0)
	await _shot("son")
	print("END name=%s yas=%d rival=%s scar=%s lock=%.1f pcam=%s" % [p["name"], int(Aging.player_years()), str(p.get("rival", {})), str(p.get("scar", {})), float(pl.input_locked), str(get_viewport().get_camera_3d() == pl.cam)])
	get_tree().quit()
