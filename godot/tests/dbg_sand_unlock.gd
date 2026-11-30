extends Node
## Kazekage ailesi: her soyda Jiton uyanıyor mu, kendi soyunun teknikleri açılıyor mu, kilitliler neden kilitli
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	var line := OS.get_environment("LINE") if OS.get_environment("LINE") != "" else "satetsu"
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "sabaku", "sand_line": line, "village": "suna", "element": "fuuton", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pr = Game.profile
	print("SU soy=", pr.get("sand_line"), " doğalar=", pr.get("natures", []), " elementler=", pr.get("elements"))
	for lv in [1, 20, 60]:
		pr["level"] = lv
		pr["rank"] = 3 if lv >= 20 else 1
		Progress.clan_unlocks(false)
		var mine: Array = ClanWorld.clan_jutsu_ids("sabaku", String(pr.get("sand_line", "")))
		var got: Array = mine.filter(func(j): return j in pr["learned"])
		var blocked: Array = mine.filter(func(j): return not j in pr["learned"]).map(func(j): return "%s(%s|lv%d r%d)" % [j, Progress.element_block(j), int(Data.jutsu[j].get("level", 0)), int(Data.jutsu[j].get("rank", 0))])
		print("SU Güç %d: doğalar=%s açılan %d/%d kilitli=%s" % [lv, str(pr.get("natures", [])), got.size(), mine.size(), str(blocked.slice(0, 8))])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
