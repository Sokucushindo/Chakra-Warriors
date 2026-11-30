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
	Game.profile["rank"] = 6
	var CP = LazyFx.g("ClanPolitics")
	await _w(2.0)
	CP._live_start("konoha", "uchiha")
	await _w(2.0)
	print("CU canlı darbe: darbeci=", (CP.live.get("nodes", []) as Array).size(), " korumalar=", LazyFx.g("KageGuard").nodes.size())
	for e in CP.live.get("nodes", []):
		if is_instance_valid(e):
			e.queue_free()
	CP.live = {}
	CP._succeed("konoha", "uchiha")
	await _w(1.0)
	print("CU devrildi: rütbe=", Game.profile["rank"], " Kage mi=", Kage.is_kage(), " kaçak=", Orgs.is_rogue(), " yeni Kage=", Kage.kage_name("konoha"), " korumalar=", LazyFx.g("KageGuard").nodes.size())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
