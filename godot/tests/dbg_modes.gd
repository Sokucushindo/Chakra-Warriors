extends Node
## Modlar: sekme, B tuşu (dokun aç / basılı kapat), yuva taşıma, Kyūbi Chakra Modu, Kurama Bağ Modu, Baryon sonu (Kurama ölür), NPC mod jutsusu.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/modes_%s.jpg" % n, 0.85)
func _b(hold: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = "gates"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(0.6 if hold else 0.1)
	var ev2 := InputEventAction.new()
	ev2.action = "gates"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await _w(0.4)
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
	var M = LazyFx.g("Modes")
	var pr = Game.profile
	# yuva taşıma
	pr["learned"].append("cho_modo")
	pr["slots"][3] = "cho_modo"
	M.migrate_slots(pr)
	print("MD tasima: yuva4='%s' secili=%s" % [pr["slots"][3], pr.get("mode_sel", "")])
	Progress.learn("raiton_chakura_modo")
	print("MD ogrenme: yuvada=%s" % ("raiton_chakura_modo" in pr["slots"]))
	# Kurama kontrollü + tam güven
	TailedBeasts.make_jinchuriki("kurama", true)
	await _w(0.5)
	TailedBeasts.beasts()["kurama"]["unbound"] = true
	TailedBeasts.beasts()["kurama"]["trust"] = 100.0
	pr["learned"].append("kyubi_chakura_modo")
	pr["learned"].append("barion_modo")
	pl.max_chakra = 600.0
	if not pr.has("mastery"):
		pr["mastery"] = {}
	for k in ["ninjutsu", "senjutsu", "taijutsu", "genjutsu", "fuinjutsu"]:
		pr["mastery"][k] = 90.0
	pl.chakra = pl.max_chakra
	M.select("kyubi_chakura_modo")
	await _b(false)
	await _w(1.5)
	print("MD KCM acik=%s msg=%s action=%s buffs=%s" % [M.is_on("kyubi_chakura_modo"), Hud.msg_lbl.text, pl.combat.action, Buffs.active.keys()])
	await _shot("kcm")
	await _b(true)
	print("MD KCM basili sonra acik=%s" % M.is_on("kyubi_chakura_modo"))
	await _w(1.0)
	M.select("kurama_link")
	await _b(false)
	await _w(1.5)
	var cl = pl.combat.modes.cloak
	print("MD bag acik=%s seviye=%d renk=%s chakra=%.0f" % [M.is_on("kurama_link"), cl.level, cl.chakra_col(), pl.chakra])
	await _shot("bag")
	await _w(2.0)
	print("MD bag 2sn chakra=%.0f" % pl.chakra)
	await _b(true)
	print("MD bag kapandi seviye=%d" % cl.level)
	# Modlar sekmesi
	M.select("barion_modo")
	Menus.ninja_menu(main, "modes")
	await _w(1.0)
	await _shot("sekme")
	Hud.close_dialog()
	main.resume()
	await _w(1.0)
	# Baryon: uyarı penceresi, sonra mod; bitince Kurama ölür
	pl.chakra = pl.max_chakra
	print("MD sekme kontrol: %s" % [M.all_ids().map(func(x): return "%s=%s" % [x, M.lock_reason(x) == ""])])
	await _b(false)
	print("MD baryon uyari='%s'" % Hud.last_dialog.substr(0, 40))
	Hud.close_dialog()
	pr["baryon_ok"] = true
	pl.max_chakra = 600.0
	pl.chakra = 600.0
	await _b(false)
	print("MD baryon msg=%s chakra=%.0f" % [Hud.msg_lbl.text.substr(0, 80), pl.chakra])
	await _w(1.5)
	print("MD baryon acik=%s" % Buffs.has("barion"))
	await _w(13.0)
	print("MD baryon bitti: jin='%s' kurama=%s" % [TailedBeasts.player_jinchuriki(), TailedBeasts.beasts()["kurama"].get("state", "")])
	# NPC mod jutsusu
	var fa: Dictionary = LazyFx.g("Friends").arch({"name": "Kumo Test", "clan": "", "rank": 2, "bond": 0, "look": {"gender": "m"}, "element": "raiton"})
	fa.erase("beast")
	fa["jutsu"] = ["raiton_chakura_modo"]
	var e = Enemy.new()
	e.setup(fa)
	get_tree().current_scene.add_child(e)
	e.team = "enemy"
	e.global_position = pl.global_position + pl.face_dir() * 8.0
	e.target = pl
	print("MD NPC jutsu=%s" % [e.arch.get("jutsu")])
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	var seen := false
	for i in 60:
		await _w(0.5)
		if e.buffs.has("raiton_chakura_modo"):
			seen = true
			break
	print("MD NPC mod kullandi=%s buffs=%s" % [seen, e.buffs.keys()])
	Game.delete_slot(95); Game.profile = {}
