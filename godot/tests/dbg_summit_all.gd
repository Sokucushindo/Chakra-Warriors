extends Node
## Her ülkede sırayla: zirve o köyde (Suna, Kiri, Kumo, Iwa, savaşta Demir) + o köyün Kage'siyle yüz yüze görüşme
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/sa_%s.png" % name)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	Game.profile["rank"] = 6
	var WR = LazyFx.g("WorldRelations")
	var KS = LazyFx.g("KageSummit")
	var cam := Camera3D.new()
	main.add_child(cam)
	for host in ["suna", "kiri", "kumo", "iwa", "tetsu"]:
		(WR.D()["war"] as Dictionary).clear()
		if host == "tetsu":
			WR.declare_war("kiri", "kumo")
		KS.D()["cur"] = {"host": host, "items": KS.agenda(host), "until": Aging.clock() + 999.0, "at": Aging.clock()}
		var v: Dictionary = Game.village(host)
		var ic: Vector3 = Game.from_map(Vector2(v["x"], v["y"]))
		ic.y = Game.ground_height(ic.x, ic.z) + 2.0
		cam.current = false
		main.player.respawn(ic)
		var dr: Dictionary = {}
		for i in 60:
			await _w(1.0)
			dr = KS.host_door(host)
			if not dr.is_empty():
				break
		if dr.is_empty():
			print("SA ", host, " KAPI YOK")
			continue
		main.player.respawn(dr["pos"])
		await _w(3.0)
		Hud.close_dialog()
		var aud := 0
		if host != "tetsu":
			Interiors.inst.enter(dr)
			await _w(5.0)
			var sd = Interact.items.filter(func(it): return String(it.get("kind", "")) == "summit_door").size()
			aud = Interact.items.filter(func(it): return String(it.get("kind", "")) == "kage_audience").size()
			KS.audience(host)
			await _w(0.3)
			var opts: Array = Hud.last_options.map(func(o): return String(o["label"]))
			print("SA ", host, " makam: zirve kapısı=", sd, " görüşme noktası=", aud, " Kage: ", Hud.last_dialog.substr(0, 70), " | ", opts)
			if not Hud.last_options.is_empty():
				Hud.last_options[0]["cb"].call()
				await _w(0.3)
				print("SA ", host, " görüşme sonucu: ", Hud.last_dialog.replace("\n", " ").substr(0, 130))
			Hud.close_dialog()
			KS.enter_room(host)
			await _w(7.0)
		else:
			Interiors.inst.enter(dr)
			await _w(6.0)
		var org: Vector3 = Interiors.inst.origin
		var ks: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.has_meta("summit_kage"))
		var seat = Interact.items.filter(func(it): return String(it.get("kind", "")) == "summit_seat")
		print("SA ", host, " salon: oda=", Interiors.inst.inside, " Kage=", ks.map(func(n): return "%s kalça %.2f" % [String(n.display).get_slice(" ", 0), n._hips_w().y - org.y]), " koltuk=", seat.size())
		Hud.show_game_hud(false)
		cam.current = true
		cam.fov = 60
		var c: Vector3 = Vector3.ZERO
		for n in ks:
			c += n.global_position
		c = c / maxf(1.0, ks.size()) if not ks.is_empty() else org + Vector3(0, 0, -10)
		cam.global_position = Vector3(c.x, org.y + 5.5, c.z + 8.5)
		cam.look_at(Vector3(c.x, org.y + 0.6, c.z))
		await _w(1.0)
		await _shot(host)
		Hud.show_game_hud(true)
		KS.open_meeting(Interiors.inst.room)
		var t := 0.0
		var n_items := 0
		while t < 60.0 and (not KS.live.is_empty() or t < 1.0):
			await _w(0.5)
			t += 0.5
			if Hud.dialog_open() and not Hud.last_options.is_empty():
				n_items += 1
				Hud.last_options[0]["cb"].call()
				Hud.close_dialog()
		print("SA ", host, " zirve: madde=", n_items, " kapandı=", KS.cur().is_empty(), " haber=", String(WR.recent()[0]).substr(0, 220))
		Interiors.inst.exit()
		await _w(3.0)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
