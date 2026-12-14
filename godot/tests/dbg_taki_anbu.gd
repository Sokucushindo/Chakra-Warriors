extends Node
## Discord 2026-12-14: Takigakure karargâh simgesi haritada yok
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "element": "suiton", "village": "taki", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	await main._start_new_game()
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	if Interiors.inst and Interiors.inst.inside != "":
		await Interiors.inst.exit()
	await get_tree().create_timer(15.0).timeout
	print("TA koy=%s rutbe=%d" % [Progress.home(), int(Game.profile.get("rank", 0))])
	for it in Interact.items:
		if String(it.get("room", "")) == "secret_hq":
			print("TA kapi vid=%s alias=%s pos=%s interior=%s home_of=%s" % [str(it.get("vid")), str(it.get("alias")), str(it["pos"]), str(it.get("interior", false)), str(it.get("home_of", ""))])
	for rk in [3, 4]:
		Game.profile["rank"] = rk
		var lm: Array = Interact.landmarks(main.player.global_position, 2500.0)
		var an := lm.filter(func(o): return String(o.get("glyph", "")) == Interact.glyph("anbu"))
		print("TA rutbe=%d isaret_toplam=%d anbu=%d" % [rk, lm.size(), an.size()])
	get_tree().quit()
