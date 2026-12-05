extends Node
## NPC chakra toplama aurası bitince gövdede kalıyor mu (2026-12-05 dızo.png): toplama -> kesilme -> overlay sayısı; ikinci tur ölüm.
var main: Node
func _cnt(e) -> int:
	var n := 0
	for mi in e.model.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_overlay is ShaderMaterial and String((mi.material_overlay as ShaderMaterial).shader.resource_path).contains("chakra_aura"):
			n += 1
	return n
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 98, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.3, 0.2, 0.12), "top": Color(0.9, 0.45, 0.12), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.25, 0.45, 0.8), "age": "adult"}
	main._start_new_game()
	await get_tree().create_timer(9.0).timeout
	var pl = main.player
	for k in 2:
		var e = Enemy.new()
		var a = Enemy.archetype("rogue", 0)
		a["jutsu"] = []
		e.setup(a)
		get_tree().current_scene.add_child(e)
		e.global_position = pl.global_position + Vector3(8, 0, 0)
		e.home = e.global_position
		await get_tree().create_timer(1.5).timeout
		e.chakra = 0.0
		e.target = null
		e._charge_begin()
		await get_tree().create_timer(0.6).timeout
		var during := _cnt(e)
		var ov := {}
		for mi in e.find_children("*", "MeshInstance3D", true, false):
			var o = (mi as MeshInstance3D).material_overlay
			var key = "null" if o == null else (String(o.shader.resource_path) if o is ShaderMaterial else o.get_class())
			ov[key] = int(ov.get(key, 0)) + 1
		print("AURA ov=%s model=%s aura=%s meshes=%d" % [str(ov), str(e.model), str(e._chg_aura), (e._chg_aura.get_meta("meshes", []) as Array).size() if e._chg_aura else -1])
		if k == 0:
			e.state = "chase"
		else:
			e.die({})
		await get_tree().create_timer(1.5).timeout
		print("AURA tur=%d toplarken=%d sonra=%d" % [k, during, _cnt(e) if is_instance_valid(e) and e.model else -1])
	var e2 = Enemy.new()
	var a2 = Enemy.archetype("rogue", 0)
	a2["jutsu"] = []
	e2.setup(a2)
	get_tree().current_scene.add_child(e2)
	e2.global_position = pl.global_position + Vector3(-8, 0, 0)
	await get_tree().create_timer(1.5).timeout
	e2.state = "cast"
	e2.state_t = 0.0
	e2.cast_release = 99.0
	e2.model.overlay.set_pose("seal", 1.0)
	await get_tree().create_timer(0.5).timeout
	var w1 = float(e2.model.overlay.weights.get("seal", 0.0))
	e2.state = "hitstun"
	e2.hitstun_len = 0.3
	await get_tree().create_timer(1.0).timeout
	print("SEAL muhurde=%.2f darbeden_sonra=%.2f durum=%s" % [w1, float(e2.model.overlay.weights.get("seal", 0.0)), e2.state])
	e2.state = "cast"
	e2.state_t = 0.0
	e2.cast_release = 99.0
	e2.model.overlay.set_pose("seal", 1.0)
	await get_tree().create_timer(0.5).timeout
	e2.die({})
	await get_tree().create_timer(1.0).timeout
	print("SEAL olum_sonra=%.2f" % float(e2.model.overlay.weights.get("seal", 0.0)) if is_instance_valid(e2) and e2.model else "SEAL ceset yok")
	get_tree().quit()
