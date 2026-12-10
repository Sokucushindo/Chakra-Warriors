extends Node
## 2026-12-10: taşıyıcıdan çıkan canavar diz çökmüş değil öfkeli çıkar, can değerleri, mühür şartı
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 95, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.9, 0.75, 0.2), "top": Color(0.9, 0.45, 0.1), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.4, 0.9)}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	var pl = main.player
	var id := "kokuo"
	var bs = TailedBeasts.beasts()
	if TailedBeasts.spawned.has(id) and is_instance_valid(TailedBeasts.spawned[id]):
		TailedBeasts.spawned[id].queue_free()
		TailedBeasts.spawned.erase(id)
	await _w(0.5)
	bs[id]["state"] = "host"
	bs[id]["host"] = {"name": "Deneme", "village": "iwa"}
	var at = pl.global_position + Vector3(0, 0, -80)
	TailedBeasts.release_from_host(id, at)
	await _w(1.0)
	var b = TailedBeasts.spawned.get(id)
	print("BH cikan: hp=%.0f/%.0f (%.0f%%) diz=%s aggro=%s" % [b.hp, b.max_hp, b.hp / b.max_hp * 100.0, b.subdued, b.aggro])
	for k in ["shukaku", "kurama", "jubi"]:
		var t = TailedBeast.new()
		t.setup(k)
		print("BH %s max_hp=%.0f" % [k, t.max_hp])
		t.free()
	b.hp = b.max_hp * 0.2
	b.take_hit({"dmg": b.max_hp, "attacker": null})
	await _w(0.5)
	print("BH diz coktu=", b.subdued)
	TailedBeasts._seal_dialog(b)
	await _w(0.8)
	var a = []
	var st = [Hud]
	while not st.is_empty():
		var n = st.pop_back()
		if n is Button and n.is_visible_in_tree():
			a.append(String(n.text))
		st.append_array(n.get_children())
	print("BH mühür penceresi (mühür bilmeden): ", a)
	print("BH olu taşıyıcılar=", Game.profile.get("dead_hosts", []), " free_t=", bs[id].get("free_t", 0.0) > 0.0)
	Game.profile["dead_hosts"].append("Mibu Hayate")
	var bad := 0
	for i in 300:
		var nh = TailedBeasts._new_host(id, "iwa")
		if String(nh["name"]) in Game.profile["dead_hosts"]:
			bad += 1
	print("BH 300 yeni taşıyıcıda ölü ad=", bad)
	get_tree().quit()
