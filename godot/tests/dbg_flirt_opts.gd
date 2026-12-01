extends Node
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	var ids = Friends.all().keys()
	print("FRIENDS ", ids.size())
	var id = ids[0]
	var f: Dictionary = Friends.all()[id]
	f["look"]["gender"] = "f"; f["rank"] = 2; f["bond"] = 100; f["romance"] = "flört"; f["intent"] = "flirt"; f["love"] = 40
	f.erase("kin"); f["pupil"] = false; f["status"] = ""
	var now = Time.get_unix_time_from_system()
	for case in [["normal", 0.0, 0.0], ["away+cd", now + 600.0, now - 60.0]]:
		f["away"] = case[1]; f["last_flirt"] = case[2]; f["last_walk"] = case[2]
		print("CASE ", case[0], " ", Friends._romance_opts(id).map(func(o): return o["label"]))
	f["romance"] = "sevgili"; f["since"] = now - 300.0; f["love"] = 70; f["away"] = 0.0; f["last_flirt"] = 0.0; f["last_walk"] = now - 60.0
	print("CASE sevgili ", Friends._romance_opts(id).map(func(o): return o["label"]))
	get_tree().quit()
