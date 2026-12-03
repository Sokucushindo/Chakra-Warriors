extends Node
## Akatsuki zamana yayılıyor mu: yetimin lideri ölünce kuruluş 18 yaşı bekler; kuruluştan sonra üye / av yıllara yayılır
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	Game.paused = true   # gerçek zamanlı tikler karışmasın: dünya turunu elle çeviriyoruz
	var pr = Game.profile
	WorldAkatsuki._ensure_heir()
	var heir: Dictionary = WorldPeople.get_p(String(pr.get("aka_heir", "")))
	var o: Dictionary = pr.get("orphans", {})
	print("AP heir=%s yas=%.1f" % [not heir.is_empty(), Aging.person_years(heir)])
	# lider erken görevde ölebilir mi (yaş < 16): 200 görev dönüşü
	var lead: Dictionary = WorldPeople.get_p(String(o["lead"]))
	var v: Dictionary = Game.village("ame")
	var home := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	for k in 200:
		o["dest"] = [home.x + 500.0, home.z]
		WorldAkatsuki._orphan_arrive(o, true)
	print("AP 200 gorev sonra lider_canli=%s (yas %.1f)" % [WorldPeople.alive(lead), Aging.person_years(heir)])
	WorldPeople._die(lead, "test")
	WorldAkatsuki.orphan_tick(0.1)
	pr["clock"] = float(pr["clock"]) + 1000.0
	WorldAkatsuki.world_tick()
	print("AP yas %.1f, yas bitti: kuruldu=%s" % [Aging.person_years(heir), WorldAkatsuki.exists()])
	# yıllar akar: her tur 90 sn
	var yrs := 0.0
	var last := ""
	while not WorldAkatsuki.exists() and yrs < 10.0:
		pr["clock"] = float(pr["clock"]) + 90.0
		yrs += 90.0 / Aging.YEAR
		WorldAkatsuki.world_tick()
	print("AP kurulus: %.1f yil sonra, heir yasi %.1f" % [yrs, Aging.person_years(heir)])
	var t0 := float(pr["clock"])
	for i in int(8.0 * Aging.YEAR / 90.0):
		pr["clock"] = float(pr["clock"]) + 90.0
		WorldPeople.data()   # kayıt dursun
		LazyFx.g("WorldAmbition").world_tick()
		var y := (float(pr["clock"]) - t0) / Aging.YEAR
		var s := "uye=%d donem=%s mazo=%d" % [WorldAkatsuki.members().size(), String(WorldAkatsuki.D().get("phase", "")), (WorldJubi.D()["mazo"] as Array).size()]
		if s != last:
			print("AP %.2f yil: %s" % [y, s])
			last = s
	get_tree().quit()
