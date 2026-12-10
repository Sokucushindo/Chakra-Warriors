extends Node
## 2026-12-10: zihin dünyası konuşmasında "Geri dön" her pencerede var mı, dışarı çıkıyor mu; mühür bilmeyen canavarı mühürleyemez
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _btns(n: Node, out: Array) -> void:
	if n is Button and n.is_visible_in_tree():
		out.append(n)
	for c in n.get_children():
		_btns(c, out)
func _labels() -> Array:
	var a = []
	_btns(Hud, a)
	return a.map(func(b): return String(b.text))
func _press(word: String) -> bool:
	var a = []
	_btns(Hud, a)
	for b in a:
		if word in String(b.text):
			b.pressed.emit()
			return true
	return false
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	for i in 10:
		if Interiors.inst.inside == "" and not Interiors.inst.busy:
			break
		if Interiors.inst.inside != "" and not Interiors.inst.busy:
			Interiors.inst.exit()
		await _w(1.5)
	var pl = main.player
	var out0: Vector3 = pl.global_position
	TailedBeasts.make_jinchuriki("gyuki", true)
	await _w(1.0)
	print("MX guven(yenmeden)=", TailedBeasts.trust("gyuki"))
	TailedBeasts.enter_mindscape()
	await _w(3.0)
	print("MX icerde y=%.0f" % pl.global_position.y)
	Game.save_game()
	print("MX kayit pos=", Game.profile.get("pos"))
	TailedBeasts._mind_dialog()
	await _w(1.0)
	print("MX ana pencere: ", _labels())
	_press("Konuş")
	await _w(1.0)
	print("MX konus cevabi: ", _labels())
	_press("Geri dön")
	await _w(2.5)
	print("MX cikis y=%.0f mesafe=%.1f mind=%s" % [pl.global_position.y, pl.global_position.distance_to(out0), TailedBeasts.mind != null])
	TailedBeasts.beasts()["gyuki"]["unbound"] = true
	print("MX guven(yendikten sonra)=", TailedBeasts.trust("gyuki"))
	print("MX mühür biliyor mu=", LazyFx.g("BeastTransfer").can_seal_beast())
	get_tree().quit()
