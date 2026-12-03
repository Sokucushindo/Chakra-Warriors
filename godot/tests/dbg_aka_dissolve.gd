extends Node
## Akatsuki'nin lideri + bütün üyeleri ölünce örgüt dağılır, heykeldeki canavarlar serbest, Gedō Mazō kalkar
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	Game.paused = true
	var ps: Array = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q.get("level", 0)) >= 20).slice(0, 4)
	var d: Dictionary = WorldAkatsuki.D()
	var sl := []
	sl.resize(10)
	sl.fill("")
	for i in 4:
		sl[i] = String(ps[i]["id"])
	d["leader"] = sl[0]
	d["slots"] = sl
	d["phase"] = "biju"
	d["assign"] = {}
	d["funds"] = 0
	d["cave"] = WorldAkatsuki._pick_cave()
	d["me"] = {}
	WorldAkatsuki.give_rinnegan(ps[0], "")
	var J: Dictionary = WorldJubi.D()
	J["by"] = sl[0]
	J["stage"] = "gather"
	for id in ["shukaku", "matatabi"]:
		TailedBeasts.beasts()[id]["state"] = "mazo"
		(J["mazo"] as Array).append(id)
	TailedBeasts.beasts()["isobu"]["state"] = "aka_seal"
	print("AD once orgut=%s heykel=%d shukaku=%s" % [WorldAkatsuki.exists(), (J["mazo"] as Array).size(), TailedBeasts.beasts()["shukaku"]["state"]])
	# lider ölür, üyeler yaşar: örgüt sürer (yeni lider)
	WorldPeople._die(ps[0], "test")
	WorldAkatsuki.world_tick()
	print("AD lider oldu: orgut=%s yeni_lider=%s" % [WorldAkatsuki.exists(), WorldAkatsuki.D()["leader"]])
	WorldJubi.world_tick()   # 2026-12-03: heykel yeni lidere geçmeli, canavarlar salınmamalı
	print("AD heykel devri: sahip_yeni_lider=%s heykel=%d shukaku=%s" % [String(WorldJubi.D()["by"]) == String(WorldAkatsuki.D()["leader"]), (WorldJubi.D()["mazo"] as Array).size(), TailedBeasts.beasts()["shukaku"]["state"]])
	for i in range(1, 4):
		WorldPeople._die(ps[i], "test")
	WorldAkatsuki.world_tick()
	print("AD hepsi oldu: orgut=%s heykel=%d shukaku=%s matatabi=%s isobu=%s jubi_by='%s'" % [WorldAkatsuki.exists(), (WorldJubi.D()["mazo"] as Array).size(), TailedBeasts.beasts()["shukaku"]["state"], TailedBeasts.beasts()["matatabi"]["state"], TailedBeasts.beasts()["isobu"]["state"], WorldJubi.D()["by"]])
	get_tree().quit()
