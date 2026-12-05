extends Node
## Kendi örgüt: aday gücü örgütün gücüne göre + yerel haritada sığınak hep listede (oyuncu bildirimi 2026-12-05)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "nara", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var PO = LazyFx.g("PlayerOrg")
	for goal in ["kekkei", "joho", "yohei"]:
		Game.profile["level"] = 30 if goal != "yohei" else 60
		Game.profile.erase("porg")
		PO._create(goal, "")
		Hud.close_dialog() if Hud.has_method("close_dialog") else null
		var c: Array = PO.candidates()
		print("ORG ", goal, " oyuncu ", Game.profile["level"], " sinir ", PO.reach_lv(), " adaylar ", c.map(func(p): return int(p["level"])))
	var h0: Vector3 = Orgs.hideout_pos()
	Orgs.flags().erase("hideout")   # kaçak olma / af / soya geçiş bunu siler
	var h1: Vector3 = Orgs.hideout_pos()
	Orgs.flags().erase("hideout")
	var h2: Vector3 = Orgs.hideout_pos()
	print("ORG siginak once ", h0, " sonra ", h1, " ", h2, " ayni=", h0.distance_to(h1) < 0.5 and h0.distance_to(h2) < 0.5)
	Game.profile["track"] = ""
	Game.profile.erase("waypoint")
	main.call("open_map") if main.has_method("open_map") else Menus.region_map(main)
	await get_tree().create_timer(0.8).timeout
	var found := false
	for n in get_tree().root.find_children("*", "Button", true, false):
		if String(n.text).contains("Örgütün sığınağı") or String(n.text).contains("organization's hideout"):
			found = true
			print("ORG harita dugme: ", n.text)
	print("ORG haritada_siginak=", found)
	get_tree().quit()
