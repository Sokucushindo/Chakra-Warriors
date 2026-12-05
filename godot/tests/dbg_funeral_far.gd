extends Node
## Uzakta ölen dostun cenaze işareti: köy kurulup mezarlık yerleşince işaret mezarlığın gerçek yerine taşınır (Discord Suna 2026-12-05)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "nara", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	if Interiors.inst != null and Interiors.inst.inside != "":
		Interiors.inst.exit()
	var vid := OS.get_environment("VID") if OS.get_environment("VID") != "" else "suna"
	var fid: String = Friends.add_person("Sabaku Ren", {"gender": "m"}, 1, "ninja", vid, Vector3.ZERO)
	var f: Dictionary = Friends.all()[fid]
	f["status"] = "öldü"
	f["bond"] = 30
	var est: Vector3 = Graveyard.pos_of(vid)   # ulak anında (köy kurulmamış): tahmini yer
	print("FUN kayitli_once=", Game.profile.get("flags", {}).get("graveyards4", {}).has(vid), " tahmin=", est)
	Game.profile["waypoint"] = [est.x, est.y, est.z, "Cenaze: Sabaku Ren"]
	Game.profile["track"] = "waypoint"
	var v = Game.village(vid)
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	if OS.get_environment("SLOW") != "":
		# yavaş makine: köy kurulmadan mezarlık kuruldu (30 sn bekleme doldu) — eskiden o anki yer kalıcı yazılıyordu
		var g0 = Graveyard.new()
		get_tree().current_scene.add_child(g0)
		g0.build(vid, true)
		actors_friends().graves[vid] = g0
		print("FUN erken_kurulan ", g0.global_position, " kayit=", Game.profile.get("flags", {}).get("graveyards4", {}).has(vid), " hazir=", Graveyard.village_ready(vid))
	var pl = Game.player
	Hud.close_dialog()
	pl.respawn(Vector3(c.x, Game.terrain_height(c.x, c.z) + 1.0, c.z))
	pl.set_physics_process(true)
	await get_tree().create_timer(1.0).timeout
	if pl.global_position.distance_to(c) > 200.0:
		pl.global_position = Vector3(c.x, Game.terrain_height(c.x, c.z) + 1.0, c.z)
	var first := Vector3.INF
	if OS.get_environment("SLOW") != "":
		first = actors_friends().graves[vid].global_position
	for i in 8:
		await get_tree().create_timer(5.0).timeout
		var fr = actors_friends()
		for ch in get_tree().current_scene.get_children():
			if ch is Graveyard and ch.vid == vid and not ch.is_queued_for_deletion() and ch.global_position.distance_to(first) > 1.0 and first != Vector3.INF:
				print("FUN tasindi -> ", ch.global_position)
				first = ch.global_position
			if ch is Graveyard and ch.vid == vid and first == Vector3.INF:
				first = ch.global_position
				print("FUN ilk_mezarlik ", first, " hazir=", Graveyard.village_ready(vid))
		print("FUN t=", (i + 1) * 5, " aktif=", fr._active() if fr else "-", " graves=", fr.graves.keys() if fr else "-", " bekle=", fr._gy_wait if fr else "-", " hazir=", Graveyard.village_ready(vid), " pl=", pl.global_position.distance_to(c))
	var gy: Node3D = null
	for ch in get_tree().current_scene.get_children():
		if ch is Graveyard and ch.vid == vid:
			gy = ch
	var wp: Array = Game.profile.get("waypoint", [])
	var wpv := Vector3(wp[0], wp[1], wp[2]) if wp.size() >= 3 else Vector3.INF
	var real: Vector3 = Graveyard.pos_of(vid)
	print("FUN son_kayit=", Game.profile.get("flags", {}).get("graveyards4", {}).has(vid))
	print("FUN mezarlik_var=", gy != null, " gercek=", real, " isaret=", wpv, " isaret-mezarlik=%.1f m tahmin-gercek=%.1f m" % [Vector2(wpv.x - real.x, wpv.z - real.z).length(), Vector2(est.x - real.x, est.z - real.z).length()])
	if gy != null:
		print("FUN dugum-gercek=%.1f m" % Vector2(gy.global_position.x - real.x, gy.global_position.z - real.z).length())
		pl.respawn(real + Vector3(0, 1.0, 14.0))
		await get_tree().create_timer(4.0).timeout
		var cam = Camera3D.new()
		main.add_child(cam)
		cam.current = true
		cam.global_position = real + Vector3(-22, 18, 22)
		cam.look_at(real, Vector3.UP)
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_jpg("D:/Naruto 3D Game/_tmp/fun_%s.jpg" % vid, 0.85)
	get_tree().quit()


func actors_friends() -> Node:
	return get_tree().root.find_child("Friends", true, false)
