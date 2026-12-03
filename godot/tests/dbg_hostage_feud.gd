extends Node
## Discord hatası: kan davalı köyde peşindeki bağlı rehine oyuncuya vuruyordu. Rehine saldırı modunda mı (_ff), peşinde mi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 999999.0
	pl.hp = 999999.0
	Kage.kage_killed("suna", true)
	var v = Game.village("suna")
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var at: Vector3 = Missions.open_ground(c + Vector3(25, 0, 25), 20.0)
	at.y = Game.ground_height(at.x, at.z) + 0.3
	pl.respawn(at)
	await _w(3.0)
	var K = LazyFx.g("Kidnap")
	K._take({"name": "Suna Kizi", "look": {"gender": "f", "years": 25.0}, "vid": "suna", "ninja": false, "wp": "", "rank": 0}, at + Vector3(2, 0, 0))
	await _w(1.0)
	var n0 = K.node
	for k in 5:
		await _w(2.0)
		var h = K.node
		print("HF t=%d gecerli=%s ayni=%s saldiri=%s mesafe=%.1f davali=%s" % [k * 2, str(is_instance_valid(h)), str(h == n0), str(h.get("_ff") if is_instance_valid(h) else -9),
			h.global_position.distance_to(pl.global_position) if is_instance_valid(h) else -1.0, str(Orgs.feud_on(LazyFx.g("VillageFall").vid_at(h.global_position, 1.08)) if is_instance_valid(h) else false)])
	print("HF bitti")
	get_tree().quit()
