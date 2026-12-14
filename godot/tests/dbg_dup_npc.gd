extends Node
## Discord 2026-12-14 "Seigo Jōnin iki kopya": sahnede aynı dünya kişisinden birden fazla düğüm var mı
var main: Node


func _count(tag: String) -> void:
	var by := {}
	var tot := 0
	for n in main.find_children("*", "", true, false):
		if n is Node3D and n.has_meta("world_person") and not n.is_queued_for_deletion():
			var id := String(n.get_meta("world_person"))
			by[id] = by.get(id, []) + [String(n.get("display")) if n.get("display") != null else n.name]
			tot += 1
	var d := []
	for id in by:
		if (by[id] as Array).size() > 1:
			d.append("%s x%d" % [str(by[id][0]), by[id].size()])
	print("DUP %s: dunya_kisisi=%d cift=%d %s" % [tag, tot, d.size(), ", ".join(d)])


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	Game.world.env.time_of_day = 0.42
	for pt in ["training", "ramen", "academy", "hospital"]:
		var c: Vector3 = Exams.find_point([pt], "konoha")
		if c == Vector3.ZERO or c == Vector3.INF:
			continue
		c.y = Game.ground_height(c.x, c.z) + 0.3
		main.player.respawn(c)
		for k in 3:
			await get_tree().create_timer(12.0).timeout
			_count("%s t%d" % [pt, (k + 1) * 12])
	get_tree().quit()
