extends Node
## Kullanıcı: Suna'ya saldırınca isimli ninjalar yürüyüp selam veriyor (SA satırları)
var main: Node


func _named(pp: Vector3) -> Array:
	var o = []
	for v in get_tree().get_nodes_in_group("talkers"):
		if is_instance_valid(v) and v.has_meta("world_person") and v.global_position.distance_to(pp) < 70.0:
			o.append(v)
	return o


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	Game.profile["level"] = 80
	var v = Game.village("suna")
	var c = Game.from_map(Vector2(v["x"], v["y"]))
	Game.player.global_position = c + Vector3(20, 3, 20)
	await get_tree().create_timer(15.0).timeout
	var pp = Game.player.global_position
	var nm = _named(pp)
	print("SA once isimli=%d %s" % [nm.size(), nm.map(func(x): return "%s(%s|ninja=%s hunter?)" % [x.display, x.role, LazyFx.g("Friends").is_ninja(x)])])
	Orgs.blood_alarm("suna")
	await get_tree().create_timer(1.0).timeout
	for x in nm:
		if is_instance_valid(x):
			print("SA hunter %s = %s | spared=%s interior=%s vnear=%s" % [x.display, Orgs._hunter(x), Orgs._spared(x), x.interior, LazyFx.g("Outfits").village_near(x.global_position)])
	await get_tree().create_timer(5.0).timeout
	var left = _named(pp)
	var foes = get_tree().get_nodes_in_group("enemies").filter(func(e): return is_instance_valid(e) and e.has_meta("world_person"))
	print("SA sonra kalan isimli=%d, dusmana donen gercek kisi=%d, blood=%s" % [left.size(), foes.size(), Orgs.blood_on("suna")])
	await get_tree().create_timer(90.0).timeout
	print("SA 96 sn sonra: alarm=%s baskin=%s" % [Orgs.blood_on("suna"), not Orgs._raid.is_empty()])
	get_tree().quit()
