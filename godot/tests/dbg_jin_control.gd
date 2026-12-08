extends Node
## Tam kontrollü jinchūriki: dost jinchūriki tam dönüşümde oyuncunun tarafında kalır, düşmana saldırır, düşman bitince insan hâline döner.
## Kontrolsüz olan eskisi gibi düşman canavar olur.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _jin(ctrl: bool, pl: Node) -> Enemy:
	var b: Dictionary = TailedBeasts.beasts().get("kurama", {})
	b["state"] = "host"
	b["host"] = {"name": "Kon Test", "village": "konoha", "gender": "m", "level": 120, "control": ctrl}
	TailedBeasts.beasts()["kurama"] = b
	var F = LazyFx.g("Friends")
	var a: Dictionary = F.arch({"name": "Kon Test", "jin_name": "Kon Test", "beast": "kurama", "clan": "", "rank": 2, "bond": 20, "look": {"gender": "m"}, "element": "fuuton"})
	a["beast"] = "kurama"
	a["name"] = "Kon Test"
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.team = pl.team
	e.global_position = pl.global_position + pl.face_dir() * 10.0
	return e
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await _w(2.0)
	var pl = main.player
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	for ctrl in [true, false]:
		var e := _jin(ctrl, pl)
		var foe = Enemy.new()
		var fa: Dictionary = LazyFx.g("Friends").arch({"name": "Haydut Test", "clan": "", "rank": 1, "bond": 0, "look": {"gender": "m"}, "element": "doton"})
		fa.erase("beast")
		foe.setup(fa)
		get_tree().current_scene.add_child(foe)
		foe.team = "enemy"
		foe.global_position = e.global_position + pl.face_dir() * 14.0
		await _w(1.0)
		LazyFx.g("EnemyJin").set_level(e, 6)
		await _w(4.0)
		var bf = e.get_meta("jin_form", null)
		print("JC ctrl=%s form=%s beast_team=%s jin_team=%s oyuncuya_dusman=%s hedef=%s" % [ctrl, bf != null, bf.team if bf else "-", e.team, Combat.hostile(bf, pl) if bf else "-", (bf._foe().name if bf and bf._foe() else "-")])
		foe.hp = 0.0
		foe.die({})
		if is_instance_valid(foe):
			foe.queue_free()
		await _w(12.0)
		print("JC ctrl=%s 12sn sonra form=%s jin_gorunur=%s bitkin=%s" % [ctrl, is_instance_valid(bf) and e.has_meta("jin_form"), e.visible, e.get_meta("jin_spent", false)])
		if is_instance_valid(bf):
			bf.queue_free()
		e.queue_free()
		await _w(1.0)
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
