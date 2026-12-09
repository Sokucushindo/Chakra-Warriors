class_name VillageFall
extends RefCounted
## Köyü tamamen yok etme ve yeniden kurma (kullanıcı 2026-11-28).
## Akış: önce köyün Kage'sini öldürürsün, sonra köyde NEED kişi öldürünce köy düşer: bütün köy kalıcı yıkıntıya döner
## (oyundaki köy saldırısı yıkıntı sistemi: WorldAssault yıkıntı bölgesi + VillageRuin; bu bölge "perm" olduğu için kendi
## kendine onarılmaz, "total" olduğu için önemli binalar da yıkılır). Köyde kimse yaşamaz, hizmet yoktur, bölgenin adı
## "…'dan Kalanlar" olur. Köy meydanındaki sancak direğinden (F) yeniden kurarsın: yıkıntı dışından içine doğru inşa edilir
## (aynı onarım sistemi), eski klanlar geri gelmez, köyün yeni aileleri rastgele adlarla kurulur, kurucusu sensin.
## Kayıt: Game.profile["fall"] = {vid: {kage, kills, down, t, zone, rebuilt, clans: [ad...], founder}}

const NEED := 30            # Kage'den sonra köyde öldürülmesi gereken kişi
const COST := 1000000       # yeniden kurma bedeli (Ryō; 2026-12-09 kullanıcı: 1M)
const REBUILD := 450.0      # yeniden kurulma süresi (dünya saati sn; 450 = 1 yıl)
const NPC_REGROW := 900.0   # başkasının yok ettiği köy: sen kurmazsan sağ kalanlar 2 yıl sonra kendileri kurmaya başlar (kanon: Konoha)
const PRE := ["Aka", "Shiro", "Kuro", "Mizu", "Hoshi", "Kaze", "Tsuki", "Yama", "Hana", "Ishi", "Take", "Mori", "Ao", "Kita", "Fuyu", "Asa", "Yoru", "Kawa", "Sora", "Toki"]
const SUF := ["gane", "mura", "zaki", "hara", "mine", "tani", "bashi", "gami", "numa", "sato", "gawa", "mori", "hime", "kage", "nishi", "date"]
static var _flag := {}      # vid -> WeakRef (sancak direği)
static var _t := 0.0


static func D() -> Dictionary:
	var pr: Dictionary = Game.profile
	if pr.is_empty():
		return {}
	if not pr.has("fall") or not pr["fall"] is Dictionary:
		pr["fall"] = {}
	return pr["fall"]


static func rec(vid: String) -> Dictionary:
	var d = D()
	if not d.has(vid):
		d[vid] = {"kage": false, "kills": 0, "down": false, "rebuilt": false}
	return d[vid]


## KUŞATMA (2026-11-28: "yeni Kage seçip duruyorlar, sonsuz döngü, köy yok olmuyor"): Kage senin elinden öldüğü andan
## köy düşene (ya da sen 20 dk boyunca o köyde kimseyi öldürmeyip kuşatmayı bırakana) kadar köy kuşatma altındadır:
##  - yeni Kage SEÇİLMEZ (köy lidersiz; kuşatma kalkarsa o zaman seçilir),
##  - köyde yeni klan üyesi yetişmez, yok olan klan geri gelmez,
##  - alarm dalgaları artık yalnız kalan klan ninjalarıdır (beşer beşer, kaç kişi kaldığı her dalgada yazılır; dostun da olsa gelir),
##  - sonuncusu düşünce köy yok olur.
const SIEGE_HOLD := 1200.0
static func siege(vid: String) -> bool:
	if vid == "" or Game.profile.is_empty() or not D().has(vid):
		return false
	var r: Dictionary = D()[vid]
	return bool(r.get("kage", false)) and not bool(r.get("down", false))


## Köy şu an yıkık mı (yeniden kurulmaya başlanmamış)
static func down(vid: String) -> bool:
	if Game.profile.is_empty() or not Game.profile.has("fall"):
		return false
	return bool((Game.profile["fall"] as Dictionary).get(vid, {}).get("down", false))


static func rebuilt(vid: String) -> bool:
	if Game.profile.is_empty() or not Game.profile.has("fall"):
		return false
	return bool((Game.profile["fall"] as Dictionary).get(vid, {}).get("rebuilt", false))


static func any_down() -> bool:
	if Game.profile.is_empty() or not Game.profile.has("fall"):
		return false
	for vid in Game.profile["fall"]:
		if bool(Game.profile["fall"][vid].get("down", false)):
			return true
	return false


static func vid_at(p: Vector3, k := 1.0) -> String:
	var m := Game.to_map(p)
	for v in Game.world_info.get("villages", []):
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * k:
			return String(v["id"])
	return ""


## Bu nokta yıkık bir köyün içinde mi (hizmet noktaları, sakinler, muhafızlar için)
static func dead_at(p: Vector3) -> bool:
	if not any_down():
		return false
	var vid = vid_at(p, 1.05)
	return vid != "" and down(vid)


## "Konoha'dan Kalanlar": ünlü uyumuna göre ek
static func remains_name(nm: String) -> String:
	if LazyFx.g("Lang").is_en():
		return "Remains of %s" % nm
	var back := true
	for i in range(nm.length() - 1, -1, -1):
		var ch = nm.substr(i, 1).to_lower()
		if ch in ["a", "ı", "o", "u", "ā", "ō", "ū"]:
			break
		if ch in ["e", "i", "ö", "ü", "ē", "ī"]:
			back = false
			break
	var hard = nm.substr(nm.length() - 1, 1).to_lower() in ["k", "t", "p", "ç", "ş", "s", "h", "f"]
	return "%s'%s%s Kalanlar" % [nm, "t" if hard else "d", "an" if back else "en"]


static func place_name(vid: String, nm: String) -> String:
	if down(vid):
		return remains_name(nm)
	return nm


# ------------------------------------------------------------------ düşüş
static func on_kage_killed(vid: String, by_player: bool) -> void:
	if not by_player or Game.profile.is_empty() or down(vid):
		return
	var r = rec(vid)
	r["kage"] = true
	r["kills"] = 0
	r["siege_t"] = Game.now()
	LazyFx.g("ClanFolk").siege_start(vid)
	var vn = String(Game.village(vid).get("name", vid))
	var left = WorldPeople.clans_left(vid)
	if left > 0:
		Hud.msg("%s lidersiz kaldı. Klanları direniyor: bir klan başını ve ninjalarının yarısını kaybedince teslim olur; hepsi dağılırsa köy düşer." % vn, Color(0.95, 0.45, 0.35), 9.0)
	else:
		Hud.msg("%s lidersiz kaldı. Köyde %d kişi daha düşerse köy tamamen yok olur." % [vn, NEED], Color(0.95, 0.45, 0.35), 9.0)
	check(vid)


## Yok olma şartı (2026-11-28: "klanların nüfusu 0'a düşer ve Kage de ölürse yok olsun köy"): Kage senin elinden ölmüş +
## köyün klanlarında yaşayan kimse kalmamış. Hiç klanı olmayan köyde Kage'den sonra NEED kişi.
static func check(vid: String) -> void:
	if vid == "" or Game.profile.is_empty() or down(vid) or Game.village(vid).is_empty():
		return
	var r = rec(vid)
	if not bool(r.get("kage", false)):
		return
	var had: bool = (WorldPeople.data().get("extinct", {}) as Dictionary).keys().any(func(k): return String(k).ends_with("@" + vid))
	var left = WorldPeople.clans_left(vid)
	var CF = LazyFx.g("ClanFolk")
	var disp: bool = CF.clans(vid).any(func(c): return CF.dispersed(vid, c))   # klanlar teslim olup dağıldı
	if left == 0 and (had or disp or int(r.get("kills", 0)) >= NEED):
		destroy(vid)
	elif left > 0 and left in [20, 10, 5, 3, 1] and int(r.get("told", -1)) != left:
		r["told"] = left
		Hud.msg("%s: klanlarından %d ninja kaldı." % [String(Game.village(vid).get("name", vid)), left], Color(0.95, 0.45, 0.35), 6.0)


## Köyde biri senin elinden öldü (Crime kurbanı: köylü, köy ninjası, muhafız)
static func on_kill(vid: String) -> void:
	if vid == "" or Game.profile.is_empty() or down(vid):
		return
	var r = rec(vid)
	if not bool(r.get("kage", false)):
		return
	r["kills"] = int(r.get("kills", 0)) + 1
	r["siege_t"] = Game.now()
	check(vid)


static func center(vid: String) -> Vector3:
	var v: Dictionary = Game.village(vid)
	var c: Vector3 = Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	c.y = Game.terrain_height(c.x, c.z)
	return c


## by: köyü yok eden NPC'nin adı (boşsa oyuncu). NPC yıkımında Kage ölür, halef seçilmez; haber gelir, kötü şöhret yok.
static func destroy(vid: String, by := "") -> void:
	var r = rec(vid)
	if bool(r.get("down", false)):
		return
	var v: Dictionary = Game.village(vid)
	var vn = String(v.get("name", vid))
	var z = WorldAssault._add_ruin(vid, center(vid), float(v["r"]) * 1.02, by if by != "" else String(Game.profile.get("name", "")))
	z["perm"] = true     # kendi kendine onarılmaz
	z["total"] = true    # önemli binalar da yıkılır
	r["down"] = true
	r["rebuilt"] = false
	r["zone"] = int(z["id"])
	r["t"] = Aging.clock()
	r["old_name"] = vn
	r["by"] = by
	if by != "":
		r["kage"] = true   # Kage öldü; köy yokken halef seçilmez (yeniden kurulunca seçilir)
		var kn = Kage.kage_name(vid)
		WorldDay.kage_leave(vid, "%s köyü yok ederken öldürüldü" % by)
		LazyFx.g("Journal").add("%s, %s'i yok etti. %s öldü." % [by, vn, kn])
	else:
		Hud.banner("%s YOK OLDU" % vn.to_upper(), "Kage'si öldü, halkı düştü. Geriye yalnız yıkıntılar kaldı.", Color(0.9, 0.2, 0.2))
		LazyFx.g("Journal").add("%s'i yok ettim. Köyden geriye yıkıntı kaldı." % vn, "milestone")
		TailedBeasts._news("HABER", "%s yok oldu! Köy tek bir ninjanın elinden düştü." % vn)
		Orgs.add_infamy(3000)
	if by == "" and Game.world != null and Game.world.get("env") != null and Game.world.env.has_method("screen_flash"):
		Game.world.env.screen_flash(0.5)
	if by == "":
		Sfx.play("thunder", Game.player.global_position if Game.player else center(vid))
	# köydekiler: sağ kalanlar kaçar (köy boşalır)
	for n in Game.get_tree().get_nodes_in_group("talkers"):
		if n is Villager and is_instance_valid(n) and vid_at(n.global_position, 1.05) == vid and not n.get("interior") == true:
			n.queue_free()
	# köyün savaşçıları dağılır, alarm biter; köyün sağ kalan ninjaları (klansızlar) dağılıp kaybolur — yıkıntıda devriye /
	# muhafız / köy takımı çıkmaz. Köy yeniden kurulunca geri dönerler.
	Orgs._blood = {}
	Orgs._end_raid()
	for f in Game.get_tree().get_nodes_in_group("fighters"):
		if f is Enemy and is_instance_valid(f) and not f.is_dead() and (String(f.get_meta("village_guard", "")) == vid or String(f.get_meta("faction", "")) == vid):
			f.queue_free()
	# senin köyünü başkası yok etti (2026-12-06): kaçak olmazsın; sağ kalanlar kapının dışında kamp kurar (VillageCamp)
	if by != "" and vid == Progress.home() and not Orgs.is_rogue():
		LazyFx.g("VillageCamp").on_home_fallen(vid, by)
	resettle(vid)
	Game.save_game()


## Sağ kalanlar başka köylere yerleşir (2026-11-28: "köyden kaçıp hayatta kalanlar diğer köylere yerleşebilsin, anne baba
## da olsa"): köyün yaşayan ninjaları, dostların ve ailen yıkıntıda yaşamaya devam etmez — çoğu aynı sığınak köye (küçük
## köyler önde), kalanı başka köylere dağılır. Köy yeniden kurulsa da geri dönmezler (köyü yeni aileler doldurur).
static func refuge_of(vid: String) -> String:
	var r = rec(vid)
	var cur = String(r.get("refuge", ""))
	if cur != "" and not Game.village(cur).is_empty() and not down(cur):
		return cur
	var c0: Vector3 = center(vid)
	var best := ""
	var bd := 1e18
	for v in Game.world_info.get("villages", []):
		var id = String(v["id"])
		if id == vid or down(id) or not (id in WorldPeople.MAJOR or id in WorldPeople.MINOR):
			continue
		var d: float = center(id).distance_to(c0) * (0.6 if id in WorldPeople.MINOR else 1.0)   # küçük köyler önde
		if d < bd:
			bd = d
			best = id
	r["refuge"] = best
	return best


static func _refuge_pick(vid: String) -> String:
	var main_r = refuge_of(vid)
	if main_r == "" or randf() < 0.65:
		return main_r
	var others: Array = []
	for v in Game.world_info.get("villages", []):
		var id = String(v["id"])
		if id != vid and not down(id) and (id in WorldPeople.MAJOR or id in WorldPeople.MINOR):
			others.append(id)
	return String(others.pick_random()) if not others.is_empty() else main_r


static func resettle(vid: String) -> void:
	if LazyFx.g("VillageCamp").holds(vid):
		return   # halk köyün dışındaki kampta (oyuncunun köyü): dağılmaz
	if refuge_of(vid) == "":
		return   # sığınacak köy kalmadı
	var vn = String(rec(vid).get("old_name", Game.village(vid).get("name", vid)))
	for wp in WorldPeople.all().values():
		if not WorldPeople.alive(wp) or WorldPeople.is_rogue(wp):
			continue
		if String(wp["village"]) == vid or String(wp.get("fall_gone", "")) == vid:
			var nv = _refuge_pick(vid)
			wp["village"] = nv
			wp["missing"] = false
			wp.erase("fall_gone")
			wp["from_fall"] = vid
			WorldPeople.log_event(wp, "%s yok olunca %s köyüne sığındı" % [vn, WorldPeople.vname(nv)])
	var moved: Array = []
	for f in LazyFx.g("Friends").all().values():
		if not f is Dictionary or String(f.get("village", "")) != vid or bool(f.get("rogue", false)) or String(f.get("status", "")) in ["öldü", "kaçak"]:
			continue
		var nv2 = refuge_of(vid) if LazyFx.g("Friends")._household(f) else _refuge_pick(vid)   # ev halkı dağılmaz: hep aynı sığınak köy
		f["village"] = nv2
		f.erase("home")   # eski köydeki evi
		f["from_fall"] = vid
		LazyFx.g("Friends").log_event(f, "%s yok olunca %s köyüne sığındı" % [vn, WorldPeople.vname(nv2)])
		moved.append("%s (%s)" % [String(f.get("name", "?")), WorldPeople.vname(nv2)])
	if not moved.is_empty():
		Hud.msg("Sağ kalan tanıdıkların başka köylere sığındı: %s" % ", ".join(moved.slice(0, 6)), Color(0.85, 0.85, 0.7), 10.0)


# ------------------------------------------------------------------ yeniden kurma
static func new_clan_names(n: int) -> Array:
	var taken := {}
	for c in Data.clans:
		taken[String(Data.clans[c].get("name", c)).to_lower()] = true
	var out := []
	var guard := 0
	while out.size() < n and guard < 200:
		guard += 1
		var nm = String(PRE.pick_random()) + String(SUF.pick_random())
		if taken.has(nm.to_lower()) or nm in out:
			continue
		out.append(nm)
	return out


static func ask_rebuild(vid: String) -> void:
	var vn = String(rec(vid).get("old_name", Game.village(vid).get("name", vid)))
	var ryo = int(Game.profile.get("ryo", 0))
	var opts = []
	if ryo >= COST:
		opts.append({"label": "Köyü yeniden kur (%d Ryō)" % COST, "cb": func(): rebuild(vid)})
	else:
		opts.append({"label": "Yeniden kurmaya paran yetmiyor (%d / %d Ryō)" % [ryo, COST], "cb": func(): Hud.close_dialog()})
	opts.append({"label": "Yıkıntıları olduğu gibi bırak", "cb": func(): Hud.close_dialog()})
	Hud.dialog(remains_name(vn), "Sancak direği devrilmiş, altında köyün mührü duruyor. Yeniden kurarsan köy dışından içine doğru inşa edilir; eski klanlar geri gelmez, köyü yeni aileler doldurur ve kurucusu olarak senin adın anılır.", opts)


static func rebuild(vid: String) -> void:
	LazyFx.g("ClanFolk").undisperse(vid)
	Hud.close_dialog()
	var r = rec(vid)
	if not bool(r.get("down", false)) or int(Game.profile.get("ryo", 0)) < COST:
		return
	Progress.add_ryo(-COST)
	var vn = String(r.get("old_name", Game.village(vid).get("name", vid)))
	for z in WorldAssault.D()["ruins"]:
		if int(z.get("id", 0)) == int(r.get("zone", -1)):
			z.erase("perm")
			z["t"] = Aging.clock()
			z["dur"] = REBUILD
	r["down"] = false
	r["rebuilt"] = true
	r["kage"] = false
	r["kills"] = 0
	r["founder"] = String(Game.profile.get("name", ""))
	r["clans"] = new_clan_names(4)
	r["done_at"] = Aging.clock() + REBUILD
	_found_home(vid)
	var fl = _flag.get(vid)
	if fl != null and fl.get_ref() != null:
		fl.get_ref().queue_free()
	_flag.erase(vid)
	Hud.banner("%s YENİDEN KURULUYOR" % vn.to_upper(), "Kurucu: %s  •  Yeni aileler: %s" % [String(r["founder"]), ", ".join(PackedStringArray(r["clans"]))], Color(1.0, 0.85, 0.45))
	LazyFx.g("Journal").add("%s'i yeniden kurdum. Köyün yeni aileleri: %s." % [vn, ", ".join(PackedStringArray(r["clans"]))], "milestone")
	TailedBeasts._news("HABER", "%s yeniden kuruluyor. Kurucusu: %s." % [vn, String(r["founder"])])
	Game.save_game()


## Başkasının (NPC) yok ettiği köy, sen kurmazsan zamanla sağ kalanlarca yeniden kurulur (kanon: Pain'den sonra Konoha):
## yeni Kage seçilir, köy dışından içine inşa edilir; yeni aileler yerleşir. Kurucu sen değilsin, Kage törenin yok.
static func _npc_rebuild(vid: String) -> void:
	LazyFx.g("ClanFolk").undisperse(vid)
	var r = rec(vid)
	var vn = String(r.get("old_name", Game.village(vid).get("name", vid)))
	for z in WorldAssault.D()["ruins"]:
		if int(z.get("id", 0)) == int(r.get("zone", -1)):
			z.erase("perm")
			z["t"] = Aging.clock()
			z["dur"] = REBUILD
	r["down"] = false
	r["rebuilt"] = true
	r["kage"] = false
	r["kills"] = 0
	r["founder"] = ""
	r["crowned"] = true
	r["clans"] = new_clan_names(4)
	r["done_at"] = Aging.clock() + REBUILD
	var fl = _flag.get(vid)
	if fl != null and fl.get_ref() != null:
		fl.get_ref().queue_free()
	_flag.erase(vid)
	if not bool(r.get("camp_kage", false)):
		Kage.succeed(vid, "köy yeniden kurulurken seçildi")   # kampta seçilen Kage köyü kurar (ikinci seçim yok)
	r.erase("camp_kage")
	TailedBeasts._news("HABER", "%s yeniden kuruluyor: sağ kalanlar yıkıntılara döndü, yeni Kage %s." % [vn, Kage.kage_name(vid)])


## Kurucu (2026-11-29, kullanıcı: "köyü kurdum ama hâlâ kaçak görünüyorum, Kage olmam gerekirken"): sancağa parayı verdiğin an
## kaçaklığın biter (ödül, av, köy alarmı kalkar), kurduğun köy senin köyün olur; köy tamamlanınca orada Kage yemin töreni (tick).
static func _found_home(vid: String) -> void:
	var O = Orgs
	var f: Dictionary = O.flags()
	var was_rogue := bool(f.get("rogue", false))
	f["rogue"] = false
	f.erase("hideout")
	f.erase("rogue_from")
	O.state()["bounty"] = 0
	O._blood = {}
	O._end_raid()
	if Progress.HOME_VILLAGES.has(vid):
		Game.profile["village"] = vid
	if not Game.profile.has("rep"):
		Game.profile["rep"] = {}
	Game.profile["rep"][vid] = maxi(0, int(Game.profile["rep"].get(vid, 0)))
	var lk: Dictionary = Game.profile.get("look", {})
	if String(lk.get("band_style", "")) == "slashed":
		lk["band_style"] = "head"   # yeni köyün bandı: çizik yok
	LazyFx.g("Gear").apply_look(Game.profile)
	if Game.player:
		Game.player.rebuild_model()
	if was_rogue:
		O.player_pardoned.emit()
	Hud.msg("Artık kaçak değilsin: %s'in kurucusu olarak anılıyorsun. Köy tamamlanınca yemin edeceksin." % String(rec(vid).get("old_name", Game.village(vid).get("name", vid))), Color(1.0, 0.85, 0.45), 8.0)


## Köy tamamlandı: kurucu köydeyse Kage yemin töreni (oyunun Kage töreni); değilse haber + yol işareti
static func _crown_tick() -> void:
	for vid in D():
		var r: Dictionary = D()[vid]
		if not bool(r.get("rebuilt", false)) or bool(r.get("crowned", false)) or String(r.get("founder", "")) != String(Game.profile.get("name", "")):
			continue
		if not r.has("done_at"):   # bu düzenden önce kurulmuş köy (eski kayıt): bitiş zamanı yıkıntı sayacından, kaçaklık bir kez kalkar
			var done := Aging.clock()
			for z in WorldAssault.D()["ruins"]:
				if int(z.get("id", 0)) == int(r.get("zone", -1)) and z.has("dur"):
					done = float(z["t"]) + float(z["dur"])
			r["done_at"] = done
			_found_home(vid)
		if Aging.clock() < float(r.get("done_at", 0.0)):
			continue
		if not Progress.HOME_VILLAGES.has(vid):
			r["crowned"] = true   # küçük köy: Kage makamı yok; kurucu olarak kalırsın
			continue
		if vid_at(Game.player.global_position, 1.0) == vid and Ceremony.calm() and not Kage.is_kage():
			r["crowned"] = true
			Game.profile["village"] = vid
			Kage.inaugurate()
		elif not bool(r.get("crown_hint", false)):
			r["crown_hint"] = true
			var c: Vector3 = center(vid)
			Game.profile["waypoint"] = [c.x, c.y, c.z, "Yemin töreni"]
			Game.profile["track"] = "waypoint"
			Hud.banner("KÖY TAMAMLANDI", "%s yeniden ayağa kalktı. Yemin edip Kage olmak için köye dön." % String(r.get("old_name", Game.village(vid).get("name", vid))), Color(1.0, 0.85, 0.45))


## Yeniden kurulan köyde tanışılan ninjanın soyadı: köyün yeni ailelerinden
static func new_surname(vid: String) -> String:
	if not rebuilt(vid):
		return ""
	var cl: Array = rec(vid).get("clans", [])
	return String(cl.pick_random()) if not cl.is_empty() else ""


# ------------------------------------------------------------------ sancak direği (yeniden kurma noktası)
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 1.0
	if Game.player == null or Game.profile.is_empty():
		return
	_crown_tick()
	LazyFx.g("VillageCamp").tick(1.0)
	LazyFx.g("HokageMonument").rt_tick()   # Kage kayası: oyuncunun yüzü + yıkım hasarı
	# yıkıntıda kimse gezmez (2026-11-28: "hâlâ patrol falan geziyor"): yok olmuş köyün içine giren / orada doğan her köylü,
	# devriye ve köy takımı kalkar; yanında gezdirdiğin yoldaşların ve sana saldıran düşmanlar hariç
	if any_down():
		for vd in D():
			if down(vd) and not bool(D()[vd].get("resettled", false)):
				D()[vd]["resettled"] = true
				resettle(vd)   # bu düzen gelmeden önce yok edilmiş köylerin sağ kalanları da yerleşir
			if down(vd) and String(D()[vd].get("by", "")) != "" and Aging.clock() - float(D()[vd].get("t", 0.0)) > NPC_REGROW 					and vid_at(Game.player.global_position, 1.2) != vd and not LazyFx.g("VillageCamp").holds(vd):
				_npc_rebuild(vd)
		for n in Game.get_tree().get_nodes_in_group("talkers"):
			if is_instance_valid(n) and n is Villager and not n.is_queued_for_deletion() and not n.get("interior") == true 					and n.get("follow") != Game.player and not n.has_meta("friend_id") and dead_at(n.global_position):
				n.queue_free()
		for f in Game.get_tree().get_nodes_in_group("fighters"):
			if f is Enemy and is_instance_valid(f) and not f.is_dead() and f.has_meta("village_guard") and down(String(f.get_meta("village_guard"))):
				f.queue_free()
	# kuşatma bırakıldı: 20 dk boyunca o köyde kimse senin elinden ölmedi ve köyde değilsin -> köy toparlanır, yeni Kage seçer
	for vid0 in D():
		if siege(vid0) and Game.now() - float(D()[vid0].get("siege_t", Game.now())) > SIEGE_HOLD and vid_at(Game.player.global_position, 1.2) != vid0:
			D()[vid0]["kage"] = false
			D()[vid0]["kills"] = 0
			LazyFx.g("ClanFolk").undisperse(vid0)
			Kage.succeed(vid0, "savaşta öldürüldü")
	if not any_down():
		return
	var pp: Vector3 = Game.player.global_position
	for vid in D():
		if not down(vid):
			continue
		var fl = _flag.get(vid)
		var have = fl != null and fl.get_ref() != null
		var near = center(vid).distance_to(pp) < float(Game.village(vid)["r"]) + 400.0
		if near and not have:
			var n = RebuildFlag.new()
			n.vid = vid
			Game.get_tree().current_scene.add_child(n)
			n.global_position = flag_pos(vid)
			_flag[vid] = weakref(n)
		if near and vid_at(pp, 1.0) == vid and not bool(_hinted.get(vid, false)):
			_hinted[vid] = true
			Hud.msg("Köyü yeniden kurmak için Kage binasının yerindeki devrik sancağa git: üstünde altın bir ışık sütunu yükseliyor.", Color(1.0, 0.85, 0.45), 9.0)
		elif not near and have:
			fl.get_ref().queue_free()
			_flag.erase(vid)


static var _hinted := {}
## Sancağın yeri: Kage binasının kapısının önü (2026-11-28: "köyü nereden geri kuruyoruz, bulamadım; Kage binasının oralara koy")
static func flag_pos(vid: String) -> Vector3:
	for it in Interact.items:
		if it is Dictionary and String(it.get("room", "")) in ["hokage", "kage"] and String(it.get("vid", "konoha")) == vid:
			var op: Vector3 = it.get("out", it["pos"])
			var away: Vector3 = op - center(vid)
			away.y = 0.0
			var q: Vector3 = op - (away.normalized() * 9.0 if away.length() > 12.0 else Vector3(0, 0, 9.0))   # kapının köy meydanına bakan önü
			q.y = Game.ground_height(q.x, q.z)
			return q
	return Missions.open_ground(center(vid), 8.0)


class RebuildFlag extends Node3D:
	var vid := ""
	var catch_label := "Köyün mührü"

	func _ready() -> void:
		add_to_group("catchables")
		var b = MB.new()
		var wood = Color(0.32, 0.24, 0.17)
		var cloth = Color(0.55, 0.12, 0.1)
		# devrilmiş sancak direği: kırık kaide + yere yatmış direk + yırtık sancak, yanında taş mühür kaidesi
		b.add("cyl", Vector3(0, 0.25, 0), Vector3(0.5, 0.5, 0.5), Color(0.45, 0.43, 0.4), Vector3.ZERO, 8)
		b.add("cyl", Vector3(0, 0.75, 0), Vector3(0.16, 0.6, 0.16), wood, Vector3(0, 0, deg_to_rad(8.0)), 6)
		b.add("cyl", Vector3(1.9, 0.14, 0.3), Vector3(0.14, 3.6, 0.14), wood, Vector3(0, deg_to_rad(12.0), deg_to_rad(88.0)), 6)
		b.add("box", Vector3(2.6, 0.06, 0.95), Vector3(1.5, 0.03, 1.1), cloth, Vector3(0, deg_to_rad(18.0), 0))
		b.add("box", Vector3(3.2, 0.07, 1.5), Vector3(0.5, 0.03, 0.35), cloth.darkened(0.25), Vector3(0, deg_to_rad(40.0), 0))
		b.add("box", Vector3(-0.9, 0.2, 0.5), Vector3(0.55, 0.4, 0.55), Color(0.5, 0.48, 0.45), Vector3(0, deg_to_rad(25.0), deg_to_rad(6.0)))
		b.add("cyl", Vector3(-0.9, 0.43, 0.5), Vector3(0.3, 0.06, 0.3), Color(0.75, 0.2, 0.15), Vector3(0, 0, deg_to_rad(6.0)), 8)
		var mi = MeshInstance3D.new()
		mi.mesh = b.build(LazyFx.g("Props").toon())
		add_child(mi)
		# uzaktan görünsün: altın ışık sütunu + yazı
		var beam = MeshInstance3D.new()
		var cm = CylinderMesh.new()
		cm.top_radius = 0.35
		cm.bottom_radius = 0.9
		cm.height = 90.0
		cm.radial_segments = 10
		beam.mesh = cm
		var bm = StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.albedo_color = Color(1.0, 0.8, 0.35, 0.3)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(0, 45.0, 0)
		add_child(beam)
		var lb = Label3D.new()
		lb.text = LazyFx.g("Lang").t("Köyü yeniden kur")
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.font_size = 64
		lb.pixel_size = 0.012
		lb.modulate = Color(1.0, 0.85, 0.45)
		lb.outline_size = 14
		lb.position = Vector3(0, 3.2, 0)
		add_child(lb)

	func catch() -> void:
		LazyFx.g("VillageFall").ask_rebuild(vid)
