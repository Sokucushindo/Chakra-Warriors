extends Node
## Açlık daveti: antrenman alanında aç kalınca aileden biri gelip çağırır; kabul → birlikte yemek (bedava), tok karın.
## Kaçak sığınağı kazanı: banka oturup çorba.
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await _w(1.0)
	var MI = LazyFx.g("MealInvite")
	var F = LazyFx.g("Friends")
	print("ML aile kardes=%s anne=%s" % [LazyFx.g("Kin").id_of("kardeş"), LazyFx.g("Kin").id_of("anne")])
	var tp: Vector3 = Exams.find_point(["training"])
	pl.global_position = tp + Vector3(3, 1, 3)
	pl.reset_physics_interpolation()
	await _w(2.0)
	Game.profile["ate_t"] = Aging.clock() - 3000.0
	Game.profile.erase("meal_inv_t")
	var ry0 = int(Game.profile["ryo"])
	var t0 = Time.get_ticks_msec()
	var got = false
	while Time.get_ticks_msec() - t0 < 25000:
		await _w(0.5)
		if MI._asked:
			got = true
			break
	print("ML davet geldi %s kim %s (%s) uzaklik %.1f" % [str(got), F.all().get(MI._who, {}).get("name", "?"), F.all().get(MI._who, {}).get("kin", ""), MI._node.global_position.distance_to(pl.global_position) if is_instance_valid(MI._node) else -1.0])
	await _w(0.6)
	var vp = get_viewport().get_texture().get_image()
	vp.save_png("res://../_tmp/ml/davet.png")
	if got:
		print("ML dest ", F.inst()._dest_for("meal").get("name", "YOK"), " act ", F.inst().act)
		var ramens = Interact.items.filter(func(x): return String(x.get("kind", "")) == "ramen" or String(x.get("room", "")) in ["teahouse", "bbq"])
		print("ML lokanta sayisi ", ramens.size(), " oyuncu ", pl.global_position)
		for r in ramens:
			print("ML  ", r.get("kind"), " ", r.get("room", ""), " ", r["pos"], " ic ", r.get("interior", false))
		F.begin_activity(MI._who, "meal")
		if not (F.inst().act as Dictionary).is_empty():
			F.inst().act["free"] = true
		print("ML etkinlik %s hedef %s" % [F.inst().act.get("kind", ""), F.inst().act.get("dest", {}).get("name", "")])
		# hedefe ışınla, yemeği izle
		var dest: Vector3 = F.inst().act["dest"]["pos"]
		pl.global_position = dest + Vector3(1.5, 0.5, 1.5)
		pl.reset_physics_interpolation()
		var t1 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 60000 and not (F.inst().act as Dictionary).is_empty():
			await _w(0.5)
		print("ML yemek bitti %s ryo farki %d tok %s" % [str((F.inst().act as Dictionary).is_empty()), int(Game.profile["ryo"]) - ry0, str(Buffs.has("tok"))])
	# kaçak sığınağı kazanı
	Hud.close_dialog()
	var it = {"pos": pl.global_position, "kind": "enter", "room": "rogue_hideout"}
	print("ML ic ", Interiors.inst.inside)
	if Interiors.inst.inside != "":
		await Interiors.inst.exit()
		await _w(1.0)
	await Interiors.inst.enter(it)
	await _w(1.0)
	print("ML girilen ", Interiors.inst.inside)
	var st = null
	for x in Interact.items:
		if String(x.get("kind", "")) == "rogue_stew":
			st = x
	print("ML kazan noktasi %s" % str(st != null))
	if st:
		Buffs.remove("tok")
		pl.global_position = st["pos"] + Vector3(0, 0.3, 0)
		pl.reset_physics_interpolation()
		pl.hp = pl.max_hp * 0.3
		Game.profile["ryo"] = 100
		Progress._rogue_stew(st)
		await _w(4.0)
		get_viewport().get_texture().get_image().save_png("res://../_tmp/ml/kazan.png")
		await _w(9.0)
		print("ML kazan sonrasi can %.2f ryo %d tok %s" % [pl.hp / pl.max_hp, int(Game.profile["ryo"]), str(Buffs.has("tok"))])
	get_tree().quit()
