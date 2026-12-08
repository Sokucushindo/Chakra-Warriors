extends Node
## Zihin dünyasında canavarın kendisiyle dövüş (BEAST env, varsayılan gyuki): gerçek yumrukla hasar hızı, canavarın oyuncuya verdiği hasar,
## chakra çeyrekleri, sonra çekişme aşamasına geçiş; güven: pelerinle öldürme / konuşma.
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/mbeast_%s.jpg" % n, 0.85)
func _ready() -> void:
	await get_tree().process_frame
	var bid := OS.get_environment("BEAST") if OS.get_environment("BEAST") != "" else "gyuki"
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
	TailedBeasts.make_jinchuriki(bid, true)
	await _w(1.0)
	# --- güven
	var t0 := TailedBeasts.trust(bid)
	var cl = pl.combat.modes.cloak
	cl.set_level(1)
	await _w(0.3)
	for i in 5:
		TailedBeasts.on_kill(null)
	var t1 := TailedBeasts.trust(bid)
	pl.hp = pl.max_hp * 0.2
	TailedBeasts.on_kill(null)
	var t2 := TailedBeasts.trust(bid)
	cl.set_level(0)
	pl.hp = pl.max_hp
	TailedBeasts.lived_trust("talk", 1.0, bid)
	print("MBT guven baslangic=%.1f 5 pelerin oldurme=%.1f olumden donus=%.1f konusma=%.1f" % [t0, t1, t2, TailedBeasts.trust(bid)])
	await _w(1.0)
	# --- zihin dünyası: canavar
	TailedBeasts.enter_mindscape()
	await _w(3.0)
	var MB = load("res://scripts/world/mind_battle.gd")
	var mb = MB.new()
	TailedBeasts.mind.add_child(mb)
	mb.start(bid, TailedBeasts.mind)
	await _w(1.5)
	var b = mb.beast
	print("MBT asama=%d canavar=%s can=%.0f oyuncu can=%.0f" % [mb.stage, b.display_name if b else "-", b.hp if b else -1, pl.hp])
	await _shot("baslangic")
	var g: Vector3 = TailedBeasts.mind.global_position
	pl.hp = pl.max_hp
	if OS.get_environment("TANK") == "1":
		set_meta("tank", true)
	var taken := 0.0
	var last: float = pl.hp
	# parmaklıklara yürü ve vur
	var el := 0.0
	var bhp0: float = b.hp
	var shot2 := false
	while el < 90.0 and is_instance_valid(b) and not b.dead and not mb._ending:
		var to: Vector3 = b.global_position - pl.global_position
		to.y = 0.0
		if to.length() > b.height * 0.1 + 2.0:
			pl.facing = atan2(-to.x, -to.z)
			pl.global_position += to.normalized() * 1.2
		else:
			pl.facing = atan2(-to.x, -to.z)
			var ev := InputEventAction.new()
			ev.action = "attack"
			ev.pressed = true
			Input.parse_input_event(ev)
			await _w(0.05)
			var ev2 := InputEventAction.new()
			ev2.action = "attack"
			ev2.pressed = false
			Input.parse_input_event(ev2)
		await _w(0.1)
		el += 0.15
		if has_meta("tank"):
			pl.hp = pl.max_hp
		if pl.hp < last:
			taken += last - pl.hp
		last = pl.hp
		if int(el / 0.15) % 40 == 0:
			var hh = Combat.hit_sphere(pl, pl.global_position + Vector3.UP * 1.1 + pl.face_dir() * 1.0, 0.9, {"dmg": 1.0})
			print("MBT dogrudan vurus=%d hostile=%s ht=%s act=%s" % [hh.size(), Combat.hostile(pl, b), b.hit_test(pl.global_position + Vector3.UP * 1.1 + pl.face_dir(), 0.9), str(pl.combat.get("action"))])
			print("MBT t=%.0f lp=%s ui=%s lock=%.2f bhp=%.0f php=%.0f atk=%s" % [el, str(pl.global_position - b.global_position), Game.ui_open, pl.input_locked, b.hp, pl.hp, str(pl.combat.get("attacking"))])
		if not shot2 and el > 8.0:
			shot2 = true
			await _shot("dovus")
	var real_hp: float = pl.max_hp
	print("MBT sure=%.1f kayip=%s" % [el, mb._ending and mb.stage == 3])
	print("MBT 30sn: canavara hasar=%.0f/%.0f (%.1f/sn), cekilen ceyrek=%d, oyuncunun aldigi=%.0f (gercek canin %.1f kati, %.1f/sn)" % [bhp0 - (b.hp if is_instance_valid(b) else 0.0), bhp0, (bhp0 - (b.hp if is_instance_valid(b) else 0.0)) / maxf(el, 0.1), b.pulled if is_instance_valid(b) else 4, taken, taken / real_hp, taken / maxf(el, 0.1)])
	if is_instance_valid(b) and not b.dead:
		b.take_hit({"dmg": b.hp + 1.0})
	await _w(1.0)
	print("MBT sonra asama=%d direnc=%.0f" % [mb.stage, mb.resist])
	await _shot("cekisme")
	for k in 4:
		for f in 30:
			mb.resist = 2.0
			mb.wave_t = 99.0
			await _w(0.05)
		var bv := "-"
		if is_instance_valid(b):
			var vis := true
			var n: Node = b
			while n != null:
				if n is Node3D and not n.visible:
					vis = false
				n = n.get_parent()
			bv = "gecerli gorunur=%s konum=%s oyuncu=%s rig=%s rig_gorunur=%s olcek=%s" % [str(vis), str(b.global_position), str(pl.global_position), str(b.rig != null), str(b.rig.visible if b.rig else false), str(b.rig.scale if b.rig else Vector3.ZERO)]
		print("MBT cekisme %d asama=%d canavar=%s" % [k, mb.stage, bv])
		await _shot("cekisme_%d" % k)
	if not mb._ending:
		mb._win()
	await _w(5.0)
	print("MBT bitti bound=%s zihin=%s" % [TailedBeasts.bound(bid), TailedBeasts.mind != null])
	Game.delete_slot(95); Game.profile = {}
