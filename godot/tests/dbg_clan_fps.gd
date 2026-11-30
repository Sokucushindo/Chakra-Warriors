extends Node
## Klan mahallesinde FPS (oyuncu çözünürlüğü): Uchiha mahallesinin ortasında 20 sn ortalama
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
	main.world.env.time_of_day = 0.5
	WorldDay.auto = false
	var v: Dictionary = Game.village("konoha")
	var at: Vector3 = Game.from_map(Vector2(v["x"], v["y"]) + (ClanWorld.KONOHA_DISTRICT["uchiha"][0] as Vector2) + Vector2(40, 0))
	at.y = Game.ground_height(at.x, at.z) + 1.0
	main.player.global_position = at
	await _w(25.0)
	var n := 0
	var s := 0.0
	for i in 40:
		await _w(0.5)
		s += Engine.get_frames_per_second()
		n += 1
	var rs: int = get_tree().get_nodes_in_group("talkers").filter(func(x): return x is ClanResident).size()
	var all_v: int = get_tree().get_nodes_in_group("talkers").size()
	print("CFPS sınır=", OS.get_environment("RESN"), " klan sakini=", rs, " toplam konuşulabilir kişi=", all_v, " FPS ort=", snappedf(s / n, 0.1))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
