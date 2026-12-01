extends Node
## Savaşın köydeki bedeli: yorgunluk, klan kırgınlığı, yetim, protesto, göç, güven oyu (oyuncu + NPC Kage)
var main: Node


func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 3, "name": "Test", "gender": "m", "clan": "none", "element": "katon", "village": "konoha", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.12), "top": Color(0.2, 0.2, 0.3), "pants": Color(0.15, 0.15, 0.17), "skin": Color(0.96, 0.8, 0.66), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	while main.loading != null:
		await get_tree().process_frame
	Hud.close_dialog()
	Game.profile["rank"] = 6
	var WR = WorldRelations
	var WH = LazyFx.g("WarHome")
	print("WH kage=", Kage.is_kage(), " gelir once=", Kage.daily_income(), " takim=", (Kage.st()["squads"] as Array).size(), " klan_gelir=", Kage.st().get("clan_inc", 0))
	WR.declare_war("konoha", "iwa")
	var k = WR.key("konoha", "iwa")
	var CP = LazyFx.g("ClanPolitics")
	var rel0 = {}
	for c in CP.clans_of("konoha"):
		rel0[c] = int(CP.rec("konoha", c)["rel"])
	var voted := false
	for t in 14:
		if not WR.D()["war"].has(k):
			print("WH savas bitti tur ", t)
			break
		WR.D()["war"][k]["turns"] = int(WR.D()["war"][k]["turns"]) + 1
		WH.war_turn(k, "konoha", "iwa", int(WR.D()["war"][k]["turns"]))
		if WR.D()["war"].has(k):
			WR.battle("konoha", "iwa", {"iwa": 3.0})
		var dead = WR.D()["war"].get(k, {}).get("dead", {})
		print("WH tur %d yorgunluk %.0f/%.0f yetim %d goc %d olu %s protesto=%d dialog=%s" % [t, WH.weary("konoha"), WH.weary("iwa"), WH.orphans("konoha"), int(WH.rec("konoha")["mig"]), str(dead),
			LazyFx.g("ClanScene").D().filter(func(r): return String(r["kind"]) == "protesto").size(), Hud.dialog_open()])
		if Hud.dialog_open() and not voted:
			voted = true
			print("WH GUVEN OYU: ", Hud.last_dialog.replace("\n", " ").substr(0, 300))
			print("WH secenekler: ", Hud.last_options.map(func(o): return String(o["label"])))
			await main.shot("guven_oyu")
			var opt = Hud.last_options[1]
			Hud.close_dialog()
			opt["cb"].call()
			print("WH ikna sonucu: kage=", Kage.is_kage(), " rutbe=", Game.profile["rank"], " son=", Hud.last_dialog.replace("\n", " ").substr(0, 160))
			Hud.close_dialog()
			break
	var rel1 = []
	for c in rel0:
		rel1.append("%s %d->%d" % [c, rel0[c], int(CP.rec("konoha", c)["rel"])])
	print("WH klan bagliligi: ", rel1)
	var kk = Kage.st()
	print("WH gelir sonra=", Kage.daily_income(), " takim=", (kk["squads"] as Array).size(), " klan_gelir=", kk.get("clan_inc", 0), " ticaret=", kk.get("trade", {}), " bakim=", LazyFx.g("KageInvest").upkeep("konoha"), " savas_mod=", WH.income_mod("konoha", 3000))
	# NPC Kage: Iwa kaybediyor, yorgun
	WR.D()["home"]["iwa"]["weary"] = 90.0
	if WR.D()["war"].has(k):
		WR.D()["war"][k]["dead"]["iwa"] = 9
	var old = Kage.kage_name("iwa")
	for i in 4:
		if not WR.D()["war"].has(k):
			break
		WH._npc_vote("iwa", k)
	print("WH NPC: eski Tsuchikage=", old, " simdi=", Kage.kage_name("iwa"), " savas suruyor=", WR.D()["war"].has(k))
	# göç: yorgunluk 80'de
	WR.D()["home"]["konoha"]["weary"] = 80.0
	var m0 = int(WH.rec("konoha")["mig"])
	WH._migrate("konoha")
	print("WH goc: ", m0, " -> ", int(WH.rec("konoha")["mig"]))
	# yetim: iki ebeveyni de ölen çocuk
	var WK = LazyFx.g("WorldKin")
	var done := false
	for kid in WK.D()["kids"].values():
		var fa = WorldPeople.get_p(String(kid["fa"]))
		var mo = WorldPeople.get_p(String(kid["mo"]))
		if fa.is_empty() or mo.is_empty() or not WorldPeople.alive(fa) or not WorldPeople.alive(mo) or String(fa["village"]) != "konoha":
			continue
		var o0 = WH.orphans("konoha")
		WorldPeople._die(mo, "test")
		WorldPeople._die(fa, "test")
		WH.on_war_dead(fa, "konoha")
		print("WH yetim: ", o0, " -> ", WH.orphans("konoha"), " cocuk=", kid.get("orphan", false), " gelir etkisi=", WH.income_mod("konoha", 3000))
		done = true
		break
	if not done:
		print("WH yetim: uygun aile yok")
	get_tree().quit()
