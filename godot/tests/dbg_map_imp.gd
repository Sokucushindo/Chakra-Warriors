extends Node
## Haritanın yan listesi: her köyün merkezinde önemli yerler (akademi, Kage kulesi...) yakına gitmeden listede mi (2026-12-05).
## VIDS=köy,köy... Çıktı: MI satırları; ilk köyde harita açılıp görüntü alınır (mi_<köy>).
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	var vids := (OS.get_environment("VIDS") if OS.get_environment("VIDS") != "" else "konoha").split(",", false)
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": vids[0], "element": "katon", "hair_style": "diken", "hair": Color(0.85, 0.3, 0.12), "top": Color(0.9, 0.45, 0.12), "eye": Color(0.2, 0.4, 0.9), "skin": Color(0.96, 0.8, 0.66), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var pl = main.player
	for vid in vids:
		var v = Game.village(vid)
		var c = Game.from_map(Vector2(v["x"], v["y"]))
		pl.respawn(Vector3(c.x, Game.terrain_height(c.x, c.z) + 1.0, c.z) + Vector3(60, 0, 40))
		await get_tree().create_timer(20.0).timeout
		var rm = Game.world.get("road_map")
		var rz: float = rm.local_rect.z if rm and rm.local_map else 1600.0
		var lms: Array = Interact.landmarks(pl.global_position, rz * 0.7)
		var imp := []
		var rest := 0
		for l in lms:
			if l.get("important", false):
				imp.append("%s %dm" % [l["name"], int(l["pos"].distance_to(pl.global_position))])
			else:
				rest += 1
		print("MI %s r=%d onemli=%d diger=%d :: %s" % [vid, int(rz * 0.7), imp.size(), rest, ", ".join(imp)])
		if vid == vids[0]:
			Menus.region_map(main)
			await get_tree().create_timer(1.0).timeout
			await main.shot("mi_" + vid)
			for ch in get_tree().root.get_children():
				pass
	get_tree().quit()
