extends Node
## Ayakta ölüm: düşmanı farklı anlarda öldür (kombo ortası, mühür, şarj, kaçış, havada, sersem) -> 2.5 sn sonra klip / poz / görüntü
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	Hud.close_dialog()
	Hud.show_game_hud(false)
	var pl = main.player
	Cheats.set_on("god", true)
	var at = Missions.open_ground(pl.global_position + Vector3(0, 0, 200.0), 40.0)
	pl.respawn(at)
	await _w(1.0)
	var cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 45
	var cases = ["swing", "swing_weapon", "cast", "charge", "dodge", "air", "hitstun", "run", "keyed"]
	var i := 0
	for cs in cases:
		var a: Dictionary = Enemy.archetype("rogue", i)
		a["respawn"] = false
		if cs in ["swing_weapon", "keyed"]:
			a["look"] = (a.get("look", {}) as Dictionary).duplicate()
			a["look"]["weapon_r"] = "katana" if cs == "swing_weapon" else "kusanagi"
		var e := Enemy.new()
		e.setup(a)
		get_tree().current_scene.add_child(e)
		var p: Vector3 = at + Vector3(-12 + i * 3.0, 0, -8)
		p.y = Game.ground_height(p.x, p.z) + 0.2
		e.global_position = p
		e.home = p
		e.target = pl
		await _w(1.2)
		match cs:
			"swing", "swing_weapon", "keyed":
				e.state = "chase"
				e.global_position = pl.global_position + Vector3(0, 0, -1.6) + Vector3(i * 0.01, 0, 0)
				e.attack_cd = 0.0
				for t in 40:
					await get_tree().process_frame
					if e.state == "attack":
						break
				await _w(0.15)
			"cast":
				if not (e.arch.get("jutsu", []) as Array).is_empty():
					e.jgap = 0.0
				e.state = "chase"
				for t in 120:
					await get_tree().process_frame
					if e.state == "cast":
						break
				await _w(0.2)
			"charge":
				e._charge_begin()
				await _w(0.4)
			"dodge":
				e._dodge(pl, true)
				await _w(0.08)
			"air":
				e.velocity = Vector3.UP * 12.0
				await _w(0.25)
			"hitstun":
				e.stagger(1.0)
				await _w(0.1)
			"run":
				e.state = "chase"
				e.global_position = pl.global_position + Vector3(0, 0, -14)
				await _w(0.6)
		var st0: String = e.state
		e.take_hit({"dmg": 999999.0, "attacker": pl, "kind": "heavy", "sure": true})
		if not e.dead:
			e.hp = 0.0
			e.die({"attacker": pl})
		var p_die: Vector3 = e.global_position
		await _w(2.5)
		if not is_instance_valid(e):
			print("SD %s: dugum silindi" % cs)
			i += 1
			continue
		var m = e.model
		var ow := []
		for pk in m.overlay.weights:
			if float(m.overlay.weights[pk]) > 0.01:
				ow.append("%s=%.2f" % [pk, float(m.overlay.weights[pk])])
		var hb: int = m.skel.find_bone("Hips")
		var hipy: float = (m.skel.global_transform * m.skel.get_bone_global_pose(hb)).origin.y - e.global_position.y
		print("SD %s (oncesi %s): klip=%s anim=%s oynuyor=%s konum=%.2f kalca_yuk=%.2f key_t=%.2f overlay=%s" % [cs, st0, m.current, m.anim.current_animation, m.anim.is_playing(), m.anim.current_animation_position, hipy, m.overlay.key_t, str(ow)])
		cam.global_position = e.global_position + Vector3(3.0, 1.4, 3.0)
		cam.look_at(e.global_position + Vector3.UP * 0.8)
		cam.current = true
		await _w(0.1)
		await main.shot("sd_%s" % cs)
		pl.cam.make_current()
		i += 1
	get_tree().quit()
