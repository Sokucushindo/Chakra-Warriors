extends Node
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
	var R = LazyFx.g("Renown")
	print("RN başlangıç ün=", R.fame(), " kötü=", R.infamy())
	Game.profile["level"] = 220
	Game.profile["rank"] = 6
	print("RN Kage ün=", R.fame(), " kötü=", R.infamy())
	# yolda: köy dışına çık
	var v: Dictionary = Game.village("konoha")
	var out: Vector3 = Game.from_map(Vector2(v["x"], v["y"]) + Vector2(float(v["r"]) + 300.0, 0))
	out.y = Game.ground_height(out.x, out.z) + 1.0
	main.player.respawn(out)
	await _w(4.0)
	Hud.close_dialog()
	R._admirer()
	var t := 0.0
	while t < 25.0 and not Hud.dialog_open():
		await _w(0.5)
		t += 0.5
	print("RN hayran: ", Hud.last_dialog.substr(0, 100), " | ", Hud.last_options.map(func(o): return String(o["label"])))
	if not Hud.last_options.is_empty():
		Hud.last_options[0]["cb"].call()
	await _w(1.0)
	print("RN takım=", LazyFx.g("Friends").party_ids().size())
	Hud.close_dialog()
	Orgs.state()["bounty"] = 200000
	Orgs.flags()["infamy"] = 2000
	print("RN ödüllü kötü=", R.infamy())
	R._hunter()
	await _w(1.0)
	print("RN avcı geldi=", get_tree().get_nodes_in_group("fighters").filter(func(n): return n is Enemy and n.team == "enemy" and n.target == main.player).size())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
