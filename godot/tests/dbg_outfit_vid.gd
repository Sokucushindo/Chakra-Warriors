extends Node
## Kullanıcı: herkes Konoha chūnin giyiyor. Köy düşmanı / küçük köy NPC'si kendi köy setini giymeli (OV satırları)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	for k in ["kumo", "kiri", "iwa", "suna", "oto"]:
		var a = Enemy.archetype(k, 0)
		var L: Dictionary = a["look"]
		print("OV dusman %s: koy=%s set=%s yelek=%s" % [k, L.get("village"), L.get("set_id", L.get("set", "-")), L.get("vest")])
	for v in Game.world_info.get("villages", []):
		var p = Game.from_map(Vector2(v["x"], v["y"]))
		print("OV yakin %s -> %s" % [v["id"], Outfits.village_near(p)])
	get_tree().quit()
