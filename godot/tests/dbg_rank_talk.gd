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
	await _w(6.0)
	for rk in [6, 3, 1]:
		Game.profile["rank"] = rk
		var vs: Array = get_tree().get_nodes_in_group("talkers").filter(func(n): return n is Villager and n.role in ["walker", "shopper", "sitter", "kid", "customer"] and n.global_position.distance_to(main.player.global_position) < 120.0)
		var out := []
		for v in vs.slice(0, 6):
			v.talk()
			await _w(0.1)
			out.append(Hud.last_dialog.substr(0, 70) if Hud.dialog_open() else (v.bubble.text if v.get("bubble") and v.bubble else "?"))
			Hud.close_dialog()
		print("RT rütbe ", rk, " konuşma: ", out)
		if not vs.is_empty():
			print("RT rütbe ", rk, " çarpma: ", LazyFx.g("Talk").rank_line(vs[0], "bump"))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
