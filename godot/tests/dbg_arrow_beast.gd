extends Node
## Hedef oku: canavar hedefi gerçek yerini izler (inde / taşıyıcıda); kaçak avı gerçek saklanma yeri
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.2, 0.2, 0.2), "top": Color(0.15, 0.2, 0.33), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await _w(2.0)
	Hud.close_dialog()
	for id in TailedBeasts.LAIRS:
		var st = TailedBeasts.beast_state(id)
		var w: Vector3 = TailedBeasts.where_is(id)
		var lair = Game.from_map(TailedBeasts.LAIRS[id])
		print("AB %s durum %s hedef-in farki %.0f m" % [id, st, Vector2(w.x - lair.x, w.z - lair.z).length() if w != Vector3.INF else -1.0])
	var id0 = String(TailedBeasts.LAIRS.keys()[0])
	Game.profile["waypoint"] = [0.0, 0.0, 0.0, "Av: test", "beast:" + id0]
	Game.profile["track"] = "waypoint"
	await _w(1.0)
	print("AB ok %s hedef %s gercek %s" % [str(Missions.has_marker), str(Missions.target_marker), str(TailedBeasts.where_is(id0))])
	var lst: Array = Missions._bingo()["list"]
	for e in lst:
		if e["status"] == "alive":
			Missions.track_bounty(int(e["id"])) if Missions.has_method("track_bounty") else e.set("tracked", true)
			e["tracked"] = true
			Game.profile["track"] = "bounty"
			await _w(1.0)
			var hp = Game.from_map(Vector2(e["hide"][0], e["hide"][1]))
			print("AB kacak ok-saklanma farki %.0f m (bolge farki %.0f)" % [Vector2(Missions.target_marker.x - hp.x, Missions.target_marker.z - hp.z).length(), Game.from_map(Vector2(e["area"][0], e["area"][1])).distance_to(hp)])
			break
	get_tree().quit()
