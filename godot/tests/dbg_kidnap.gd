extends Node
## Kaçırma uçtan uca: sivil kaçır → peşinden gelir → iz sürücüler → yen → eve götür → fidye reddi → kurtarma takımı → kuşatma
## + ninja kaçır (dövüş, ölmez bayılır)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("D:/Naruto 3D Game/_tmp/kd_%s.png" % n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["level"] = 150
	var K = LazyFx.g("Kidnap")
	var pl = main.player
	# 1) sivil
	var civ = null
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and v.role == "walker" and not LazyFx.g("Friends").is_ninja(v) and v.visible:
			civ = v
			break
	pl.global_position = civ.global_position + Vector3(2, 0.3, 0)
	var opts: Array = LazyFx.g("Crime").attack_option(civ)
	print("KD seçenekler=", opts.map(func(o): return String(o["label"])))
	opts[1]["cb"].call()
	await _w(1.5)
	print("KD rehine: taşınan=", K.D()["carry"].get("name"), " düğüm=", is_instance_valid(K.node), " köy=", K.D()["carry"].get("vid"), " işaret=", Game.profile.get("waypoint", [0,0,0,"-"])[3])
	# yürü: rehine peşinden gelir mi
	pl.global_position += Vector3(25, 0, 0)
	await _w(5.0)
	print("KD 25 m sonra rehine uzaklığı=%.1f" % K.node.global_position.distance_to(pl.global_position))
	await _shot("rehine")
	K.D()["carry"]["chase"] = 0.0
	await _w(1.5)
	print("KD iz sürücü sayısı=", K.team.size())
	await _shot("izsurucu")
	for e in K.team:
		e.hp = 0.0
		e.die({"attacker": pl})
	await _w(2.0)
	print("KD iz sürücüler yenildi: kalan=", K.team.size(), " rehine hâlâ=", not K.D()["carry"].is_empty())
	# eve götür
	var door = HomeLife.door_pos()
	var hit: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) == "home_player":
			hit = it
	pl.global_position = (hit["pos"] as Vector3) + Vector3(0, 0.3, 0)
	await _w(1.0)
	Interiors.inst.enter(hit)
	await _w(4.0)
	print("KD evde: tutulan=", (K.D()["held"] as Array).size(), " taşınan boş=", K.D()["carry"].is_empty())
	var r: Dictionary = K.D()["held"][0]
	K._interrogate(r)
	print("KD sorgu: ", Hud.last_dialog.substr(0, 90))
	K._ransom(r)
	r["ransom"] = 0.0
	seed(7)
	# fidyeyi reddetsinler
	var paid := false
	K._t = 0.0
	var rr = randf
	r["raid"] = 0.0
	r.erase("ransom")
	K._t = 0.0
	K._ransoms(1.0)
	await _w(4.0)
	print("KD kurtarma takımı: sayı=", K.team.size(), " tür=", K.team_kind, " oda=", Interiors.inst.inside)
	if Interiors.inst.inside == "":
		await _shot("kurtarma")
	# içeride kalırsa kapıyı kırarlar
	Interiors.inst.enter(hit)
	await _w(4.0)
	K.team_rec["siege"] = 0.0
	K._team_tick()
	print("KD kuşatma sonrası: tutulan=", (K.D()["held"] as Array).size(), " son afiş=", Hud.last_dialog.substr(0, 40))
	Interiors.inst.exit()
	await _w(3.0)
	# 2) ninja
	var nin = null
	for v in get_tree().get_nodes_in_group("talkers"):
		if v is Villager and v.visible and LazyFx.g("Friends").is_ninja(v) and not v.get("interior"):
			if nin == null or (v.get("buddy") != null and is_instance_valid(v.get("buddy"))):
				nin = v
	var want: String = String(nin.display) if nin != null else ""
	print("KD hedef=", want, " yanında arkadaşı=", nin != null and nin.get("buddy") != null and is_instance_valid(nin.get("buddy")))
	if nin != null:
		pl.global_position = nin.global_position + Vector3(2, 0.3, 0)
		await _w(0.5)
		LazyFx.g("Kidnap").start(nin)
		await _w(1.0)
		var foe = null
		for f in get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and f.has_meta("kidnap"):
				foe = f
		print("KD ninja direniyor=", foe != null, " işaretli kişi=", foe.display_name if foe else "-", " aynı kişi=", foe != null and String(foe.display_name) == want)
		if foe:
			foe.hp = 0.0
			foe.die({"attacker": pl})
			await _w(1.5)
			print("KD ninja bayıldı: taşınan=", K.D()["carry"].get("name"), " ninja=", K.D()["carry"].get("ninja"))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
