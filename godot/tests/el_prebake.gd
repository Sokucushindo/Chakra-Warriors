extends Node
## Derleme öncesi kıyafet pişirme (build.py çağırır, EL_PREBAKE=1): elle yapılmış her set iki cinsiyet için bir kez kurulur ve
## user://el_prebake/ altına kaydedilir; build.py bunları godot/data/el'e koyar, oyun pakette hazır bulur (oyunda kurulum donması yok).
## Yeni model saç + kıyafetleri de burada pişer (user://pb_prebake -> data/pbhair).
## 2026-12-12: tek açılışta 1300 kurulum belleği 10 GB'a çıkarıp derlemeyi öldürüyordu -> parça parça: her açılış CHUNK kurulum
## yapar, kaldığı yeri progress.txt'ye yazar, kapanır; build.py done.txt çıkana kadar yeniden açar.
var main: Node
const CHUNK := 200
const DIR := "user://el_prebake"


func _ready() -> void:
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(DIR)
	var SE = load("res://scripts/actors/set_el.gd")
	var ids: Array = SE.SETS.duplicate()
	for k in load("res://scripts/core/village_wear.gd").SETS:
		ids.append(k)
	for k in SE.MAP:
		if not ids.has(k):
			ids.append(k)
	var jobs: Array = []
	for sid in (ids if OS.get_environment("EL_HAIRONLY") == "" else []):   # EL_HAIRONLY=1: yalnız saçlar (kıyafet kodu değişmediyse)
		for gd in ["m", "f"]:
			jobs.append(["set", String(sid), gd])
	for gd in ["m", "f"]:
		for hs in load("res://scripts/actors/anime_hair.gd").STYLES:   # NPC'ler kütüphanedeki bütün saçları kullanır (yalnız seçilebilenler değil)
			jobs.append(["hair", String(hs), gd])
	var start := 0
	if FileAccess.file_exists(DIR + "/progress.txt"):
		start = int(FileAccess.get_file_as_string(DIR + "/progress.txt"))
	var holder := Node3D.new()
	holder.position = Vector3(0, -900, 0)
	holder.visible = false
	add_child(holder)
	var PB = load("res://scripts/actors/proto_body.gd")
	var t0 := Time.get_ticks_msec()
	var end := mini(start + CHUNK, jobs.size())
	for i in range(start, end):
		var jb: Array = jobs[i]
		var lk: Dictionary = CharacterModel.default_look()
		lk["gender"] = jb[2]
		lk["age"] = "adult"
		lk["npc"] = true
		if jb[0] == "set":
			lk["set_id"] = jb[1]
		else:
			PB.hair_override = jb[1]
			lk["set_id"] = "set_genin"
		var m := CharacterModel.new()
		holder.add_child(m)
		m.setup(lk)
		var w := 0
		while not (m.built and m.has_meta("proto_body")) and w < 200:
			await get_tree().process_frame
			w += 1
		PB.hair_override = ""
		m.queue_free()
		_trim()
		if (i + 1) % 20 == 0:
			print("ELP %d/%d %.0f sn" % [i + 1, jobs.size(), (Time.get_ticks_msec() - t0) / 1000.0])
			await get_tree().process_frame
	var f := FileAccess.open(DIR + "/progress.txt", FileAccess.WRITE)
	f.store_string(str(end))
	f.close()
	if end >= jobs.size():
		var d := FileAccess.open(DIR + "/done.txt", FileAccess.WRITE)
		d.store_string("ok")
		d.close()
	print("ELP parça %d-%d / %d, %.0f sn" % [start, end, jobs.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	get_tree().quit()


## Pişirilen her şey diske yazıldı: bellekteki kopyaları bırak
func _trim() -> void:
	load("res://scripts/actors/set_el.gd")._cache.clear()
	var PB = load("res://scripts/actors/proto_body.gd")
	for k in PB._cache.keys():
		if String(k).split("|").size() > 5:   # beden kayıtları kalır (cins başına bir tane), saç kayıtları gider
			PB._cache.erase(k)
	CharacterModel._hair_cache.clear()
	CharacterModel._hair_dyn.clear()
