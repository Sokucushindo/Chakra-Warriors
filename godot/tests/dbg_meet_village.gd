extends Node
## Başka köyde tanışılan ninjanın kaydındaki köy + rütbe (kıyafet arketipi / ad etiketiyle tutuyor mu)
var main: Node

func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.25, 0.4), "pants": Color(0.1, 0.1, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(1.0).timeout
	Hud.close_dialog()
	var v = Game.village("iwa")
	main.player.global_position = Game.from_map(Vector2(v["x"], v["y"])) + Vector3(0, 3, 0)
	await get_tree().create_timer(6.0).timeout
	var tk = get_tree().get_nodes_in_group("talkers").filter(func(c): return c.get("oarch") != null)
	var cases = [["genin", ""], ["chunin", ""], ["jonin", ""], ["guard", "Iwa Chūnin"], ["civ", "Iwa Jōnin"]]
	for i in cases.size():
		var c = tk[i]
		c.oarch = cases[i][0]
		c.display = cases[i][1]
		c.look["age"] = "adult"
		var band0 = c.look.get("village")
		if i == 0: c.look.erase("village")
		if i == 1: c.look["village"] = "kumo"
		c.global_position = main.player.global_position + Vector3(i, 0, 2)
		var before = Friends.all().keys()
		Friends._meet(c, "", true)
		for id in Friends.all():
			if not id in before:
				var f = Friends.all()[id]
				print("MV i=%d band0=%s band=%s -> village=%s rank=%d" % [i, str(band0), str(c.look.get("village")), f["village"], f["rank"]])
	get_tree().quit()
