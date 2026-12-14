extends Node
## Discord 2026-12-14: bir göz Itachi bir göz Shisui -> iki yuvada ayrı teknik + iki tarzın jutsuları; MS üstüne MS nakli -> Ebedi, iki tarz
var main: Node


func _rep(tag: String) -> void:
	var pr = Game.profile
	var s := ""
	for side in ["sag", "sol"]:
		var g = Gear.equipped(pr, side + "_goz")
		s += "%s=%s/%s/%s tek=%s  " % [side, String(g.get("id", "-")), String(g.get("ms_style", "-")), String(g.get("ms_style_own", "-")), Eyes.eye_skill_label(pr, side, 4 if String(g.get("id", "")) == "goz_mangekyo" else 5)]
	print("MIX %s: %s tarzlar=%s" % [tag, s, str(Eyes.ms_styles(pr))])


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	var keys = Cheats.ms_style_keys()
	Cheats.give_eye(3, 0, keys.find("shisui"))
	Cheats.give_eye(3, 1, keys.find("itachi"))
	await get_tree().create_timer(0.5).timeout
	_rep("shisui+itachi")
	# nakil: sağdaki (kendi) Shisui gözünün üstüne Sasuke'nin Mangekyō'su -> Ebedi
	var it = Gear.grant(Game.profile, "goz_mangekyo", "", null, null, {"lvl": 3, "origin": "nakil", "ms_style": "sasuke"})
	var uid := -1
	for g in Game.profile["gear"]:
		if String(g.get("ms_style", "")) == "sasuke":
			uid = int(g["uid"])
	Eyes.transplant(Game.profile, uid, "sag_goz")
	await get_tree().create_timer(0.5).timeout
	_rep("nakil sasuke->sag")
	get_tree().quit()
