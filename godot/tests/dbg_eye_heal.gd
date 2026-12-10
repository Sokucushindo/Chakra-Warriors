extends Node
## 2026-12-10: göz çıkarılınca boş yuva; Iryō 10 ile normal göz yenilenir
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _btns(n: Node, out: Array) -> void:
	if n is Button and n.is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		_btns(c, out)
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.25), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pr = Game.profile
	Cheats.give_eye(2, 0, 0)
	await _w(0.5)
	Menus._eye_remove(pr, "sag_goz")
	print("EH bos yuva=", Gear.eyes_gone(pr))
	if not pr.has("mastery"):
		pr["mastery"] = {}
	pr["mastery"]["iryo"] = 10.0
	Menus._eq_slot = "sag_goz"
	Menus.ninja_menu(main, "eyes")
	await _w(1.0)
	var a = []
	_btns(get_tree().root, a)
	var hit := false
	for b in a:
		if "iyileştir" in String(b.text) or "Heal the eye" in String(b.text):
			print("EH dugme=", b.text)
			b.pressed.emit()
			hit = true
			break
	await _w(1.0)
	print("EH basildi=%s sonra bos yuva=%s" % [hit, Gear.eyes_gone(pr)])
	get_tree().quit()
