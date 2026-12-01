extends Node
## Zirve geliş akışı: davet → korumalarla yolculuk (kart) → ev sahibi köyün kenarına varış + karşılayan → Kage alayı kuleye
## yürür → salonda yalnız gelenler oturur → koltuğa oturunca geç kalanlar kapıdan girip oturur → zirve açılır
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/sa_%s.png" % n)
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
	Game.profile["rank"] = 6
	(WR.D()["war"] as Dictionary).clear()
	var host := String(OS.get_environment("HOST"))
	if host == "":
		host = "kumo"
	for k in 6:
		KS.D()["cur"] = {}
		KS.D()["next"] = 0.0
		KS.D()["rot"] = k
		KS._call()
		if String(KS.cur().get("host", "")) == host:
			break
	var c: Dictionary = KS.cur()
	print("SA çağrı: ev sahibi=", c.get("host"), " varışlar=", (c.get("arr", {}) as Dictionary).keys(), " seçenek=", Hud.last_options.map(func(o): return String(o["label"])))
	await _w(1.5)
	Hud.close_dialog()
	# yolculuk
	KS.depart(host)
	await _w(1.0)
	await _shot("0_kart")
	var t := 0.0
	while t < 120.0 and LazyFx.g("VillageFall").vid_at(main.player.global_position, 1.0) != host:
		await _w(0.5)
		t += 0.5
	await _w(4.0)
	var gn: int = LazyFx.g("KageGuard").nodes.filter(func(m): return m.get("node") != null and is_instance_valid(m["node"]) and m["node"].global_position.distance_to(main.player.global_position) < 8.0).size()
	print("SA vardı: köy=", LazyFx.g("VillageFall").vid_at(main.player.global_position, 1.0), " yanındaki koruma=", gn, " işaret=", Game.profile.get("waypoint", []).slice(3), " kapıya uzaklık=%.0f" % main.player.global_position.distance_to(KS.host_door(host)["pos"]))
	await _w(6.0)
	print("SA karşılayan: ", Hud.last_dialog.replace("\n", " | ").substr(0, 220))
	await _shot("1_karsilama")
	Hud.close_dialog()
	# bir Kage'nin varışı: kulenin önünde dur, alay kuleye yürüsün
	var dr: Dictionary = KS.host_door(host)
	var door: Vector3 = dr.get("out", dr["pos"])
	var first := ""
	for v in c["arr"]:
		first = v
		break
	var hv: Dictionary = Game.village(host)
	var gv: Dictionary = Game.village(first)
	var d2: Vector2 = (Vector2(gv["x"], gv["y"]) - Vector2(hv["x"], hv["y"])).normalized()
	var wd: Vector3 = KS._wdir(host, first)
	var watch: Vector3 = KS._line_ground(door, wd, 22.0)
	main.player.respawn(watch + Vector3.UP * 0.5)
	await _w(2.0)
	c["arr"][first] = 0.0
	KS.tick(0.1)
	var who: String = Kage.kage_name(first)
	await _w(1.0)
	var al: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return String(n.display) == who)
	print("SA alay: ", who, " doğdu=", al.size(), " kapıya=%.1f" % (al[0].global_position.distance_to(door) if al.size() else -1.0), " oyuncu-kapı=%.1f" % main.player.global_position.distance_to(door))
	for k in 6:
		await _w(4.0)
		if al.is_empty() or not is_instance_valid(al[0]):
			print("SA alay kapıya girdi (", k * 4, " sn)")
			break
		var ap: Vector3 = al[0].global_position
		print("SA alay kapıya yatay=%.1f dikey=%.1f" % [Vector2(ap.x - door.x, ap.z - door.z).length(), door.y - ap.y])
		if k == 1:
			main.player.yaw = rad_to_deg(atan2(-(al[0].global_position - main.player.global_position).x, -(al[0].global_position - main.player.global_position).z))
			await _w(0.6)
			await _shot("2_alay")
	# salon: yalnız gelenler oturuyor (kalanlar hâlâ yolda olsun)
	for v in c["arr"]:
		if v != first:
			c["arr"][v] = Aging.clock() + 500.0
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(4.0)
	KS.enter_room(host)
	await _w(6.0)
	var ks: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n.has_meta("summit_kage"))
	print("SA salonda oturan=", ks.map(func(n): return String(n.display)), " yolda=", KS.members().filter(func(v): return v != "konoha" and not KS.arrived(v)))
	KS.open_meeting(Interiors.inst.room)
	var org: Vector3 = Interiors.inst.origin
	var shot := 0
	t = 0.0
	while t < 120.0 and (not KS.live.is_empty() or t < 1.0):
		await _w(0.5)
		t += 0.5
		if shot < 2 and Interiors.inst.arriving > 0 and int(t * 2) % 6 == 0:
			main.player.yaw = 180.0
			await _w(0.3)
			await _shot("3_giris_%d" % shot)
			shot += 1
		if OS.get_environment("EXIT") == "1" and t >= 12.0 and t < 12.4:
			Interiors.inst.exit()
			await _w(1.5)
			print("SA cikis denemesi: oda=", Interiors.inst.inside, " toplanti=", not KS.live.is_empty())
			Interiors.inst.abort()   # ışınlanma gibi zorla çıkış: salon silinir
			await _w(8.0)
			print("SA zorla cikis sonrasi: toplanti=", not KS.live.is_empty(), " zirve acik=", not KS.cur().is_empty())
			break
		if Hud.dialog_open() and not Hud.last_options.is_empty():
			var nn: Array = (KS.live.get("nodes", {}) as Dictionary).keys()
			print("SA madde (%.0f sn) toplantıdaki Kage=%s: %s" % [t, nn, Hud.last_dialog.replace("\n", " ").substr(0, 90)])
			if shot < 3:
				shot = 3
				await _shot("4_toplanti")
			Hud.last_options[0]["cb"].call()
	print("SA bitti: açık=", not KS.cur().is_empty())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
