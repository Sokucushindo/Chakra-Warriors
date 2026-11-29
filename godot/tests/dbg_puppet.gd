extends Node
## Kukla chakra iplikleri + kuklacı pozu: 1 / 2 / 4 kukla; geniş ve el yakın çekimi, saldırı emri (pluck) anı.
## Görüntüler _tmp/pup/<n>_<açı>.png; PUPS satırı: pozun ağırlığı, ip sayısı, parmak ucu ile ipin başı arası
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var im: Image = get_viewport().get_texture().get_image()
	var w = im.get_width(); var h = im.get_height()
	im = im.get_region(Rect2i(w / 2 - h * 2 / 3, 0, h * 4 / 3, h))
	im.resize(640, 480)
	im.save_png("D:/Naruto 3D Game/_tmp/pup/%s.png" % nm)
func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("D:/Naruto 3D Game/_tmp/pup")
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "village": "konoha", "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	Hud.show_game_hud(false)
	var vv = Game.village("suna")
	pl.respawn(Game.from_map(Vector2(vv["x"], vv["y"] + float(vv["r"]) + 500)))
	await _w(2.0)
	pl.set_physics_process(false)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 40
	cam.current = true
	for n in [1, 2, 4]:
		for cc in get_tree().get_nodes_in_group("clan_construct"):
			cc.queue_free()
		await _w(0.3)
		var list = ClanConstruct.spawn(pl, "puppet", n, {"tier": 3})
		await _w(1.5)
		var ov = pl.model.overlay
		var nverts := 0
		for u in list:
			var im: ImmediateMesh = u.threads[0].mesh
			nverts += im.get_surface_count()
		print("PUPS n=", n, " poz=", snappedf(float(ov.weights.get("puppeteer", 0.0)), 0.01), " ip yüzeyi=", nverts, " parmak ucu[1]=", ClanConstruct.fingertips(pl)[1], " el=", pl.global_position)
		var f: Vector3 = pl.face_dir()
		var r: Vector3 = f.cross(Vector3.UP)
		var c0: Vector3 = pl.global_position + f * 2.0 + Vector3.UP * 1.1
		# geniş: kuklacının arkasından-yanından, kuklalar önde
		cam.global_position = pl.global_position - f * 3.2 + r * 2.4 + Vector3.UP * 2.3
		cam.look_at(c0)
		await _w(0.2)
		await _shot("%d_genis" % n)
		# yan: eller ve ipin çıkışı
		cam.global_position = pl.global_position + r * 2.2 + f * 0.6 + Vector3.UP * 1.45
		cam.look_at(pl.global_position + f * 0.8 + Vector3.UP * 1.25)
		await _w(0.2)
		await _shot("%d_yan" % n)
		# saldırı emri: ipler gerilip titrer, eller geri çekilir
		for u in list:
			u.pluck = 1.0
		ov.pup_pull = 1.0
		await _w(0.12)
		await _shot("%d_cek" % n)
		# önden yakın: kuklacının elleri ve parmaklar
		cam.global_position = pl.global_position + f * 1.3 - r * 0.5 + Vector3.UP * 1.5
		cam.look_at(pl.global_position + f * 0.3 + Vector3.UP * 1.25)
		await _w(0.6)
		await _shot("%d_eller" % n)
	for cc in get_tree().get_nodes_in_group("clan_construct"):
		cc.vanish()
	await _w(1.0)
	print("PUPS kukla bitti: poz=", snappedf(float(pl.model.overlay.weights.get("puppeteer", 0.0)), 0.01))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
