extends Node
## Kusa lideri (Osa) akışları + köy aileleri: nüfus tablosu, günler geçince istekler / olaylar / klan dertleri / konsey / zirve daveti,
## makamdaki kişiler, Kage defteri klan + olay sekmesi, sokakta aile sakinleri; SCRIPT ERROR yok mu
var main: Node


func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Osa Test", "gender": "m", "clan": "tenro", "element": "katon", "village": "kusa", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.3, 0.35, 0.28), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.get("loading") != null:
		await _w(0.5)
	await _w(4.0)
	Hud.close_dialog()
	var CF = LazyFx.g("ClanFolk")
	for vid in ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki", "oto", "yu", "shimo", "tani", "nami", "tetsu", "uzushio"]:
		var fm: Dictionary = CF.fam_map(vid)
		print("FAM %s %s aileler=%s" % [vid, CF.village_pop(vid), fm.keys().map(func(c): return "%s:%d" % [CF.fam_name(c), CF.count(vid, c)])])
	var fk: Array = CF.fam_map("kusa").keys()
	if not fk.is_empty():
		var hd: Dictionary = CF.head("kusa", fk[0])
		print("FAM ornek kisi=%s yas=%d rutbe=%d" % [CF.pname(hd, fk[0]), int(CF.years(hd)), int(hd.get("r", 0))] if not hd.is_empty() else "FAM bas yok")
		print("FAM kapilar=", CF.clan_doors("kusa", fk[0]).size())
	print("FAM siyaset klanlari=", LazyFx.g("ClanPolitics").clans_of("kusa"))
	print("FAM sakin gruplari=", ClanWorld._clans_of("kusa"))
	# --- lider akışı
	Game.profile["rank"] = 6
	print("RULE lider=%s zirve_uyesi=%s" % [Kage.is_kage(), LazyFx.g("KageSummit")._player_kage()])
	for d in 12:
		Kage._process(Kage.DAY_LEN + 1.0)
		await get_tree().process_frame
	var k: Dictionary = Kage.st()
	print("RULE gun=%s kasa=%d istek=%d olay=%d" % [k.get("day"), int(k["funds"]), (k.get("requests", []) as Array).size(), (k.get("events", []) as Array).size()])
	print("RULE kayit=", (k.get("log", []) as Array).slice(-6))
	print("RULE dert=%d konsey=%s zirve=%s" % [LazyFx.g("ClanIssues").open_count("kusa"), LazyFx.g("ClanCouncil").seated("kusa"), LazyFx.g("KageSummit").cur()])
	var d = Interact.items.filter(func(it): return String(it.get("room", "")) == "kage" and String(it.get("vid", "")) == "kusa")
	main.player.global_position = d[0]["pos"] + Vector3.UP * 0.3
	await _w(0.5)
	await Interiors.inst.enter(d[0])
	await _w(2.5)
	var who := []
	for n in Interiors.inst.npcs:
		if is_instance_valid(n):
			who.append("%s/%s" % [n.role, n.get("display_override")])
	print("RULE makam=", who)
	print("RULE makam etkilesim=", Interact.items.filter(func(it): return it.get("interior", false)).map(func(it): return String(it.get("kind", "")) + ":" + String(it.get("label", "")).left(40)))
	await main.shot("rule_makam")
	LazyFx.g("KageDesk").open("klan")
	await _w(0.8)
	await main.shot("rule_defter_klan")
	LazyFx.g("KageDesk").open("olay")
	await _w(0.8)
	await main.shot("rule_defter_olay")
	get_tree().quit()
