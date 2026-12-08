extends Node
## Düğün alanı her köyde: plan() ile aynı seçim (tapınak -> antrenman -> merkez) + düz/boş alan araması,
## gerçek tören sahnesi kurulur, yukarıdan görüntü (../_tmp/wed_<köy>.jpg)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.3, 0.4, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var fr = LazyFx.g("Friends").all()
	var fid = fr.keys()[0] if not fr.is_empty() else ""
	var cam := Camera3D.new()
	get_tree().current_scene.add_child(cam)
	var only = OS.get_environment("VIL")
	for v in (only.split(",") if only != "" else ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki", "oto", "yu", "shimo", "tani"]):
		var cc = LazyFx.g("VillageFall").center(v)
		main.player.global_position = cc + Vector3(0, 3, 0)
		await _w(6.0)
		var pt = Exams.find_point(["shrine"], v)
		var src = "tapinak"
		if pt == Vector3.ZERO:
			pt = Exams.find_point(["training"], v)
			src = "antrenman"
		if pt == Vector3.ZERO:
			pt = cc
			src = "merkez"
		main.player.global_position = pt + Vector3(0, 3, 0)
		await _w(4.0)
		var fest = Missions.ceremony_site(cc, 12.0, 300.0)
		var ac = Exams.find_point(["academy"], v)
		var sch = Missions.ceremony_site(ac, 8.0, 150.0) if ac != Vector3.ZERO else Vector3.INF
		print("WS %s festival egim=%.2f uzak=%.0f | okul egim=%s" % [v, Missions.site_score(fest, 12.0), fest.distance_to(cc), ("%.2f" % Missions.site_score(sch, 8.0)) if sch != Vector3.INF else "akademi yok"])
		var q = Wedding.flat_site(pt + Vector3(22, 0, 22))
		var ok = Wedding.is_flat(q)
		print("WS %s kaynak=%s uygun=%s uzaklik=%.0f" % [v, src, ok, q.distance_to(pt)])
		main.player.global_position = q + Vector3(0, 2, 30)
		await _w(1.0)
		var w = Wedding.new()
		w.sid = fid
		w.vid = v
		w.c = q
		Wedding.cur = w
		LazyFx.g("Friends").inst().get_parent().add_child(w)
		await _w(2.5)
		var mid = w.P(0, -1) if is_instance_valid(w) else q
		print("WS %s sahne=%s" % [v, is_instance_valid(w)])
		cam.global_position = w.P(0, 22, 11) if is_instance_valid(w) else mid + Vector3(0, 12, 24)
		cam.look_at(mid, Vector3.UP)
		cam.current = true
		await _w(0.5)
		await RenderingServer.frame_post_draw
		var im = get_viewport().get_texture().get_image()
		im.resize(1280, 690)
		im.save_jpg("../_tmp/wed_%s.jpg" % v, 0.8)
		cam.current = false
		main.player.cam.current = true
		if is_instance_valid(w):
			w.queue_free()
		Wedding.cur = null
		await _w(0.5)
	Game.profile = {}
	get_tree().quit()
