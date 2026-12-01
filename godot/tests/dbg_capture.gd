extends Node
var main: Node
var C
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/cp_%s.png" % n)
func _press(a: String) -> void:
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(a)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	C = LazyFx.g("Capture")
	Orgs.flags()["rogue"] = true
	Game.profile["ryo"] = 5000
	LazyFx.g("Gear").grant(Game.profile, "mateki", "sag")
	var v: Dictionary = Game.village("konoha")
	var c := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	main.player.respawn(Missions.open_ground(c + Vector3(700, 0, 300), 40.0))
	await _w(5.0)
	if OS.get_environment("YARD") == "1":
		var HC = LazyFx.g("HozukiCastle")
		var cp: Vector3 = HC.pos()
		Game.world.env.time_of_day = 0.45
		WorldDay.auto = false
		main.player.max_hp = 4000.0
		main.player.hp = 4000.0
		# gerçek bir dünya kaçağı Hōzuki'de yatsın (avluda görünür olmalı)
		var ps = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and not WorldPeople.is_rogue(q) and int(q["rank"]) >= 1)
		WorldPeople.defect(ps[0], "test")
		C.npc_jail(ps[0], "hozuki", "test")
		C.begin("hozuki")
		await _w(1.0)
		C._to_prison()
		await _w(5.0)
		Game.world.env.time_of_day = 0.45
		print("CP hücre=", Interiors.inst.inside, " avlu kapısı=", Interact.items.filter(func(it): return String(it.get("kind", "")) == "prison_yard").size())
		C.yard_go()
		var dd0 = C.yard_nodes.filter(func(n): return n is Ninken)
		for yn in C.yard_nodes:
			var nm = String(yn.display_override) if yn is Villager else "köpek"
			var pos0 = yn.global_position
			yn.tree_exiting.connect(func(): print("CP siliniyor: ", nm, " ", pos0))
		for k in 6:
			await _w(0.5)
			print("CP köpek geçerli t=", k * 0.5, " ", dd0.map(func(n): return is_instance_valid(n)))
		var pl = main.player
		var dogs = C.yard_nodes.filter(func(n): return n is Ninken).size()
		var vill = C.yard_nodes.filter(func(n): return n is Villager)
		print("CP avlu: aktif=", not C.yard.is_empty(), " oda=", Interiors.inst.inside, " düğüm=", C.yard_nodes.size(), " köpek=", dogs, " adlar=", vill.map(func(n): return String(n.display_override)).slice(0, 4), " mühür=", pl.has_status("sealed"), " y=", snappedf(pl.global_position.y - cp.y, 0.1))
		var dg = C.yard_nodes.filter(func(n): return n is Ninken)[0]
		var to: Vector3 = dg.global_position - pl.global_position
		pl.yaw = rad_to_deg(atan2(-to.x, -to.z))
		await _w(1.0)
		await _shot("avlu")
		Hud.close_dialog()
		C.yard["plan"] = true
		C.yard["joined"] = true
		C.yard["riot_at"] = 0.1
		await _w(2.5)
		var g := 0
		var m := 0
		for e in C.yard_nodes:
			if e is Enemy:
				if e.team == "enemy":
					g += 1
				else:
					m += 1
		print("CP isyan: aktif=", C.yard.get("riot"), " gardiyan=", g, " mahkûm=", m, " köpek takım=", C.yard_nodes.filter(func(n): return n is Ninken).map(func(n): return n.team), " alarm=", C.alarm_hozuki(), " dünya kaçağı=", ps[0].has("jailed"))
		await _w(2.0)
		await _shot("isyan")
		pl.global_position = HC.gate_pos() + Vector3(0, 0.5, 9.0)
		await _w(1.0)
		print("CP isyan kaçışı: avlu bitti=", C.yard.is_empty(), " içeride=", C.D().get("in"), " damga=", C.D().get("tenro"), " depo=", Interact.items.filter(func(it): return String(it.get("kind", "")) == "evidence_store").size())
		# girdap: göle at, aşağı çekiyor mu
		var sw = HC._swirls[0]
		pl.global_position = sw.global_position + Vector3(0, 0.5, 0)
		var y0: float = pl.global_position.y
		var h0: float = pl.hp
		await _w(1.5)
		print("CP girdap: içinde=", HC.in_swirl(pl.global_position), " dy=", snappedf(pl.global_position.y - y0, 0.1), " can ", int(h0), " -> ", int(pl.hp))
		await _shot("girdap")
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit()
		return
	if OS.get_environment("TEN") == "1":
		var gp: Vector3 = Game.from_map(Vector2(-11380.0 + 1500.0, 4410.0 - 800.0))
		main.player.respawn(Missions.open_ground(gp, 40.0))
		main.player.max_hp = 4000.0
		main.player.hp = 4000.0
		await _w(3.0)
		C._tenro_t = 99999.0
		await _w(1.0)
		print("CP tenro-shu=", C._tenro.size(), " ad=", C._tenro[0].display_name if C._tenro.size() > 0 else "-")
		var t := 0.0
		while t < 40.0 and not main.player.has_meta("tenro"):
			await _w(0.25)
			t += 0.25
			main.player.hp = maxf(main.player.hp, 2000.0)
		print("CP damga=", main.player.has_meta("tenro"), " süre=", t, " mühür=", main.player.has_status("sealed"))
		await _w(1.0)
		if C._tenro.size() > 0:
			var e = C._tenro[0]
			var to: Vector3 = e.global_position - main.player.global_position
			main.player.yaw = rad_to_deg(atan2(to.x, to.z))
			for f in C._tenro:
				f.attack_cd = 999.0
				f.skill = 0.0
		await _w(0.6)
		await _shot("tenro_damga")
		var ch0: float = main.player.chakra
		await _w(2.0)
		print("CP chakra emme: ", int(ch0), " -> ", int(main.player.chakra))
		var hp0: float = main.player.hp
		var by = (main.player.get_meta("tenro", {}) as Dictionary).get("by")
		if by != null and is_instance_valid(by):
			by.set_physics_process(false)
			by.set_process(false)
		main.player.global_position += Vector3(0, 0, 60)
		main.player.global_position.y = Game.ground_height(main.player.global_position.x, main.player.global_position.z) + 0.2
		await _w(0.5)
		await _shot("tenro_tutusma")
		await _w(1.0)
		print("CP tutuşma: can ", int(hp0), " -> ", int(main.player.hp), " damga=", main.player.has_meta("tenro"))
		print("CP yakalama hedefi=", C.should_capture() if true else "")
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit()
		return
	if OS.get_environment("HOZ") == "1":
		var HC = LazyFx.g("HozukiCastle")
		var cp: Vector3 = HC.pos()
		var views := [[Vector3(0, 0, 175), "guney"], [Vector3(150, 0, 90), "dogu"], [Vector3(-120, 0, -130), "kuzeybati"]]
		for vw in views:
			var p: Vector3 = cp + vw[0]
			p.y = Game.ground_height(p.x, p.z) + 0.2
			main.player.respawn(p)
			var to: Vector3 = cp - p
			main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
			await _w(4.0)
			print("CP kale var=", is_instance_valid(HC.ext), " uzaklık=", int(p.distance_to(cp)))
			await _shot("hz_" + String(vw[1]))
		# köprüden kapıya yürünebilir mi: kara ayağından kapı önüne
		main.player.respawn(HC.shore_pos())
		await _w(2.0)
		var to2: Vector3 = HC.gate_pos() - main.player.global_position
		main.player.yaw = rad_to_deg(atan2(-to2.x, -to2.z))
		await _w(1.0)
		await _shot("hz_kopru")
		main.player.respawn(HC.gate_pos() + Vector3(0, 0, 3))
		main.player.yaw = 0.0
		await _w(2.0)
		await _shot("hz_kapi_ust")
		if OS.get_environment("HOZ_VIEW") == "1":
			Game.delete_slot(96); Game.profile = {}
			get_tree().quit()
			return
		Game.world.env.time_of_day = 0.95
		main.player.respawn(cp + Vector3(0, 0, 175) + Vector3(0, Game.ground_height(cp.x, cp.z + 175) - cp.y + 0.2, 0))
		main.player.yaw = 0.0
		await _w(3.0)
		await _shot("hz_gece")
		Game.world.env.time_of_day = 0.45
		C.begin("hozuki")
		await _w(1.0)
		C._to_prison()
		await _w(5.0)
		main.player.yaw = 0.0
		await _w(1.0)
		await _shot("hz_hucre")
		print("CP hz hücre: oda=", Interiors.inst.inside, " mühür=", main.player.has_status("sealed"))
		C.escape_try()
		Hud.close_dialog()
		print("CP 23. kural: ihlal=", C.D().get("solitary"), " gün=", C.D().get("day"))
		C.escape_out(true)
		await _w(3.0)
		var foes := 0
		for e in get_tree().get_nodes_in_group("fighters"):
			if e is Enemy and not e.dead and e.team == "enemy" and e.global_position.distance_to(main.player.global_position) < 40.0:
				foes += 1
		var ev: Array = Interact.items.filter(func(it): return String(it.get("kind", "")) == "evidence_store")
		print("CP hz kaçış: oda=", Interiors.inst.inside, " mühür=", main.player.has_status("sealed"), " alarm=", C.alarm_hozuki(), " gardiyan=", foes, " depo=", ev.size(), " yükseklik=", snappedf(main.player.global_position.y - cp.y, 0.1))
		main.player.yaw = 180.0
		await _w(1.0)
		await _shot("hz_avlu")
		for e in get_tree().get_nodes_in_group("fighters"):
			if e is Enemy and e.team == "enemy":
				e.queue_free()
		main.player.respawn(cp + Vector3(0, 0, 400) + Vector3(0, Game.ground_height(cp.x, cp.z + 400) - cp.y + 0.2, 0))
		await _w(1.5)
		print("CP menzil dışı: tenro=", C.D().get("tenro"), " can=", int(main.player.hp), "/", int(main.player.max_hp))
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit()
		return
	if OS.get_environment("RESC") == "1":
		var lk: Dictionary = LazyFx.g("Outfits").uniform("chunin", "konoha")
		var fid: String = Friends.add_person("Kaito", lk, 2, "patrol", "konoha", Vector3.ZERO)
		var f: Dictionary = Friends.all()[fid]
		f["rogue"] = true
		f["status"] = "kaçak"
		f["bond"] = 70
		print("CP kurtarıcı=", C.rescuer(), " fid=", fid)
		for how in ["stealth", "force"]:
			C.begin("konoha")
			await _w(1.0)
			C._to_prison()
			await _w(4.0)
			C.D()["day"] = 1
			var tries := 0
			while not C.D().has("rescue") and tries < 30:
				C._rescue_roll(2)
				tries += 1
			Hud.close_dialog()
			print("CP kurtarma geldi=", C.D().get("rescue", ""), " deneme=", tries)
			C._rescue(fid, how)
			await _w(2.5)
			var foes := 0
			var allies := 0
			for e in get_tree().get_nodes_in_group("fighters"):
				if e is Enemy and not e.dead and e.global_position.distance_to(main.player.global_position) < 40.0:
					if e.team == "enemy" and String(e.get_meta("faction", "")) == "konoha":
						foes += 1
					if e.has_meta("friend_id"):
						allies += 1
			print("CP %s: oda=%s düşman muhafız=%d yanında dost=%d takımda=%s" % [how, Interiors.inst.inside, foes, allies, Friends.all()[fid].get("party", false)])
			if how == "force":
				await _shot("kurtarma")
			for e in get_tree().get_nodes_in_group("fighters"):
				if e is Enemy and (e.has_meta("friend_id") or String(e.get_meta("faction", "")) == "konoha"):
					e.queue_free()
			Friends.all()[fid]["party"] = false
			C.D().erase("rescue")
			main.player.hp = main.player.max_hp
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit()
		return
	if OS.get_environment("CELL") == "1":
		C.begin("konoha")
		await _w(1.0)
		C._to_prison()
		await _w(5.0)
		for yy in [180.0, 0.0]:
			main.player.yaw = yy
			await _w(1.2)
			await _shot("hucre_%d" % int(yy))
		Game.delete_slot(96); Game.profile = {}
		get_tree().quit()
		return
	print("CP önce: silah=", Game.profile["equip"].get("sag", "-"), " para=", Game.profile["ryo"])
	C.begin("konoha")
	await _w(3.0)
	print("CP taşıma: muhafız=", C.guards.size(), " silah=", Game.profile["equip"].get("sag", "-"), " para=", Game.profile["ryo"], " müsadere=", Game.profile.get("confiscated", {}).keys())
	await _shot("tasima")
	# QTE'leri başar
	var t := 0.0
	var ok := 0
	while t < 60.0 and C.phase == "transport":
		await _w(0.1)
		t += 0.1
		if not C.qte.is_empty() and float(C.qte["t"]) < 0.9:
			if ok == 1:
				await _shot("qte")
			await _press(String(C.qte["a"]))
			ok += 1
	print("CP QTE başarı=%d ölçek=%.0f aşama=%s" % [ok, C.meter, C.phase])
	await _w(1.0)
	await _shot("kirdi")
	for g in C.guards:
		if is_instance_valid(g):
			g.die({"attacker": main.player})
	await _w(1.5)
	print("CP çanta=", not C.bag.is_empty(), " aşama=", C.phase)
	C.take_bag()
	await _w(1.0)
	print("CP geri: silah=", Game.profile["equip"].get("sag", "-"), " para=", Game.profile["ryo"])
	# ikinci: hücre
	C.begin("konoha")
	await _w(1.0)
	C._to_prison()
	await _w(5.0)
	print("CP hücre: oda=", Interiors.inst.inside, " noktalar=", Interact.items.filter(func(it): return String(it.get("kind", "")).begins_with("prison_")).size())
	main.player.yaw = 180.0
	await _w(1.0)
	await _shot("hucre")
	C.sleep()
	Hud.close_dialog()
	print("CP gün=", C.D().get("day"))
	var tries := 0
	while Interiors.inst.inside == "prison_cell" and tries < 4:
		C.escape_try()
		tries += 1
		await _w(0.3)
	print("CP kaçış denemesi=%d hâlâ içeride=%s başarısız=%s" % [tries, Interiors.inst.inside == "prison_cell", C.D().get("fails")])
	if Interiors.inst.inside == "prison_cell":
		C.escape_out(false)
	await _w(4.0)
	var ev: Array = Interact.items.filter(func(it): return String(it.get("kind", "")) == "evidence_store")
	print("CP kanıt deposu=", ev.size(), " oda=", Interiors.inst.inside)
	if not ev.is_empty():
		main.player.global_position = ev[0]["pos"] + Vector3(0, 0, 3)
		var to: Vector3 = ev[0]["pos"] - main.player.global_position
		main.player.yaw = rad_to_deg(atan2(-to.x, -to.z))
		await _w(1.5)
		await _shot("depo")
		C.take_evidence(ev[0])
		await _w(0.5)
		print("CP depodan sonra: silah=", Game.profile["equip"].get("sag", "-"), " para=", Game.profile["ryo"])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
