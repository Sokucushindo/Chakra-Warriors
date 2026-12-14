extends Node
## Discord hauw: kendi Mangekyō'su (Shisui) + üstüne Itachi'nin Mangekyō'su nakil → "iki göz Ebedi" diyor, Susanoo 3'te
var main: Node
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.15, 0.3, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	await main._start_new_game()
	await get_tree().create_timer(2.0).timeout
	var pr = Game.profile
	var G = LazyFx.g("Gear")
	var S = load("res://scripts/combat/susanoo.gd")
	var show = func(tag: String):
		var out := []
		for sl in ["sag_goz", "sol_goz"]:
			var g = G.equipped(pr, sl)
			out.append("%s=%s [%s] tarz=%s/%s desen=%s" % [sl, str(g.get("id", "-")), EyeSurgery.eye_label(g) if not g.is_empty() else "-", str(g.get("ms_style", "")), str(g.get("ms_style_own", "")), str((g.get("design", {}) as Dictionary).get("style", "-")) if g.get("design") is Dictionary else "-"])
		var lk: Dictionary = pr.get("look", {})
		print("SP %s | %s | look_r=%s look_l=%s | susanoo max=%d" % [tag, " | ".join(out), str(lk.get("eye_r", {}).get("kind", "-") if lk.get("eye_r") is Dictionary else "-"), str(lk.get("eye_l", {}).get("kind", "-") if lk.get("eye_l") is Dictionary else "-"), S.max_tier(pr)])
	# kendi Mangekyō'su iki gözde, Shisui tarzı (hile menüsündeki tarz sırası)
	var sk: Array = Cheats.ms_style_keys()
	Cheats.give_eye(3, 2, sk.find("shisui"))
	S.config(pr)["mastery"] = 5169.0
	show.call("1 kendi MS iki goz")
	# Itachi'nin gözleri kavanozda (öldürüp alınan çift)
	var u1 = G.grant(pr, "goz_mangekyo", "", null, null, {"lvl": 3, "origin": "nakil", "ms_style": "itachi"})
	var u2 = G.grant(pr, "goz_mangekyo", "", null, null, {"lvl": 3, "origin": "nakil", "ms_style": "itachi"})
	Eyes.transplant(pr, u1, "sag_goz")
	show.call("2 Itachi sag goze")
	# oyuncunun çıkan kendi gözünü (kavanoz) geri takması / ikinci Itachi'yi sola
	Eyes.transplant(pr, u2, "sol_goz")
	show.call("3 Itachi sol goze")
	# desen: düz Mangekyō'ya 'Ebedi Sasuke' deseni (görünüşte Ebedi)
	Cheats.give_eye(3, 1, sk.find("shisui"))
	var gl = G.equipped(pr, "sol_goz")
	gl["design"] = {"style": 24}
	show.call("4 sol goz duz MS + Ebedi Sasuke deseni")
	get_tree().quit()
