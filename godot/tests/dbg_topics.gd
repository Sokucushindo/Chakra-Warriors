extends Node
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	var CT = LazyFx.g("ClanTopics")
	var CI = LazyFx.g("ClanIssues")
	var CP = LazyFx.g("ClanPolitics")
	print("TP toplam konu=", CT.DATA.TOPICS.size())
	for pair in [["konoha", "uchiha"], ["konoha", "akimichi"], ["konoha", "gekko"], ["kiri", "yuki"], ["suna", "sabaku"], ["iwa", "jugo"], ["kumo", "yotsuki"]]:
		print("TP uygun ", pair, " = ", CT.eligible(pair[0], pair[1]).size())
	var k = Kage.st()
	k["funds"] = 30000
	var inc0: int = Kage.daily_income()
	var picks := {}
	for i in 12:
		var id: String = CT.pick("konoha", "akimichi")
		picks[id] = true
	print("TP 12 seçimde farklı konu=", picks.size())
	CI._open("konoha", "akimichi", "konu", {"k": "akimichi_yemek"})
	var e: Dictionary = CI.issues("konoha", "akimichi").filter(func(x): return x["t"] == "konu")[0]
	print("TP başlık=", CI.title("konoha", "akimichi", e), " | metin=", CI.text("konoha", "akimichi", e).substr(0, 90), " | seçenek=", CI.options("konoha", "akimichi", e).map(func(o): return Lang.t(String(o[1]))))
	var r0: int = int(CP.rec("konoha", "akimichi")["rel"])
	var out: String = CI.resolve("konoha", "akimichi", int(e["id"]), "restoran")
	print("TP sonuç=", out, " ilişki ", r0, "→", CP.rec("konoha", "akimichi")["rel"], " günlük gelir ", inc0, "→", Kage.daily_income())
	CI._open("konoha", "gekko", "konu", {"k": "okul"})
	var e2: Dictionary = CI.issues("konoha", "gekko").filter(func(x): return x["t"] == "konu")[0]
	k["funds"] = 5000
	var o2: String = CI.resolve("konoha", "gekko", int(e2["id"]), "yap")
	print("TP para yetmez: sonuç='", o2, "' dert açık=", CI.issues("konoha", "gekko").has(e2), " hazine=", k["funds"])
	k["funds"] = 20000
	o2 = CI.resolve("konoha", "gekko", int(e2["id"]), "yap")
	print("TP para yeter: ", o2, " hazine=", k["funds"])
	# NPC Kage köyü
	CI._open("suna", "sabaku", "konu", {"k": "suna_kum"})
	var e3: Dictionary = CI.issues("suna", "sabaku").filter(func(x): return x["t"] == "konu")[0]
	CI._npc_decide("suna", "sabaku", e3)
	print("TP NPC karar: dert kapandı=", not CI.issues("suna", "sabaku").has(e3))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
