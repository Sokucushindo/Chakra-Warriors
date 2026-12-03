extends RefCounted
## Kage makamı oyunun içinde (2026-11-30; kullanıcı: "Kage masası eski sistemde kalmış, işlevi yok; önerileri hayata geçir").
## Masa artık düğmesiz bir defter (KageDesk). İş insanlarla yürür:
##  · Takım liderleri: hazır takımların liderleri (köyün gerçek jōnin / chūnin'i) makamda bekler; görevi lidere verirsin, takım çıkıp gider.
##  · Sorumlular: Akademi Başhocası, Hastane Başhekimi, Savunma Komutanı, Pazar Kâhyası, İstihbarat Şefi kendi yatırım isteğini anlatır.
##  · Olaylar: mektup, festival, afet, baskın, istila haberini getiren kişi seni bulur, makamda bekler; kararı onunla konuşarak verirsin.

const DEPTS := {
	"akademi": ["Akademi Başhocası", "Akademi'ye yeni sınıflar lazım. Her mezun dönemi yeni bir genin takımı demek; mezunlarımız da daha güçlü çıkar."],
	"hastane": ["Hastane Başhekimi", "Koğuşlarımız yetmiyor. Yeni kanatla yaralı takımlar daha çabuk ayağa kalkar, görevlerde daha az ninja kaybederiz."],
	"savunma": ["Savunma Komutanı", "Surlara gözcü kuleleri gerek. İstila ve baskınlarda kaybımız azalır."],
	"pazar": ["Pazar Kâhyası", "Tüccarlar yeni tezgâhlar istiyor. Pazar büyürse köyün günlük geliri artar."],
	"istihbarat": ["İstihbarat Şefi", "Gözcü ağımızı genişletirsek takımların başarı şansı artar, Bingo Kitabı'ndaki kaçakların izi daha net çıkar."],
}


static func L():
	return LazyFx.g("Lang")


static func _civ_look(arch: String, vid: String, f: bool) -> Dictionary:
	var lk: Dictionary = CharacterModel.default_look()
	lk["gender"] = "f" if f else "m"
	lk.merge(LazyFx.g("Outfits").roll(arch, vid), true)
	lk["village"] = vid
	lk["whole"] = true
	return lk


## Olayı getiren kişi: kimliği olayın türünden
static func reporter(ev: Dictionary) -> Dictionary:
	var home := Progress.home()
	var f: bool = absi(int(ev["id"])) % 2 == 0
	match String(ev["type"]):
		"mektup":
			var v := String(ev.get("village", home))
			return {"who": L().t("%s Ulağı") % LazyFx.g("WorldRelations").vn(v), "look": Interiors.envoy_look(v)}
		"festival":
			return {"who": L().t("Esnaf Temsilcisi"), "look": _civ_look("merchant", home, f)}
		"afet":
			return {"who": L().t("Yardım İsteyen Köylü"), "look": _civ_look("farmer", home, f)}
		"baskin":
			return {"who": L().t("Mezradan Kaçan Köylü"), "look": _civ_look("farmer", home, f)}
		"istila":
			return {"who": L().t("Sınır Nöbetçisi"), "look": Interiors.envoy_look(home)}
	return {"who": L().t("Haberci"), "look": _civ_look("worker", home, f)}


static func options(ev: Dictionary) -> Array:
	match String(ev["type"]):
		"mektup": return [["kabul", "Kabul et (−5.000)"], ["ret", "Reddet"]]
		"festival": return [["kabul", "Festival düzenle (−12.000)"], ["ret", "İptal et"]]
		"afet": return [["kabul", "Yardım gönder (−15.000)"], ["ret", "Gönderme"]]
		"darbe": return [["uzlas", "Uzlaş (−30.000)"], ["baskin", "Önleyici baskın"], ["bekle", "Bekle, karşıla"]]
	return [["kabul", "Bizzat savun"], ["takim", "En güçlü takımı gönder"]]


## Yeni olay: haberi getiren seni bulur (köydeysen yürüyerek, değilsen şahinle) ve makamda bekler
static func event_arrived(ev: Dictionary) -> void:
	if not Kage.is_kage():
		return
	var r := reporter(ev)
	var msg: String = L().t("Kage-sama! %s. Makamınızda ayrıntıları anlatacağım.") % L().t(String(ev["title"]))
	var pl = Game.player
	if pl != null and LazyFx.g("VillageFall").vid_at(pl.global_position, 1.0) == Progress.home() and (Interiors.inst == null or Interiors.inst.inside == ""):
		LazyFx.g("ClanIssues").messenger(Progress.home(), "", msg, false, "", String(r["who"]), r["look"])
	else:
		Hud.banner(L().t("ULAK ŞAHİN"), msg, Color(1, 0.8, 0.4))
	Kage.add_log(L().t("Yeni olay: %s") % L().t(String(ev["title"])))


## Makamda olayı getiren kişiyle görüşme
static func event_talk(eid: int) -> void:
	var ev := {}
	for e in Kage.st()["events"]:
		if int(e["id"]) == eid:
			ev = e
	if ev.is_empty():
		return
	var r := reporter(ev)
	var opts := []
	for o in options(ev):
		var ch: String = o[0]
		var tp := String(ev["type"])
		opts.append({"label": L().t(String(o[1])), "cb": func():
			var out: String = Kage.resolve_event(eid, ch)
			if ch == "kabul" and tp in ["baskin", "istila"]:
				Hud.close_dialog()
				return
			Hud.dialog(String(r["who"]), L().t(out), [])})
	Hud.dialog(String(r["who"]), "%s\n%s" % [L().t(String(ev["title"])), L().t(String(ev["text"]))], opts)


## Makamda bekleyen takım liderleri (hazır takımlar)
static func ready_squads() -> Array:
	var out := []
	var sq: Array = Kage.st()["squads"]
	for i in sq.size():
		if sq[i]["status"] == "hazır" and not (sq[i]["members"] as Array).is_empty():
			out.append(i)
	return out


static func leader_look(sq: Dictionary) -> Dictionary:
	var m: Dictionary = sq["members"][0]
	if not m.has("pid"):
		return Interiors.envoy_look(Progress.home())
	var CF = LazyFx.g("ClanFolk")
	var p: Dictionary = CF.rec(Progress.home(), String(m["cid"])).get("m", {}).get(String(m["pid"]), {})
	var lk: Dictionary = ClanWorld.clan_look(String(m["cid"]), "jonin" if String(m["rank"]) == "Jōnin" else "chunin", Progress.home(), bool(p.get("f", false)), Aging.stage(CF.years(p)) if not p.is_empty() else "adult")
	lk["whole"] = true
	return lk


static func squad_talk(i: int) -> void:
	var k = Kage.st()
	if i < 0 or i >= (k["squads"] as Array).size():
		return
	var sq: Dictionary = k["squads"][i]
	var who: String = String(sq["members"][0]["name"])
	var names: Array = (sq["members"] as Array).slice(1).map(func(m): return "%s (%s)" % [m["name"], L().t(String(m["rank"]))])
	var txt: String = L().t("%s hazır, Kage-sama. Yanımda %s. Takım gücü %d, moral %d.") % [String(sq["name"]), ", ".join(PackedStringArray(names)), int(sq["power"]), int(sq["morale"])]
	var opts := []
	for rq in k["requests"]:
		var rid := int(rq["id"])
		var ch: float = Kage.success_chance(sq, rq)
		opts.append({"label": L().t("[%s] %s — %s, %d Ryō (başarı %%%d)") % [rq["rank"], L().t(String(rq["title"])), L().t(String(rq["client"])), int(rq["pay"]), int(ch * 100)], "cb": func():
			Kage.assign(i, rid)
			Hud.dialog(who, L().t("Emredersiniz. Takım hemen yola çıkıyor.") if ch >= 0.4 else L().t("...Zor bir iş. Ama emredersiniz; yola çıkıyoruz."), [])
			for n in Game.get_tree().get_nodes_in_group("talkers"):
				if n.has_meta("squad_i") and int(n.get_meta("squad_i")) == i and n.has_method("vanish"):
					n.going_home = true
					n.goal = (Interiors.inst.office_door if Interiors.inst.office_door != Vector3.INF else Interiors.inst.origin + Vector3(0, 0, 0.5)) if Interiors.inst else n.global_position
					n.get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(n): n.vanish())})
	if opts.is_empty():
		txt += "\n" + L().t("Şu an verilecek bir görev talebi yok; emrinizi bekliyoruz.")
	Hud.dialog(who, txt, opts)


## Kage masasına gerçekten otur (2026-11-30 kullanıcı): koltuğa geçer, oturur, defter açılır; defter kapanınca oturmaya devam,
## hareket tuşuyla kalkar. Koltuğun oturağı çarpışmalı olduğundan oturuşta fizik durur (kamera _process'te sürer).
static var seated := false
const DESK_D := 15.0   # makamın derinliği (Interiors._kage_office D)


static func desk_sit(open_desk := true) -> void:
	var II = Interiors.inst
	var pl = Game.player
	if II == null or pl == null or II.inside == "" or seated:
		return
	seated = true
	await II._fade(1.0, 0.25)
	pl.set_physics_process(false)
	pl.velocity = Vector3.ZERO
	II._teleport(II.office_seat if II.office_seat != Vector3.INF else II.L(0.0, 0.0, DESK_D - 1.55), 0.0)   # odanın ışınlaması: duvardan geçme koruması geri çekmesin
	pl.yaw = 0.0   # kamera masanın önünden Kage'ye bakar (arkadan bakınca koltuğun arkalığı ekranı kapatıyordu)
	pl.facing = PI
	pl.model.transform = Transform3D(Basis(Vector3.UP, pl.facing).scaled(Vector3.ONE * pl.model.age_scale), Vector3.ZERO)
	pl.model.play("sit", 0.0)
	# kalça oturağın üstüne (Villager._seat_fix gibi): klip oturunca kalçayı ölç, modeli o kadar kaydır
	await Game.get_tree().create_timer(0.5).timeout
	var sk: Skeleton3D = pl.model.skel
	var hb: int = sk.find_bone("Hips") if sk else -1
	if hb >= 0:
		var hy: float = (sk.global_transform * sk.get_bone_global_pose(hb)).origin.y - (II.office_seat.y if II.office_seat != Vector3.INF else II.origin.y)
		pl.model.position.y += clampf(0.64 - hy, -0.4, 0.4)   # oturak üstü 0,56 + kalça kemiğinin oturaktan yüksekliği
	await II._fade(0.0, 0.25)
	await Game.get_tree().create_timer(0.4).timeout
	if open_desk and seated:
		LazyFx.g("KageDesk").open()
	while seated:
		await Game.get_tree().create_timer(0.1).timeout
		if not is_instance_valid(pl) or Interiors.inst == null or Interiors.inst.inside == "":
			break
		if Game.paused or Hud.dialog_open():
			continue
		pl.model.play("sit", 0.2)
		if Input.get_vector("left", "right", "back", "forward").length() > 0.3:
			break
	stand()


static func stand() -> void:
	seated = false
	var pl = Game.player
	if pl == null or not is_instance_valid(pl):
		return
	if Interiors.inst != null and Interiors.inst.inside != "":
		Interiors.inst._teleport(Interiors.inst.office_stand if Interiors.inst.office_stand != Vector3.INF else Interiors.inst.L(1.45, 0.05, DESK_D - 1.7), 0.0)
	pl.model.position.y = 0.0
	pl.set_physics_process(true)
	pl.model.play("idle", 0.25)


## Sorumlu: yatırım isteği
static func dept_talk(id: String) -> void:
	var d: Array = DEPTS[id]
	var lv := int(Kage.st()["upg"].get(id, 0))
	var who: String = L().t(String(d[0]))
	if lv >= 3:
		Hud.dialog(who, L().t("Bölümümüz en iyi hâlinde, Kage-sama. Teşekkür ederiz."), [])
		return
	var cost: int = Kage.upgrade_cost(id)
	var txt: String = L().t(String(d[1])) + "\n" + L().t("Şu an %d. seviyedeyiz (en çok 3). Bunun için %d Ryō gerekiyor; hazinede %d Ryō var.") % [lv, cost, int(Kage.st()["funds"])]
	Hud.dialog(who, txt, [
		{"label": L().t("Onaylıyorum (−%d Ryō)") % cost, "cb": func():
			if Kage.buy_upgrade(id):
				Hud.dialog(who, L().t("Hemen işe başlıyoruz! Köyde değişikliği yakında göreceksiniz."), [])
			else:
				Hud.dialog(who, L().t("Hazinede yeterli para yok, Kage-sama."), [])},
		{"label": L().t("Şimdilik değil"), "cb": func(): Hud.dialog(who, L().t("Anlaşıldı. İhtiyaç sürüyor ama."), [])}])
