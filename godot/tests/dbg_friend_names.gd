extends Node
## Tanıdık adı çakışması (Discord karatay.png): eski kayıtta aynı adlılar ayrılır, yeni tanışmalar boşta ad alır. Çıktı "FN ..."
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "suna", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	var F = LazyFx.g("Friends")
	Game.profile["friend_names_v1"] = false
	Game.profile["friends"] = {"f1": {"name": "Natsuki", "clan": "", "look": {"gender": "f"}}, "f2": {"name": "Natsuki", "clan": "", "look": {"gender": "f"}}, "f3": {"name": "Natsuki", "clan": "nara", "look": {"gender": "f"}}}
	var fs = F.all()
	print("FN eski: ", fs["f1"]["name"], " | ", fs["f2"]["name"], " | ", fs["f3"]["name"])
	var names := {}
	for i in 30:
		var g = F._free_given(fs, true)
		fs["x%d" % i] = {"name": g, "clan": ""}
		names[g] = true
	print("FN 30 yeni tanışma, farklı ad sayısı: ", names.size())
	get_tree().quit()
