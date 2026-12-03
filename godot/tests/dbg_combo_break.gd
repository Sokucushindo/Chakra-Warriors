extends Node
## Kombo kırılması: aynı saldırgandan art arda 4 yakın dövüş vuruşu -> son vuruşta geri savrulma + sersemlik; oyuncu -> NPC ve NPC -> oyuncu
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(2.0)
	Hud.close_dialog()
	var pl = main.player
	pl.max_hp = 99999.0
	pl.hp = 99999.0
	var e: Enemy = Kage._ninja_of("kumo", 0, 25, "enemy")
	get_tree().current_scene.add_child(e)
	e.global_position = pl.global_position + pl.face_dir() * 1.6
	e.max_hp = 99999.0
	e.hp = 99999.0
	e.set_physics_process(false)
	e.sub_bars = 0.0   # yer değiştirme hakkı yok: kombo oturur
	await _w(1.0)
	for k in 4:
		var p0: Vector3 = e.global_position
		var hp0: float = e.hp
		var hs: Array = Combat.hit_sphere(pl, e.global_position + Vector3.UP * 1.0, 0.9, {"dmg": 5.0, "knock": 2.0, "launch": 0.0, "kind": "light", "melee": true, "hitstop": 0.04})
		await _w(0.05)
		print("CB oyuncu->NPC vurus %d: isabet=%d can=%.0f sersem=%s savrulma=%.2f m durum=%s kayit=%s" % [k + 1, hs.size(), hp0 - e.hp, str(e.has_status("stun")), e.global_position.distance_to(p0), str(e.statuses.keys()), str(Combat._combo_rec.get(e.get_instance_id()))])
		await _w(0.3)
	e.set_physics_process(true)
	await _w(1.5)
	e.statuses.erase("stun")
	e.set_physics_process(false)
	for k in 4:
		var php: float = pl.hp
		var hs2: Array = Combat.hit_sphere(e, pl.global_position + Vector3.UP * 1.0, 0.9, {"dmg": 5.0, "knock": 2.0, "launch": 0.0, "kind": "light", "melee": true, "hitstop": 0.04})
		await _w(0.05)
		print("CB NPC->oyuncu vurus %d: isabet=%d can=%.0f eylem=%s darbe_sersemi=%.2f sn hiz=%.1f" % [k + 1, hs2.size(), php - pl.hp, str(pl.combat.action), float(pl.combat.hitstun_len), pl.velocity.length()])
		await _w(0.3)
	get_tree().quit()
