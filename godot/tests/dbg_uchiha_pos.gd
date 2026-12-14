extends Node
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	var v: Dictionary = Game.village("konoha")
	print("UP konoha x=%s y=%s r=%s merkez_dunya=%s" % [v.get("x"), v.get("y"), v.get("r"), str(Game.from_map(Vector2(float(v["x"]), float(v["y"]))))])
	var VL = load("res://scripts/world/village_life.gd")
	for s in VL.sites.get("konoha", []):
		if s["type"] in ["clan_home", "police", "dojo", "crowd"]:
			var p: Vector3 = s["pos"]
			var c := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
			print("UP %s pos=%s terrain=%.1f ground=%.1f merkeze=%.0f village_of=%s" % [s["type"], str(p), Game.terrain_height(p.x, p.z), Game.ground_height(p.x, p.z), Vector2(p.x - c.x, p.z - c.z).length(), WorldDay.village_of(p)])
	print("UP oyuncu=%s" % str(main.player.global_position))
	get_tree().quit()
