extends Node
## Dönen Kage Zirvesi: çağrı, ev sahibi kulede salon, oturan Kage'ler, gündem + oylama, antlaşmalar; ayrıca NPC zirvesi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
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
	var WR = LazyFx.g("WorldRelations")
	var KS = LazyFx.g("KageSummit")
	# 1) NPC zirvesi (oyuncu Kage değil)
	Game.profile["rank"] = 3
	WR.D()["pairs"][WR.key("kiri", "suna")] = -35
	WR.D()["pairs"][WR.key("kumo", "iwa")] = 40
	KS.D()["next"] = 0.0
	KS.D()["rot"] = 2
	KS.tick(0.1)
	print("SU npc zirvesi: antlaşma kiri-suna=", WR.treaty("kiri", "suna"), " pakt kumo-iwa=", WR.pact("kumo", "iwa"), " sıradaki=", KS.D()["next"], " geçmiş=", WR.recent().slice(0, 2))
	# 2) oyuncu Kage, zirve Konoha'da
	Game.profile["rank"] = 6
	Orgs.state()["hunt"] = true
	WR.D()["pairs"][WR.key("konoha", "iwa")] = -30
	WR.D()["pairs"][WR.key("konoha", "kumo")] = 40
	(WR.D()["treaty"] as Dictionary).clear()
	KS.D()["cur"] = {}
	KS.D()["next"] = 0.0
	KS.D()["rot"] = 0
	KS.tick(0.1)
	var c: Dictionary = KS.cur()
	print("SU çağrı: ev sahibi=", c.get("host"), " gündem=", (c.get("items", []) as Array).map(func(i): return KS.title(i)), " işaret=", Game.profile.get("waypoint", []).slice(3))
	await _w(2.0)
	Hud.close_dialog()
	var dr: Dictionary = KS.host_door("konoha")
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(5.0)
	var has_door := Interact.items.any(func(it): return String(it.get("kind", "")) == "summit_door")
	print("SU makamda zirve kapısı=", has_door)
	KS.enter_room("konoha")
	await _w(7.0)
	var org: Vector3 = Interiors.inst.origin
	var ks: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.has_meta("summit_kage"))
	print("SU salonda Kage'ler=", ks.map(func(n): return "%s (kalça %.2f)" % [String(n.display), n._hips_w().y - org.y]))
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.current = true
	cam.fov = 58
	Hud.show_game_hud(false)
	cam.global_position = org + Vector3(0, 4.6, -3.0)
	cam.look_at(org + Vector3(0, 0.6, -10.4))
	await _w(1.2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/su_0.png")
	cam.global_position = org + Vector3(3.5, 2.2, -14.5)
	cam.look_at(org + Vector3(-1.5, 1.0, -9.0))
	await _w(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/su_1.png")
	Hud.show_game_hud(true)
	KS.open_meeting(Interiors.inst.room)
	var t := 0.0
	var shot := false
	while t < 60.0 and (not KS.live.is_empty() or t < 1.0):
		await _w(0.5)
		t += 0.5
		if Hud.dialog_open() and not Hud.last_options.is_empty():
			print("SU madde: ", Hud.last_dialog.replace("\n", " ").substr(0, 120))
			if not shot:
				shot = true
				cam.global_position = org + Vector3(0, 3.2, -2.5)
				cam.look_at(org + Vector3(0, 0.8, -10.4))
				await _w(0.5)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/su_2.png")
			Hud.last_options[0]["cb"].call()
		elif Hud.dialog_open():
			print("SU sonuç: ", Hud.last_dialog.substr(0, 140))
	print("SU bitti: açık=", not KS.cur().is_empty(), " antlaşma konoha-iwa=", WR.treaty("konoha", "iwa"), " pakt konoha-kumo=", WR.pact("konoha", "kumo"), " ilişki iwa=", WR.rel("konoha", "iwa"))
	# 3) antlaşma bozma
	WR.break_treaty("konoha", "iwa")
	print("SU bozma sonrası: iwa=", WR.rel("konoha", "iwa"), " suna=", WR.rel("konoha", "suna"))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
