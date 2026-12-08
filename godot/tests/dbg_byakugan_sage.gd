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
	e.set_meta("no_ai", true)
	e.global_position = pl.global_position + Vector3(1.2, 0, 0)
	await get_tree().physics_frame
	# arkadan yakalanma: oyuncu NPC'nin arkasında
	var to_p: Vector3 = pl.global_position - e.global_position
	e.facing = atan2(to_p.x, to_p.z)   # sırtı oyuncuya
	print("BY arkadan_yakalanir_once=%s" % str(Combat.caught(e, pl)))
	Eyes.give_enemy_eyes(e, 2, 1)
	print("BY arkadan_yakalanir_byakugan=%s" % str(Combat.caught(e, pl)))
	var c0: float = pl.chakra
	for k in 8:
		pl.hp = pl.max_hp
		Combat.hit_sphere(e, pl.global_position + Vector3.UP, 1.2, {"dmg": 1.0, "knock": 0.0, "kind": "light", "melee": true})
		await get_tree().physics_frame
	print("BY chakra %.0f -> %.0f sealed=%s" % [c0, pl.chakra, str(pl.has_status("sealed"))])
	var pj = LazyFx.g("PathJutsu").get_pinst()
	LazyFx.g("SenjutsuFXA").sennin_modo(pj, e, null)
	await _w(2.5)
	print("SG npc melee=%.2f reach=%.2f oyuncu_isaretli=%s" % [e.buff_mod("melee"), e.buff_mod("reach"), str(pl.has_status("marked"))])
	Game.delete_slot(95); Game.profile = {}
	get_tree().quit()
