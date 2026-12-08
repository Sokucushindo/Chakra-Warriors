extends Node
## Rikudō güçlendirme (2026-12-08): uçuş (havada Space), düşmanlık algısı (marked), toplar sırtta modelle döner, Altı Yol teknik kilidi
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("../_tmp/rp_%s.jpg" % n, 0.85)
func _key(act: String) -> void:
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	Input.parse_input_event(ev)
	await _w(0.05)
	var ev2 := InputEventAction.new()
	ev2.action = act
	ev2.pressed = false
	Input.parse_input_event(ev2)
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
	var fl := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 2, 400)
	cs.shape = bx
	fl.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	fl.add_child(mi)
	get_tree().current_scene.add_child(fl)
	fl.global_position = pl.global_position + Vector3(0, 400, 0)
	pl.respawn(fl.global_position + Vector3(0, 1.5, 0))
	await _w(1.0)
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	var e = Enemy.new()
	e.setup(a)
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + Vector3(30, 0.5, 0)
	e.set_meta("eyes", {"kind": 1, "lvl": 3})
	e.set_meta("no_ai", true)
	Cheats.set_power(60)
	for epw in [0.5, 1.0, 2.0]:
		e.level = int(epw * float(Combat.power_of(pl)))
		var pw := int(Combat.power_of(pl))
		print("SH sans=%.2f caught=%s eyes=%s" % [Eyes.read_chance(1, 3, e, pl), str(Combat.caught(e, pl)), str(e.get_meta("eyes"))])
		await _w(0.3)
		var reads := 0
		var counters := 0
		for k in 200:
			e.hp = e.max_hp
			e.dead = false
			e.state = "chase"
			for st in ["stun", "bind", "fear"]:
				e.statuses.erase(st) if e.get("statuses") is Dictionary else null
			var to_p: Vector3 = pl.global_position - e.global_position
			e.facing = atan2(-to_p.x, -to_p.z)
			pl.hp = pl.max_hp
			e.sub_inv = 0.0
			e.global_position = pl.global_position + Vector3(1.5, 0, 0)
			await get_tree().physics_frame
			var h0: float = e.hp
			var p0: float = pl.hp
			e.take_hit({"dmg": 5.0, "knock": 0.0, "kind": "light", "dir": Vector3.RIGHT, "element": "", "attacker": pl, "melee": true})
			if e.hp >= h0:
				reads += 1
			if pl.hp < p0:
				counters += 1
		print("SH guc_oyuncu=%d guc_npc=%.0f okuma=%d/200 karsi=%d" % [pw, Combat.power_of(e), reads, counters])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
