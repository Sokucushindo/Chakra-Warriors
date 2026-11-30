extends Node
## Konsey / zirve salonu kapısı makama döner; klan dertleri arada gelir (en çok 3, 5 dk arayla)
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
	Game.profile["rank"] = 6
	var CI = LazyFx.g("ClanIssues")
	var CF = LazyFx.g("ClanFolk")
	# dertler: tüm klanları 40 kez tara (eski kuralla onlarca dert açılırdı)
	for c in CF.clans("konoha"):
		CI.issues("konoha", c).clear()
	var msgs := 0
	var ms0: int = CI._msg_ms
	for k in 40:
		for c in CF.clans("konoha"):
			var r: Dictionary = LazyFx.g("ClanPolitics").rec("konoha", c)
			r.erase("iss_cd")
			CI.scan("konoha", c)
		if CI._msg_ms != ms0:
			msgs += 1
			ms0 = CI._msg_ms
	print("CD dert: açık=", CI.open_count("konoha"), " ulak=", msgs)
	CI._open_ms.clear()
	for c in CF.clans("konoha"):
		CI.issues("konoha", c).clear()
	for k in 5:
		for c in CF.clans("konoha"):
			LazyFx.g("ClanPolitics").rec("konoha", c).erase("iss_cd")
			CI.scan("konoha", c)
	print("CD 5 dk dolmadan ikinci tur: açık=", CI.open_count("konoha"))
	# konsey kapısı
	var dr: Dictionary = {}
	for it in Interact.items:
		if String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["hokage", "kage"]:
			dr = it
	main.player.respawn(dr["pos"])
	await _w(1.0)
	Interiors.inst.enter(dr)
	await _w(4.0)
	Interiors.inst.switch_room("konsey", "konoha")
	await _w(3.0)
	var pp: Vector3 = main.player.global_position
	var near := []
	for it in Interact.items:
		if it.get("interior", false) and pp.distance_to(it["pos"]) < float(it["radius"]) + 0.5:
			near.append(String(it["kind"]))
	print("CD konseyde girişteki etkileşimler=", near)
	for it in Interact.items:
		if it.get("interior", false) and String(it.get("kind", "")) in ["exit", "office_back"] and it["pos"].distance_to(Interiors.inst.L(0, 0, 0.9)) < 0.2:
			Progress.interact(it)
	await _w(3.0)
	print("CD kapıdan sonra oda=", Interiors.inst.inside)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
