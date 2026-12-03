extends Node
## Çift Rinnegan (yetim) Susanoo açmamalı; Ebedi Mangekyō'dan Rinnegan'a geçen açmalı. Teknik listesinde Susanoo olmamalı.
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var pl = main.player
	WorldAkatsuki._ensure_heir()
	var heir: Dictionary = WorldPeople.get_p(String(Game.profile.get("aka_heir", "")))
	heir["clan"] = "uchiha"   # en kötü durum: Uchiha klanlı yetim (klan teknikleri Susanoo içerir)
	heir["level"] = 180
	Aging.set_years(heir, 20.0)
	LazyFx.g("WorldAmbition").make_amb(heir) if LazyFx.g("WorldAmbition").has_method("make_amb") else null
	WorldPeople._learn(heir)
	print("RS yetim teknikleri=", heir["jutsu"])
	# Ebedi Mangekyō -> Rinnegan karşılaştırma kişisi
	var m: Dictionary = WorldPeople.new_person("konoha", 3)
	m["clan"] = "uchiha"
	m["level"] = 180
	m["eye"] = [5, 3]
	WorldPeople._learn(m)
	m["eye"] = [6, 3]
	m["ems_line"] = true
	WorldPeople._learn(m)
	print("RS ems_rinne teknikleri=", m["jutsu"])
	for q in [[heir, "yetim"], [m, "ems"]]:
		var p: Dictionary = q[0]
		p["amb"] = {"t": Aging.clock(), "ctrl": [], "want": ""}
		var at: Vector3 = pl.global_position + pl.face_dir() * 12.0
		p.erase("missing")
		var e: Enemy = WorldAkatsuki._spawn(p, at, "enemy")
		e.set_meta("no_despawn", true)
		await _w(1.5)
		e.target = pl
		e.hp = e.max_hp * 0.4
		var sus := false
		var cast := []
		var jl: Array = e.arch.get("jutsu", [])
		var gm = e.get_meta("eyes") if e.has_meta("eyes") else "-"
		for i in 60:
			await _w(0.25)
			if not is_instance_valid(e):
				print("RS %s sahneden silindi (%d)" % [q[1], i])
				break
			if e.has_meta("ea_susanoo") and is_instance_valid(e.get_meta("ea_susanoo")):
				sus = true
			e.hp = maxf(e.hp, e.max_hp * 0.3)
			pl.hp = pl.max_hp
		print("RS %s goz=%s susanoo=%s jutsu=%s" % [q[1], gm, sus, jl])
		if is_instance_valid(e):
			e.queue_free()
		await _w(0.5)
	get_tree().quit()
