extends Node
## Eski kayıt: oyuncu Akatsuki üyesi, ortak yeri boş, üye seviyesinde kaçak yok -> dünya turunda ortak gelir mi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var d: Dictionary = WorldAkatsuki.D()
	# güçlü kaçakların hepsini sahneden çıkar (eski kayıttaki gibi aday yok)
	var n95 := 0
	for q in WorldPeople.all().values():
		if WorldPeople.alive(q) and WorldPeople.is_rogue(q) and int(q["level"]) >= 60:
			q["missing"] = true
			n95 += 1
	d["leader"] = "x"
	d["slots"] = ["x", "", "player", "", "", "", "", "", "", ""]
	d["me"] = {"ring": 2}
	print("AP önce: ortak=", WorldAkatsuki.partner_of("player"), " gizlenen kaçak=", n95, " üye seviyesi aday=", WorldAkatsuki._candidates(95).size())
	WorldAkatsuki._recruit()
	var pid: String = WorldAkatsuki.partner_of("player")
	var p: Dictionary = WorldPeople.get_p(pid) if pid != "" else {}
	print("AP sonra: ortak=", p.get("name", "YOK"), " güç=", p.get("level", -1), " kaçak=", WorldPeople.is_rogue(p) if not p.is_empty() else false)
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
