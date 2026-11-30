extends Node
## Doğrulanmayanlar: Demir zirvesi (yeni salon), elçinin yolda öldürülmesi, konseyde çoğunluk karşı → ısrar
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(cam: Camera3D, name: String, at: Vector3, look: Vector3, fov := 55.0) -> void:
	cam.current = true
	cam.fov = fov
	cam.global_position = at
	cam.look_at(look)
	await _w(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/vd_%s.png" % name)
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
	var CC = LazyFx.g("ClanCouncil")
	var CI = LazyFx.g("ClanIssues")
	var CP = LazyFx.g("ClanPolitics")
	var CF = LazyFx.g("ClanFolk")
	var cam := Camera3D.new()
	main.add_child(cam)
	# --- 2) elçi yolda öldürülür (savaştaki köye)
	WR.declare_war("konoha", "iwa")
	var dead := 0
	var sent := 0
	for i in 12:
		KS.send_envoy("iwa", "baris")
		sent += 1
		for e in KS._dk()["envoys"]:
			e["arrive"] = Aging.clock() - 1.0
		var before: int = (KS._dk()["envoys"] as Array).size()
		KS._envoy_tick()
		if (KS._dk()["envoys"] as Array).size() < before:
			dead += 1
	var killed = WorldPeople.all().values().filter(func(p): return not WorldPeople.alive(p) and "elçi" in String(p.get("death", p.get("died", ""))))
	print("VD elçi: gönderilen=", sent, " yolda ölen=", dead, " kayıtta ölü elçi=", killed.size(), " haber=", String(WR.recent()[0]).substr(0, 140))
	(KS._dk()["envoys"] as Array).clear()
	Hud.close_dialog()
	# --- 3) konsey: çoğunluk karşı → ısrar
	for c in ["nara", "akimichi", "yamanaka", "hyuga", "inuzuka"]:
		CP.rec(vid_k(), c)["seat"] = true
		CP.rec(vid_k(), c)["rel"] = -20
	CI._open("konoha", "inuzuka", "polis")
	for c in ["nara", "akimichi", "yamanaka", "hyuga"]:
		for e in CI.issues("konoha", c).duplicate():
			(CI.issues("konoha", c) as Array).erase(e)
	CC.D("konoha")["called"] = true
	print("VD konsey gündem=", CC.agenda("konoha").map(func(a): return "%s: %s" % [a["clan"], CI.title("konoha", a["clan"], a["e"])]))
	var door: Dictionary = KS.host_door("konoha")
	main.player.respawn(door["pos"])
	await _w(1.0)
	var d2: Dictionary = door.duplicate()
	d2["room"] = "konsey"
	d2["vid"] = "konoha"
	Interiors.inst.enter(d2)
	await _w(6.0)
	var rel0 := {}
	for c in ["nara", "akimichi", "yamanaka", "hyuga", "inuzuka"]:
		rel0[c] = int(CP.rec("konoha", c)["rel"])
	CC.open_meeting("konoha", Interiors.inst.room)
	var t := 0.0
	var saw := false
	while t < 40.0 and (not CC.live.is_empty() or t < 1.0):
		await _w(0.4)
		t += 0.4
		if Hud.dialog_open() and not Hud.last_options.is_empty():
			var labs: Array = Hud.last_options.map(func(o): return String(o["label"]))
			if "ısrar" in String(labs[0]).to_lower() or "stand by" in String(labs[0]).to_lower():
				saw = true
				print("VD konsey karşı çıktı: ", Hud.last_dialog.substr(0, 120), " | ", labs)
				var org: Vector3 = Interiors.inst.origin
				await _shot(cam, "konsey_karsi", org + Vector3(0, 2.6, -18.6), org + Vector3(0, 0.7, -9.5))
				cam.current = false
			Hud.last_options[0]["cb"].call()
	var rel1 := {}
	for c in rel0:
		rel1[c] = int(CP.rec("konoha", c)["rel"])
	print("VD konsey ısrar penceresi=", saw, " ilişki önce=", rel0, " sonra=", rel1, " inuzuka polis=", CP.rec("konoha", "inuzuka").get("police", false))
	Interiors.inst.exit()
	await _w(3.0)
	# --- 1) Demir zirvesi
	(WR.D()["war"] as Dictionary).clear()
	WR.declare_war("kiri", "kumo")
	KS.D()["cur"] = {}
	KS.D()["next"] = 0.0
	KS.tick(0.1)
	print("VD zirve ev sahibi=", KS.cur().get("host", "?"), " gündem=", (KS.cur().get("items", []) as Array).map(func(i): return KS.title(i)))
	Hud.close_dialog()
	var tv: Dictionary = Game.village("tetsu")
	var tc: Vector3 = Game.from_map(Vector2(tv["x"], tv["y"]))
	tc.y = Game.ground_height(tc.x, tc.z) + 2.0
	main.player.respawn(tc)
	var dr: Dictionary = {}
	for i in 60:
		await _w(1.0)
		dr = KS.host_door("tetsu")
		if not dr.is_empty():
			break
	main.player.respawn(dr["pos"])
	await _w(3.0)
	Hud.close_dialog()
	Interiors.inst.enter(dr)
	await _w(7.0)
	var org2: Vector3 = Interiors.inst.origin
	var ks: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.has_meta("summit_kage"))
	var gs: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is Villager and String(n.display).ends_with("Guard") or String(n.display).ends_with("Muhafız"))
	print("VD Demir salonu: Kage=", ks.map(func(n): return "%s kalça %.2f" % [String(n.display).get_slice(" ", 0), n._hips_w().y - org2.y]), " muhafız=", gs.size())
	Hud.show_game_hud(false)
	var c := org2 + Vector3(0, 0, -24.0 * 0.52)
	await _shot(cam, "demir_ust", c + Vector3(0, 6.8, 8.5), c + Vector3(0, 0.0, -1.0), 62.0)
	await _shot(cam, "demir_kapi", org2 + Vector3(0, 2.4, -2.5), c + Vector3(0, 0.8, 0), 55.0)
	await _shot(cam, "demir_yan", c + Vector3(-7.5, 1.9, 2.0), c + Vector3(1.0, 0.9, -1.0), 50.0)
	Hud.show_game_hud(true)
	cam.current = false
	KS.open_meeting(Interiors.inst.room)
	t = 0.0
	var n_items := 0
	while t < 60.0 and (not KS.live.is_empty() or t < 1.0):
		await _w(0.5)
		t += 0.5
		if Hud.dialog_open() and not Hud.last_options.is_empty():
			n_items += 1
			Hud.last_options[0]["cb"].call()
			Hud.close_dialog()
	print("VD Demir zirvesi: madde=", n_items, " savaş bitti=", not WR.at_war("kiri", "kumo"), " antlaşma=", WR.treaty("kiri", "kumo"), " haber=", String(WR.recent()[0]).substr(0, 160))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
func vid_k() -> String:
	return "konoha"
