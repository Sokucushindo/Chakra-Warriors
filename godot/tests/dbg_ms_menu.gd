extends Node
## Gözler ekranı: Mangekyō desen katmanı seçicisi (◀ Katman ▶, Kip) çalışıyor mu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _btns(n: Node, txt: String) -> Array:
	var out := []
	for c in n.find_children("*", "BaseButton", true, false):
		if c.is_visible_in_tree() and String(c.get("text")).strip_edges() == txt:
			out.append(c)
	return out
func _lbl(n: Node, prefix: String) -> String:
	for c in n.find_children("*", "Label", true, false):
		if c.is_visible_in_tree() and String(c.text).begins_with(prefix):
			return c.text
	return "?"
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "uchiha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "village": "konoha"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pr = Game.profile
	Gear.grant(pr, "goz_mangekyo", "sag_goz", null, null, {"lvl": 3, "origin": "dogustan"})
	Gear.grant(pr, "goz_mangekyo", "sol_goz", null, null, {"lvl": 3, "origin": "dogustan"})
	Menus._eq_slot = "sag_goz"
	Menus.ninja_menu(main, "eyes")
	await _w(1.0)
	await main.shot("msm_0")
	# katman ▶ : ilk ◀▶ çifti katman seçicisi
	var nx = _btns(get_tree().root, "▶")
	print("MSM ok sayisi=", nx.size())
	nx[0].pressed.emit()
	await _w(0.6)
	nx = _btns(get_tree().root, "▶")
	print("MSM katman etiketi var=", _lbl(get_tree().root, "Katman") , " / ", _lbl(get_tree().root, "Layer"))
	nx[1].pressed.emit()   # kip: Siyah çizim
	await _w(0.3)
	var d = Eyes.design_for(pr, "sag_goz")
	print("MSM layers=", d.get("layers"))
	await main.shot("msm_1")
	print("bitti")
	get_tree().quit()
