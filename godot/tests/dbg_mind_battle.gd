extends Node
## Jinchūriki: kontrolsüzken can düşünce pelerin kendiliğinden açılır + fısıltı; zihin dünyasında iç savaş (nefretin + chakra çekişmesi)
## kazanılınca tam kontrol (unbound) ve Kyūbi Chakra Modu öğrenilir.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/mind_%s.jpg" % n, 0.85)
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
	Game.profile["level"] = 60
	TailedBeasts.make_jinchuriki("kurama", true)
	await _w(1.0)
	var cl = pl.combat.modes.cloak
	print("MB jin=%s bound=%s" % [TailedBeasts.player_jinchuriki(), TailedBeasts.bound()])
	# --- kontrolsüz: savaşta can düşünce pelerin
	var foe = Enemy.new()
	var fa: Dictionary = LazyFx.g("Friends").arch({"name": "Haydut Test", "clan": "", "rank": 1, "bond": 0, "look": {"gender": "m"}, "element": "doton"})
	fa.erase("beast")
	foe.setup(fa)
	get_tree().current_scene.add_child(foe)
	foe.team = "enemy"
	foe.global_position = pl.global_position + pl.face_dir() * 18.0
	foe.power = 0.0
	await _w(1.0)
	for r in [0.7, 0.5, 0.38, 0.2]:
		pl.hp = pl.max_hp * r
		await _w(1.2)
		print("MB can=%.2f pelerin=%d sizinti=%d" % [r, cl.level, cl.leak_lvl])
	await _shot("sizinti")
	cl.held = 0.5   # kapatmayı dene (basılı X)
	await _w(0.2)
	print("MB kapatma denemesi sonrası pelerin=%d" % cl.level)
	cl.whisper_t = 0.0
	await _w(0.3)
	print("MB fisilti='%s'" % Hud.msg_lbl.text)
	foe.queue_free()
	pl.hp = pl.max_hp
	await _w(1.5)
	cl.set_level(0)
	await _w(0.5)
	# --- zihin dünyası
	TailedBeasts.enter_mindscape()
	await _w(3.0)
	var MB = load("res://scripts/world/mind_battle.gd")
	var mb = MB.new()
	TailedBeasts.mind.add_child(mb)
	mb.start("kurama", TailedBeasts.mind)
	pl.max_hp = 5000.0
	pl.hp = 5000.0
	await _w(2.0)
	var d = mb.dark
	print("MB asama=%d nefret=%s ad=%s can=%.0f mesafe=%.1f" % [mb.stage, is_instance_valid(d), d.display_name if d else "-", d.hp if d else -1, d.global_position.distance_to(pl.global_position) if d else -1])
	var hp0: float = pl.hp
	await _w(5.0)
	await _shot("nefret")
	print("MB 5sn: oyuncu canı %.0f -> %.0f, nefret mesafe=%.1f" % [hp0, pl.hp, d.global_position.distance_to(pl.global_position) if is_instance_valid(d) else -1])
	if is_instance_valid(d):
		d.hp = d.max_hp * 0.03
	await _w(1.0)
	print("MB asama=%d direnc=%.0f" % [mb.stage, mb.resist])
	# çekişme: saniyede ~7 tık, dalgada sağ tık
	var shot_done := false
	var el := 0.0
	while mb.stage == 2 and not mb._ending and el < 60.0:
		Input.action_press("attack")
		await _w(0.07)
		Input.action_release("attack")
		if mb.wave_win >= 0.0 and mb.wave_win < 0.6:
			Input.action_press("guard")
			await _w(0.07)
			Input.action_release("guard")
		await _w(0.07)
		el += 0.21
		if not shot_done and el > 6.0:
			shot_done = true
			await _shot("cekisme")
			print("MB 6sn direnc=%.0f" % mb.resist)
	print("MB bitti: ending=%s direnc=%.0f bound=%s kcm=%s" % [mb._ending, mb.resist, TailedBeasts.bound("kurama"), "kyubi_chakura_modo" in Game.profile.get("learned", [])])
	await _w(5.0)
	print("MB cikis: zihin=%s y=%.0f" % [TailedBeasts.mind != null, pl.global_position.y])
	Game.delete_slot(95); Game.profile = {}
