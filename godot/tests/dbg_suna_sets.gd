extends Node
## Suna'daki ninjalar hangi seti giyiyor (kullanıcı: "Suna jōnini gri / yağmur kıyafeti giyiyor")
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": OS.get_environment("VID") if OS.get_environment("VID") != "" else "suna", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(6.0).timeout
	while main.loading != null:
		await get_tree().create_timer(0.5).timeout
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
	await get_tree().create_timer(25.0).timeout
	var cnt := {}
	for n in get_tree().get_nodes_in_group("talkers") + get_tree().get_nodes_in_group("enemies"):
		if not ("model" in n) or n.model == null or not ("look" in n.model):
			continue
		var s := String(n.model.look.get("set_id", "-"))
		var key := "%s | %s" % [s, String(n.get("display")) if "display" in n else n.name]
		cnt[key] = int(cnt.get(key, 0)) + 1
	for k in cnt:
		print("SS %3d %s" % [cnt[k], k])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
