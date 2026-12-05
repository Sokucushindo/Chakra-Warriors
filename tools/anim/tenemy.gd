extends Node
## Gerçek akış: oyuncu temel komboyu saldırı tuşuyla rakibe vurur (rakip saldırmaz). Gerçek zaman kare kaydı + isabet günlüğü.
## Ortam: TAG, ENEMY=1 düşmanın kendi kombosu (oyuncuya vurur)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	Combat.storm = true
	load("res://scripts/combat/storm_moves.gd").use_old = OS.get_environment("OLD") != ""
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.25, 0.18, 0.12), "top": Color(0.9, 0.45, 0.12),
		"bottom": Color(0.15, 0.17, 0.2), "skin": Color(0.95, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9), "age": "adult"}
	main._start_new_game()
	Hud.show_game_hud(false)
	var pl = main.player
	await get_tree().create_timer(3.0).timeout
	Hud.close_dialog()
	WorldDay.auto = false
	Game.settings["grass"] = 0
	await get_tree().create_timer(4.0).timeout
	if Interiors.inst.inside != "":
		Interiors.inst.exit()
		await get_tree().create_timer(3.0).timeout
	var avg = 100.0 * pow(60.0 / 100.0, 1.0 / 0.7)
	Game.profile["mastery"] = {}
	for k in Mastery.KEYS:
		Game.profile["mastery"][k] = avg
	Mastery.refresh_level(Game.profile)
	pl.max_hp = Stats.max_hp(Game.profile)
	pl.hp = pl.max_hp
	var c = ChuninExam.stadium_pos("konoha")
	c.y = Game.ground_height(c.x, c.z) + 0.3
	pl.global_position = c + Vector3(0, 0, 1.2)
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	await get_tree().create_timer(1.0).timeout
	var cands = WorldPeople.all().values().filter(func(q): return WorldPeople.alive(q) and int(q["rank"]) >= 1 and String(q.get("clan", "")) == "")
	var wp: Dictionary = (cands[0] as Dictionary).duplicate(true)
	wp["level"] = 60
	WorldPeople._learn(wp)
	var a = WorldPeople.arch_of(wp)
	a.erase("world_person")
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = c + Vector3(0, 0, -1.0)
	e.home = e.global_position
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 40.0
	cam.current = true
	var tag = OS.get_environment("TAG") if OS.get_environment("TAG") != "" else "p"
	e.hp = e.max_hp * 20.0
	e.max_hp = e.hp
	e.blind_t = 30.0
	e.dodge_cd = 30.0
	e.sub_bars = 0.0
	e.guard_bar = 0.0
	e.skill = 0.3
	e.facing = PI
	pl.combat.lock_target = e
	await get_tree().create_timer(1.0).timeout
	pl.global_position = Vector3(c.x, c.y, c.z + 0.9)
	e.global_position = Vector3(c.x, Game.ground_height(c.x, c.z - 0.9) + 0.1, c.z - 0.9)
	pl.velocity = Vector3.ZERO
	cam.global_position = (pl.global_position + e.global_position) * 0.5 + Vector3.UP * 1.25 + Vector3.RIGHT * 4.4
	cam.look_at((pl.global_position + e.global_position) * 0.5 + Vector3.UP * 0.95)
	await get_tree().create_timer(0.3).timeout
	print("TE bas mesafe %.2f" % pl.global_position.distance_to(e.global_position))
	pl.max_hp = 1e7
	pl.hp = 1e7
	e.blind_t = 0.0
	e.dodge_cd = 0.0
	e.skill = 0.5
	var t := 0.0
	var last_ks = null
	var hp0: float = pl.hp
	var swings := 0
	var lands := 0
	var was_sw := false
	while t < 25.0:
		await get_tree().create_timer(0.02).timeout
		t += 0.02
		pl.hp = maxf(pl.hp, 1e6)
		if OS.get_environment("EWID") != "":
			e._kid_c = OS.get_environment("EWID"); e._kid_t = Game.now() + 10.0; e._kid_storm = Combat.storm
		if int(t * 50) % 25 == 0:
			print("TD t=%.1f durum %s d %.2f atk_cd %.2f" % [t, e.state, Vector2(e.global_position.x - pl.global_position.x, e.global_position.z - pl.global_position.z).length(), e.attack_cd])
		pl.combat.invuln = 0.0
		var ks = e.key_step.get("ks", null) if e.key_step is Dictionary else null
		var sw: bool = e.has_meta("swung") and bool(e.get_meta("swung"))
		if ks != null and sw and not was_sw and ks.has("eff"):
			swings += 1
			var cp = Combat.contact_pt(e.model, ks)
			var ax0 = Vector3(pl.global_position.x, clampf(cp.y, pl.global_position.y + pl.radius, pl.global_position.y + 1.8 - pl.radius), pl.global_position.z)
			await get_tree().process_frame
			var hit: bool = pl.hp < hp0 - 0.01
			if hit:
				lands += 1
			print("TE t=%.2f %s uzuv %s govdeye %.0f cm isabet=%s gap %.2f" % [t, ks.get("src", "").get_file().left(18), ks["eff"], (cp.distance_to(ax0) - pl.radius) * 100.0, str(hit), pl.global_position.distance_to(e.global_position) - pl.radius - e.radius])
		was_sw = sw
		hp0 = pl.hp
		var mid: Vector3 = (pl.global_position + e.global_position) * 0.5 + Vector3.UP * 0.95
		cam.global_position = mid + Vector3.RIGHT * 4.4 + Vector3.UP * 0.3
		cam.look_at(mid)
	print("TE bitti vurus %d isabet %d" % [swings, lands])
	get_tree().quit()
