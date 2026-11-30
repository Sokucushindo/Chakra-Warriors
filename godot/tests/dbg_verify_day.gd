extends Node
## Doğrulama: 1) zirve oyuncu gelmeden başlamaz, işaret + hatırlatma, köy yüklenince kapıya iner; 2) yeni yazılar İngilizce
var main: Node
func _w(t: float) -> void:
	await get_tree().create_timer(t).timeout
func _tr(s: String) -> bool:
	for ch in ["ğ", "ş", "ı", "İ", "ö", "ç", "Ğ", "Ş", "Ö", "Ç"]:
		if ch in s:
			return true
	return false
func _ready() -> void:
	await get_tree().process_frame
	main.creator_state = {"slot": 96, "name": "Test", "gender": "m", "clan": "none", "village": "konoha", "element": "katon", "hair_style": "diken", "hair": Color(0.1, 0.1, 0.1), "top": Color(0.2, 0.2, 0.3), "bottom": Color(0.1, 0.15, 0.3), "skin": Color(0.9, 0.75, 0.6), "eye": Color(0.2, 0.2, 0.2), "age": "adult"}
	main._start_new_game()
	await _w(6.0)
	while main.loading != null:
		await _w(0.5)
	Hud.close_dialog()
	Game.profile["rank"] = 6
	LazyFx.g("KageGuard").D()["on"] = false
	var KS = LazyFx.g("KageSummit")
	var WR = LazyFx.g("WorldRelations")
	(WR.D()["war"] as Dictionary).clear()
	# 1) zirve Kumo'da; oyuncu Konoha'da kalıyor
	for k in 6:
		KS.D()["cur"] = {}
		KS.D()["next"] = 0.0
		KS.D()["rot"] = k
		KS._call()
		if String(KS.cur().get("host", "")) == "kumo":
			break
	await _w(1.0)
	Hud.close_dialog()
	var wp = Game.profile.get("waypoint", [])
	print("VD zirve: ev sahibi=", KS.cur().get("host"), " işaret=", wp.slice(3) if wp is Array else wp)
	KS.cur()["until"] = Aging.clock() - 10.0   # süre çoktan doldu
	for k in 5:
		KS.tick(1.0)
	print("VD süre dolunca: zirve açık mı=", not KS.cur().is_empty(), " (oyuncusuz karar verilmedi)")
	KS._rem_t = 0.0
	Hud.msg_lbl.text = ""
	KS.tick(1.0)
	print("VD hatırlatma=", Hud.msg_lbl.text)
	# köye git: işaret kapıya iner
	main.fast_travel("kumo")
	var t := 0.0
	while t < 90.0 and LazyFx.g("VillageFall").vid_at(main.player.global_position, 1.0) != "kumo":
		await _w(0.5)
		t += 0.5
	await _w(3.0)
	for k in 3:
		KS.tick(1.0)
	var wp2 = Game.profile.get("waypoint", [])
	var dr: Dictionary = KS.host_door("kumo")
	print("VD Kumo'da işaret=", wp2.slice(3) if wp2 is Array else wp2, " kapıya uzaklık=%.1f" % (Vector3(float(wp2[0]), float(wp2[1]), float(wp2[2])).distance_to(dr["pos"]) if wp2 is Array and not dr.is_empty() else -1.0))
	# 2) İngilizce
	Lang.apply("en")
	var bad := []
	var KI = LazyFx.g("KageInvest")
	Kage.st()["funds"] = 5000
	KI.talk()
	bad.append(Hud.last_dialog)
	for o in Hud.last_options:
		bad.append(String(o["label"]))
	KI.order("kumo", "ichiba", Lang.t("İmar Sorumlusu"))
	bad.append(Hud.last_dialog)
	Kage.st()["funds"] = 200000
	KI.order("kumo", "ichiba", Lang.t("İmar Sorumlusu"))
	bad.append(Hud.last_dialog)
	await _w(3.0)
	for it in Interact.items:
		if String(it.get("kind", "")) == "invest_site":
			bad.append(Lang.t(String(it["label"])))
	KI.day(); KI.day()
	await _w(0.3)
	for l in Hud.banner_box.find_children("*", "Label", true, false):
		bad.append(String(l.text))
	var CS = LazyFx.g("ClanScene")
	var cl: String = LazyFx.g("ClanFolk").clans("kumo")[0]
	CS.add("kumo", cl, "toren", "dugun")
	bad.append(Hud.msg_lbl.text)
	bad.append(String(Game.profile.get("waypoint", ["", "", "", ""])[3]))
	KI.add_work("kumo", cl, "kuyu")
	bad.append(Hud.msg_lbl.text)
	bad.append(Lang.t("%s klanı onurlandı (bağlılık +6).") % "X")
	bad.append(Lang.t("Kurtarma takımı hazır, %s-sama. Onları geri getireceğiz!") % "Raikage")
	bad.append(Lang.t(LazyFx.g("Lang").t("[F] Talk to the Head of Public Works (village investments)")))
	bad.append(Lang.t("[F] İmar Sorumlusu ile görüş (köy yatırımları)"))
	bad.append(Lang.t("Kage masasına otur"))
	for s in bad:
		print("VD EN %s %s" % ["!!TR" if _tr(String(s)) else "ok  ", String(s).replace("\n", " | ").substr(0, 150)])
	Game.delete_slot(96); Game.profile = {}
	get_tree().quit()
