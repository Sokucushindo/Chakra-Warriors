extends Node
## Derleme öncesi kıyafet pişirme (build.py çağırır, EL_PREBAKE=1): elle yapılmış her set iki cinsiyet için bir kez kurulur ve
## user://el_prebake/ altına kaydedilir; build.py bunları godot/data/el'e koyar, oyun pakette hazır bulur (oyunda kurulum donması yok).
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	var SE = load("res://scripts/actors/set_el.gd")
	var ids: Array = SE.SETS.duplicate()
	for k in load("res://scripts/core/village_wear.gd").SETS:
		ids.append(k)
	for k in SE.MAP:
		if not ids.has(k):
			ids.append(k)
	var holder := Node3D.new()
	holder.position = Vector3(0, -900, 0)
	holder.visible = false
	add_child(holder)
	var t0 := Time.get_ticks_msec()
	var n := 0
	var bad := []
	for sid in ids:
		for gd in ["m", "f"]:
			var lk: Dictionary = CharacterModel.default_look()
			lk["gender"] = gd
			lk["age"] = "adult"
			lk["set_id"] = sid
			lk["npc"] = true
			var m := CharacterModel.new()
			holder.add_child(m)
			m.setup(lk)
			var w := 0
			while not m.built and w < 200:
				await get_tree().process_frame
				w += 1
			if not FileAccess.file_exists("user://el_prebake/t2_%s_%s.res" % [sid, gd]):
				bad.append("%s_%s" % [sid, gd])
			m.queue_free()
			n += 1
			if n % 20 == 0:
				print("ELP %d/%d %.0f sn" % [n, ids.size() * 2, (Time.get_ticks_msec() - t0) / 1000.0])
				await get_tree().process_frame
	print("ELP BITTI %d kurulum, %.0f sn, eksik %d %s" % [n, (Time.get_ticks_msec() - t0) / 1000.0, bad.size(), str(bad.slice(0, 20))])
	get_tree().quit()
