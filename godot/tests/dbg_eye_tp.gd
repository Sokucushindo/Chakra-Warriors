extends Node
## Discord 2026-12-16: Obito tarzı Mangekyō'yu sağ göze nakledince iki göz de gidiyor
var main: Node


func _dump(tag: String) -> void:
	var pr = Game.profile
	var s := "EYE %s equip sag=%s sol=%s |" % [tag, pr["equip"].get("sag_goz"), pr["equip"].get("sol_goz")]
	for g in pr["gear"]:
		if String(g["id"]).begins_with("goz_"):
			s += " [%s %s %s %s own=%s]" % [g["uid"], g["id"], g.get("origin", "-"), g.get("ms_style", "-"), g.get("own", false)]
	print(s)


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "f", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "uzun", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	while Game.player == null or not Game.player.is_inside_tree():
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(5.0).timeout
	var pr = Game.profile
	_dump("basta")
	Gear.grant(pr, "goz_mangekyo", "sag_goz")
	Gear.grant(pr, "goz_mangekyo", "sol_goz")
	for g in pr["gear"]:
		if String(g["id"]) == "goz_mangekyo":
			g["origin"] = "dogustan"
			g["ms_style"] = "kamui" if false else g.get("ms_style", "")
	var u := Gear.grant(pr, "goz_mangekyo")
	var jar = Gear.find(pr, u)
	jar["origin"] = "nakil"
	jar["ms_style"] = "obito"
	Gear.apply_look(pr)
	_dump("once")
	Eyes.transplant(pr, u, "sag_goz")
	_dump("hemen")
	await get_tree().create_timer(5.0).timeout
	_dump("5sn")
	main.save_game() if main.has_method("save_game") else null
	await get_tree().create_timer(1.0).timeout
	_dump("kayit")
	get_tree().quit()
