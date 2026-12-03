extends Node
## Kusa: meclis (Kage ofisi) girişi + oyuncu lider (rütbe 6) olunca masa menüsü, hata var mı
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Osa Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	var d = Interact.items.filter(func(it): return String(it.get("room", "")) == "kage" and String(it.get("vid", "")) == "kusa")
	print("KL meclis kapisi=%d unvan=%s pos=%s" % [d.size(), Progress.kage_title("kusa"), d.map(func(it): return it)])
	if d.is_empty():
		get_tree().quit()
		return
	pl.global_position = d[0]["pos"] + Vector3.UP * 0.3
	await _w(0.5)
	await Interiors.inst.enter(d[0])
	await _w(2.0)
	var who := []
	for n in Interiors.inst.npcs:
		if is_instance_valid(n):
			who.append([n.role, n.get("display_override")])
	print("KL ofis kisiler=", who)
	await main.shot("kl_ofis")
	Interiors.inst.exit()
	await _w(2.0)
	Game.profile["rank"] = 6
	print("KL lider=%s" % Kage.is_kage())
	await Interiors.inst.enter(d[0])
	await _w(2.0)
	var desk = Interact.items.filter(func(it): return String(it.get("kind", "")).begins_with("kage"))
	print("KL masa etkilesim=", desk.map(func(it): return it["kind"]))
	for it in desk:
		if String(it["kind"]) in ["kage_desk", "kage"]:
			Interact.activate(it) if Interact.has_method("activate") else null
	await _w(1.0)
	await main.shot("kl_masa")
	Kage._process(Kage.DAY_LEN + 1.0)
	print("KL gun gecti funds=%d gelir=%d" % [int(Kage.st()["funds"]), Kage.daily_income()])
	get_tree().quit()
