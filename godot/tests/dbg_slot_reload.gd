extends Node
## 2026-12-10: özel skiller (göz / Kamui / Susanoo) kayıt-yükleme sonrası alt bardan silinmemeli
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Cheats.give_eye(3, 2, 0)
	await _w(1.0)
	var pr = Game.profile
	var specials = pr["slots"].filter(func(s): return s != "" and s != null and Data.jutsu.get(String(s), {}).has("virtual"))
	print("SR once: ", pr["slots"], " ozel=", specials)
	Game.save_game()
	for id in specials:
		Data.jutsu.erase(String(id))   # yeni açılış: çalışma anı teknikleri henüz tanımsız
	Game.load_game(95)
	print("SR sonra: ", Game.profile["slots"])
	var lost = specials.filter(func(s): return not s in Game.profile["slots"])
	print("SR kaybolan=", lost)
	get_tree().quit()
