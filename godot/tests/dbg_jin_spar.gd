extends Node
## Tanıdık jinchūriki ile idman (Discord yororor.png): Shukaku taşıyıcısı tanıdık; idman düşmanı kurulur, 25 sn dövüşür,
## can adım adım düşürülür. Çıktı "JS ..." satırları: hp/güç/beceri, pelerin seviyesi, canavar tekniği, oyuncuya hasar.
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "suna", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(8.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(2.0).timeout
	var pl = main.player
	var h: Dictionary = TailedBeasts.host_of("shukaku")
	if h.is_empty():
		var b: Dictionary = TailedBeasts.beasts().get("shukaku", {})
		print("JS shukaku durumu: ", b.get("state", "?"))
		b["state"] = "host"
		b["host"] = {"name": "Sabaku Test", "village": "suna", "gender": "m", "level": 110}
		TailedBeasts.beasts()["shukaku"] = b
		h = TailedBeasts.host_of("shukaku")
	print("JS taşıyıcı: ", h.get("name", "?"), " köy=", h.get("village", "?"), " lv=", h.get("level", "?"))
	var F = LazyFx.g("Friends")
	F.all()["f900"] = {"name": String(h["name"]), "jin_name": String(h["name"]), "beast": "shukaku", "clan": "", "rank": 2, "bond": 20, "look": {"gender": String(h.get("gender", "m"))}, "element": "fuuton"}
	var a = F.arch(F.all()["f900"])
	if not a.has("beast"):
		a["power"] = float(a.get("power", 1.0)) * 0.8
	a["name"] = "%s (idman)" % String(h["name"])
	print("JS kurulum hp=%.0f güç=%.2f beceri=%s seviye=%d canavar=%s" % [a["hp"], a["power"], str(a.get("skill", "-")), a["level"], str(a.get("beast", "YOK"))])
	var e = Enemy.new()
	e.setup(a)
	e.set_meta("spar", true)
	e.set_meta("faction", "duel")
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 8.0
	e.target = pl
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	var hp0: float = pl.hp
	var techs := 0
	for t in 50:
		await get_tree().create_timer(0.5).timeout
		if not is_instance_valid(e):
			break
		if t % 5 == 4:
			e.hp = maxf(e.max_hp * 0.27, e.hp - e.max_hp * 0.08)
		if e.ranged_cd > 3.0 and t % 2 == 0:
			techs += 0
		if t % 10 == 9:
			print("JS t=%.0f can %%%.0f pelerin=%d jin_ok=%s oyuncuya hasar=%.0f buff=%s" % [t * 0.5, e.hp / e.max_hp * 100.0, int(e.get_meta("jin_lvl", 0)), str(e.get_meta("jin_ok", "?")), hp0 - pl.hp, str(e.buffs.has("beast"))])
	get_tree().quit()
