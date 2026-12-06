extends Node
## Yetim yolu hedef oku: işaret silinince (oyunu kapatıp açma) ok yine adımın nesnesini gösteriyor mu (ARR satırları)
var main: Node
var OP
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _rep(tag: String, want: Vector3) -> void:
	Game.profile.erase("waypoint")
	Game.profile["track"] = ""
	await _w(1.0)
	var M = Missions
	print("ARR %s isaret=%s ad=%s nesneye_uzaklik=%.1f" % [tag, str(M.has_marker), str(M.target_name), (M.target_marker as Vector3).distance_to(want) if M.has_marker else -1.0])
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "suiton", "village": "ame", "origin": "orphan", "hair_style": "uzun", "hair": Color(0.7, 0.1, 0.1), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "child"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(3.0)
	Hud.close_dialog()
	OP = LazyFx.g("OrphanPath")
	await _rep("bos", OP.shelter_pos())
	OP._job_start("steal")
	await _w(1.0)
	var j: Dictionary = OP.D()["job"]
	await _rep("calma", Vector3(float(j["at"][0]), float(j["at"][1]), float(j["at"][2])))
	OP.D()["job"] = {}
	OP.D()["stage"] = "sennin"
	main.player.respawn(OP.shelter_pos() + Vector3(0, 0.3, 3))
	await _w(3.0)
	OP._lesson_start(1)
	await _w(1.0)
	var first = OP._scene.get_child(0) if is_instance_valid(OP._scene) else null
	await _rep("ders1", first.global_position if first else Vector3.ZERO)
	get_tree().quit()
