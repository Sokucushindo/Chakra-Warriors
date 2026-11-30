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
	var KO = LazyFx.g("KageOrders")
	var WR = LazyFx.g("WorldRelations")
	var CP = LazyFx.g("ClanPolitics")
	var CF = LazyFx.g("ClanFolk")
	var k = Kage.st()
	Kage._ensure_squads()
	k["funds"] = 300000
	# savaş
	var wo: Array = KO.war_options("konoha")
	print("KO savaş seçenekleri=", wo.size(), " örnek=", String(wo[0]["label"]) if not wo.is_empty() else "-")
	var c0: String = CP.clans_of("konoha")[0]
	var r0 := int(CP.rec("konoha", c0)["rel"])
	KO.declare("konoha", "kumo", true)
	Hud.close_dialog()
	print("KO savaşta=", WR.at_war("konoha", "kumo"), " klan bağlılığı %d -> %d" % [r0, int(CP.rec("konoha", c0)["rel"])], " suna->konoha=", WR.rel("suna", "konoha"))
	# operasyonlar
	var sq: Dictionary = k["squads"][0]
	KO.send("konoha", 0, "iwa", "teisatsu", "")
	print("KO takım durumu=", sq["status"], " iş=", sq["job"].get("title"))
	KO.result(sq, sq["job"], true)
	print("KO casusluk raporu: ", Hud.last_dialog.replace("\n", " | ").substr(0, 220))
	Hud.close_dialog()
	print("KO savaş bonusu iwa=", KO.battle_bonus("konoha", "iwa"))
	KO.send("konoha", 0, "iwa", "bōryaku", "")
	KO.result(sq, sq["job"], true)
	print("KO sabotaj: ", Hud.last_dialog.substr(0, 120), " bonus=", KO.battle_bonus("konoha", "iwa"))
	Hud.close_dialog()
	var tg: Array = KO.targets("kiri")
	if not tg.is_empty():
		var pid := String(tg[0]["id"])
		KO.send("konoha", 0, "kiri", "ansatsu", pid)
		KO.result(sq, sq["job"], true)
		print("KO suikast: ", Hud.last_dialog.substr(0, 100), " hedef canlı=", WorldPeople.alive(WorldPeople.get_p(pid)))
		Hud.close_dialog()
		sq["status"] = "hazır"
		var r1: int = WR.rel("konoha", "kiri")
		KO.send("konoha", 0, "kiri", "ansatsu", String(tg[1]["id"]) if tg.size() > 1 else pid)
		seed(3)
		for i in 10:
			sq["status"] = "görevde"
			KO.result(sq, sq["job"], false)
			if WR.rel("konoha", "kiri") != r1:
				break
		print("KO başarısız suikast: ", Hud.last_dialog.substr(0, 160), " ilişki %d -> %d savaş=%s" % [r1, WR.rel("konoha", "kiri"), WR.at_war("konoha", "kiri")])
		Hud.close_dialog()
	# klan katma
	var kc: Array = CP.clans_of("kiri")
	var mc: String = ""
	for c in kc:
		if not c in CP.clans_of("konoha", true):
			mc = c
			break
	CP.rec("kiri", mc)["rel"] = -40
	print("KO sığınma adayları=", KO.absorb_candidates("konoha").map(func(x): return x[1]))
	var nb: int = CP.pop("kiri", mc)
	KO.absorb("konoha", "kiri", mc)
	Hud.close_dialog()
	await get_tree().process_frame
	await get_tree().process_frame
	print("KO taşınan klan=%s kişi=%d -> konoha'da=%d kiri'de=%d konoha klanları=%s kapı=%d" % [mc, nb, CP.pop("konoha", mc), CP.pop("kiri", mc), mc in CP.clans_of("konoha"), CF.clan_doors("konoha", mc).size()])
	# yok etme
	var vc: String = ""
	for c in CP.clans_of("konoha"):
		if c != Kage.kage_clan("konoha") and c != mc:
			vc = c
	var before: int = CP.pop("konoha", vc)
	KO.purge("konoha", vc)
	await get_tree().process_frame
	await get_tree().process_frame
	print("KO yok etme %s: %d -> %d | %s" % [vc, before, CP.pop("konoha", vc), Hud.last_dialog.substr(0, 160)])
	Hud.close_dialog()
	# sahte jinchūriki
	var a = Enemy.archetype("rogue", 0)
	a["beast"] = "shukaku"
	a["name"] = "Sahte Taşıyıcı"
	var e := Enemy.new()
	e.setup(a)
	add_child(e)
	e.global_position = main.player.global_position + Vector3(30, 0, 0)
	e.hp = e.max_hp * 0.3
	LazyFx.g("EnemyJin").tick(e)
	print("KO sahte jinchūriki: beast kaldı mı=", e.arch.has("beast"), " pelerin=", e.has_meta("jin_cloak"))
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
