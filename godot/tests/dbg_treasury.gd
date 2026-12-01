extends Node
## Kage hazinesi 15 gün: MODE=idle (hiç ilgilenmez) / active (her gün hazır takımları en iyi işe yollar) / spend (active + olaylara para)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await get_tree().create_timer(0.5).timeout
	Hud.close_dialog()
	Game.profile["rank"] = 6
	var K = Kage
	var k = K.st()
	K._ensure_squads()
	K._gen_requests()
	for mode in ["idle", "active", "spend"]:
		k["funds"] = 60000
		k["events"] = []
		for sq in k["squads"]:
			sq["status"] = "hazır"; sq["busy"] = 0.0; sq["morale"] = 60
		var line := []
		var spent := 0
		var earned := 0
		for day in 15:
			if mode != "idle":
				for i in (k["squads"] as Array).size():
					var sq = k["squads"][i]
					if sq["status"] != "hazır":
						continue
					var best = null
					var bv := -1.0
					for r in k["requests"]:
						var v: float = float(r["pay"]) * K.success_chance(sq, r) / float(r["days"])
						if v > bv:
							bv = v; best = r
					if best != null:
						K.assign(i, int(best["id"]))
			var f0 := int(k["funds"])
			for s in 24:   # bir gün 240 sn: 10 sn'lik adımlarla
				K._process(K.DAY_LEN / 24.0)
			earned += int(k["funds"]) - f0
			if mode == "spend":
				for ev in (k["events"] as Array).duplicate():
					var before := int(k["funds"])
					K.resolve_event(int(ev["id"]), "kabul")
					spent += before - int(k["funds"])
			line.append(int(k["funds"]))
		print("TR %s gelir/gun=%d gunluk taban=%d harcanan=%d hazine: %s" % [mode, earned / 15, K.daily_income(), spent, str(line)])
	get_tree().quit()
