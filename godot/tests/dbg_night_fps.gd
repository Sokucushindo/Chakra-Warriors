extends Node
## Gece eklemeleri sonrası FPS: Kage olarak köyde (korumalar yanında) + makamda (takım liderleri, sorumlular, sözcüler)
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _fps(sec: float) -> float:
	var s := 0.0
	var n := 0
	var t := 0.0
	while t < sec:
		await get_tree().process_frame
		s += Engine.get_frames_per_second()
		n += 1
		t += get_process_delta_time()
	return s / maxf(1.0, n)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	main.world.env.time_of_day = 0.45
	WorldDay.auto = false
	var mode := OS.get_environment("KAGE")
	if mode == "1":
		Game.profile["rank"] = 6
		Kage.st()
		Kage._ensure_squads()
		Kage._gen_event()
	await _w(8.0)
	Hud.close_dialog()
	print("NF köy (Kage=", mode, ") FPS=", snappedf(await _fps(15.0), 0.1))
	var dr: Dictionary = LazyFx.g("KageSummit").host_door("konoha")
	main.player.respawn(dr["pos"])
	await _w(2.0)
	Interiors.inst.enter(dr)
	await _w(8.0)
	Hud.close_dialog()
	print("NF makam (Kage=", mode, ") FPS=", snappedf(await _fps(10.0), 0.1), " kişi=", get_tree().get_nodes_in_group("talkers").size())
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
