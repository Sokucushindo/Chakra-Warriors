class_name Friends
extends Node
## Köydeki ninjalarla dostluk/düşmanlık ve takım (sıradan köylülerle değil): klan üyeleri (ClanResident), devriye/antrenman ninjaları.
## [F] -> "Kendini tanıt": adı, klanı, gözleri, rütbesi, ailesi ve görünümü profile kaydedilir.
## Bağ -100..100: sohbet / hediye / dostça düello artırır, laf sokmak ve köyden kaçmak düşürür.
##   ≤-60 Ezeli Düşman, ≤-30 Düşman, <0 Soğuk, <30 Tanıdık, <60 Arkadaş, 60+ Yakın Dost.
## Bağ 40'tan sonra takımına katılır (en fazla 2), kendi klan teknikleriyle seninle savaşır.
## Dinamik yaşam (birkaç dakikada bir): rütbe atlar (Genin -> Chūnin -> Jōnin -> Elit Jōnin), evlenir, çocuğu olur, uzun göreve
## çıkar, yaralanır, ailesinden birini kaybeder... Kırgın ya da yaslı olanlar köyden kaçıp Bingo Kitabı'na girebilir.
## Elit Jōnin dostların Kage bile olabilir (Kage.reign_tick). Köydeyken arada bir yanına uğrarlar. Liste: Tab > Görevler.

const PARTY_MAX := 2
const JOIN_BOND := 55
const TALK_CD := 600.0      # sn (gerçek zaman)
const RETURN_T := 60.0
const DEATH_P := 0.06     # takımdaki dost düşünce kalıcı ölme olasılığı (ölüm nadir)
const RANKS := ["Genin", "Chūnin", "Jōnin", "Elit Jōnin"]
const ROGUE_CLASS := ["C", "B", "A", "S"]


## Gösterilecek rütbe: köylü ninjada köy rütbesi; kaçakta (köyden ayrılmış) köy rütbesi yok -> Nukenin + Bingo Book sınıfı
static func rank_label(f: Dictionary) -> String:
	var rk = clampi(int(f.get("rank", 0)), 0, RANKS.size() - 1)
	if is_rogue(f):
		return "Nukenin (%s-rank)" % ROGUE_CLASS[rk]
	if f.get("anbu", false):
		return "ANBU"   # maskeli Ansatsu Senjutsu Tokushu Butai (Discord bug.png: kendini Genin diye tanıtıyordu)
	return RANKS[rk]
## Kaçak mı: rogue bayrağı ya da köyden kaçmış durumu (eskiden kaçış yalnız status yazıyordu: Chūnin/Jōnin görünüyor,
## köydeki gibi akademi/aile haberleri anlatıyordu)
static func is_rogue(f: Dictionary) -> bool:
	# alın bandı çizik (slashed) olan = köyünü terk etmiş (sığınaktaki ateş başı kaçakları dahil; eski kayıtlar da)
	return bool(f.get("rogue", false)) or String(f.get("status", "")) == "kaçak" or String((f.get("look", {}) as Dictionary).get("band_style", "")) == "slashed"


const NINJA_ROLES := ["patrol", "roof", "guard", "spar", "teacher"]
const ELS := ["katon", "suiton", "fuuton", "doton", "raiton"]
const CHAT := ["Bugün hava güzel, değil mi? Antrenman için ideal.", "Geçen gün pazarda harika bir dango buldum, sana da getiririm.",
	"Köyde senden bahsediyorlar. İyi şeyler, merak etme!", "Çocukken Hokage olmayı hayal ederdim. Sen?", "Sınırda yine hareketlilik varmış... dikkatli ol.",
	"Seninle konuşmak iyi geliyor.", "Bir gün birlikte bir göreve çıkalım!", "Yeni bir teknik mi öğrendin? Göster bakalım!"]
const COLD := ["Ne istiyorsun?", "Meşgulüm.", "Seninle konuşacak havamda değilim.", "Hı."]
const HOSTILE := ["Gözüme görünme.", "Bir gün hesaplaşacağız, unutma.", "Senin gibileri köyden kovmak lazım.", "Yolumdan çekil."]

var members: Array = []    # [{"id", "node", "down"}]
var t := 0.0
var bond_t := 0.0
var life_t := 180.0
var visit_t := 90.0
var visitor: Node = null


static func pr() -> Dictionary:
	return Game.profile


static func all() -> Dictionary:
	var p = pr()
	if p.is_empty():
		return {}
	if not p.has("friends"):
		p["friends"] = {}
	if not p.get("friend_names_v1", false):   # kayıt başına bir kez
		p["friend_names_v1"] = true
		_dedupe(p["friends"])
	return p["friends"]


## Aynı adlı iki tanıdık olmasın (Discord 2026-12-06: iki ayrı "Natsuki Jōnin" yan yana): eski kayıtta sonra tanışılan
## klanlı olana klan adı eklenir, klansıza boşta bir ad verilir. Jinchūriki / mezun / dünya ninjası adları gerçek kimliktir, dokunulmaz.
static func _dedupe(fs: Dictionary) -> void:
	var ids = fs.keys()
	ids.sort_custom(func(a, b): return int(String(a).substr(1)) < int(String(b).substr(1)))
	var seen := {}
	for id in ids:
		var f: Dictionary = fs[id]
		var nm := String(f.get("name", ""))
		if seen.has(nm) and not f.has("beast") and not " " in nm:
			var clan := String(f.get("clan", ""))
			if clan != "":
				f["name"] = "%s %s" % [ClanWorld.clan_name(clan), nm]
			else:
				f["name"] = _free_given(fs, String((f.get("look", {}) as Dictionary).get("gender", "m")) == "f")
			nm = String(f["name"])
		seen[nm] = true


## Tanıdıklarında henüz olmayan bir ad (havuz tükenirse rastgele)
static func _free_given(fs: Dictionary, female: bool) -> String:
	var used := {}
	for id in fs:
		used[String(fs[id].get("name", ""))] = true
	var pool: Array = (ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M).filter(func(g): return not used.has(String(g)))
	if not pool.is_empty():
		return String(pool.pick_random())
	for k in 20:   # yalın adlar tükendi: aile adıyla
		var nm := "%s %s" % [String(Missions.BB_FAMILY.pick_random()), String((ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M).pick_random())]
		if not used.has(nm):
			return nm
	return String((ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M).pick_random())


static func level_name(b: int) -> String:
	if b <= -60:
		return "Ezeli Düşman"
	if b <= -30:
		return "Düşman"
	if b < 0:
		return "Soğuk"
	return "Yakın Dost" if b >= 60 else ("Arkadaş" if b >= 30 else "Tanıdık")


## İlişki etiketi duruma göre: ölmüşse "Öldü" (öldürdüğün kişi "Ezeli Düşman" görünüyordu), hapisteyse "Hapiste"
static func bond_label(f: Dictionary) -> String:
	match String(f.get("status", "")):
		"öldü":
			return "Öldü"
		"hapiste":
			return "Hapiste"
	return level_name(int(f.get("bond", 0)))


static func level_color(b: int) -> Color:
	if b <= -30:
		return Color(1.0, 0.4, 0.35)
	if b < 0:
		return Color(0.85, 0.7, 0.55)
	return Color(0.55, 1.0, 0.7) if b >= 30 else Color(0.85, 0.9, 0.95)


## Köyde, görevde değil, yaralı değil, kaçmamış
static func available(f: Dictionary) -> bool:
	var st = String(f.get("status", ""))
	var now_u := Time.get_unix_time_from_system()
	if not f.get("abducted", false) and float(f.get("away", 0.0)) > now_u + AWAY_MAX:   # kaçırılma dışında hiçbir ayrılış bu kadar sürmez (eski kayıtlardaki günlerce hastane)
		var hosp := in_hospital_raw(f)
		f["away"] = now_u + randf_range(120.0, 300.0)
		if hosp:
			f["inj_away"] = f["away"]
	if now_u < float(f.get("away", 0.0)):
		return false
	if st == "kaçak":
		return Orgs.is_rogue() or f.get("rogue", false)   # köyden kaçan dost yalnız sen de kaçakken; bağışladığın kaçak kampında
	if Orgs.is_rogue() and not is_rogue(f):
		return false   # sen kaçakken köyde kalan dostlar artık dostun değil (çağrılmaz, gelmez, takip listesinde yok)
	# (kaçak tanıdıklar: rogue bayrağı olmasa da çizik bantlı / "kaçak" durumlu herkes — eskiden sığınaktakiler "köyde değil" diyordu)
	return st == ""


static func player_gender() -> String:
	return String(pr().get("look", {}).get("gender", "m"))


## Sevgili / eş (oyuncunun)
static func romance_of(id: String) -> String:
	return String(all().get(id, {}).get("romance", ""))


static func spouse_id() -> String:
	return String(pr().get("spouse", ""))


static func party_ids() -> Array:
	var out = []
	var fs = all()
	for id in fs:
		if fs[id].get("party", false) and available(fs[id]):
			out.append(id)
	return out


static func _ser(look: Dictionary) -> Dictionary:
	var o = {}
	for k in look:
		var v = look[k]
		o[k] = [v.r, v.g, v.b, v.a, "c"] if v is Color else v
	return o


static func look_of(f: Dictionary) -> Dictionary:
	var o = _look_raw(f)
	o["keep_hair"] = true   # tanıdık: saçı her görünüşte aynı (NPC saç ikamesi yok)
	if int(f.get("rank", 0)) < 1:
		o["vest"] = null   # genin chūnin yeleği giymez (yelekli kaynaktan tanışılmış olsa da)
	Aging.dress_person(o, f)   # tanıdıklar da yaşlanır (anne baba senden büyük, kardeş yakın yaşta)
	if String(f.get("wid", "")) != "":   # dünya kaydı olan tanıdık (yetim arkadaşlar): Akatsuki'ye katıldıysa pelerinli
		var wp: Dictionary = WorldPeople.get_p(String(f["wid"]))
		if not wp.is_empty() and WorldAkatsuki.is_member(wp):
			var a := {"look": o}
			WorldAkatsuki.dress(a, wp)
			o = a["look"]
	wear_given(o, f)   # senin verdiğin aksesuarlar (sırt / kafa eşyası) her görünüşünde üstünde
	return o


## Tanıştığın kişinin kendi kıyafet seti (kayıtlı görünüşünde)
static func _raw_set(f: Dictionary) -> String:
	var v = (f.get("look", {}) as Dictionary).get("set_id")
	return "" if v == null else String(v)


static func _look_raw(f: Dictionary) -> Dictionary:
	var o = {}
	var src: Dictionary = f.get("look", {})
	for k in src:
		var v = src[k]
		if v is Array and v.size() == 5 and String(v[4]) == "c":
			o[k] = Color(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
		elif v is String and String(v).begins_with("("):
			o[k] = str_to_var("Color" + v)
		elif v is String and k in ["hair", "skin", "eye", "top", "pants", "hair2", "accent", "lip"] and String(v).length() == 6 and String(v).is_valid_hex_number():
			o[k] = Color.html(String(v))   # evlat edinilen yetimin dünya kaydından gelen metin renk (eski kayıtları da onarır)
		else:
			o[k] = v
	return o


static func log_event(f: Dictionary, text: String) -> void:
	if not f.has("log"):
		f["log"] = []
	f["log"].append(text)
	if (f["log"] as Array).size() > 6:
		f["log"].pop_front()


## En yüksek yakınlığı sakla: yakınlığı DOĞRUDAN düşüren her yer (saldırı, ihanet, ele verme, soygun) önce bunu çağırır.
## Mangekyō bunu okur (closeness): 70'lik dostuna saldırıp öldürünce saldırı anında -100'e inen yakınlık "ezeli düşman"
## sayılıyor, göz uyanmıyordu (kullanıcı 2026-11-22). Kanon: en yakın dostunu kendi elinle öldürmek.
static func keep_peak(f: Dictionary) -> void:
	f["peak"] = maxi(int(f.get("peak", 0)), int(f.get("bond", 0)))


static func add_bond(id: String, n: int, quiet := false) -> void:
	var f: Dictionary = all().get(id, {})
	if f.is_empty():
		return
	var before = level_name(int(f["bond"]))
	if n > 0:
		n = int(round(n * (1.0 + LazyFx.g("Stats").skill(pr(), "charm"))))   # Sosyal: Sohbet Ustası / Karizma
		n = maxi(n, 5)   # 2026-11-30 kullanıcı: "bağ 1-2 geliyor, çok az; en az 5 yap" (her olumlu kazanım)
	keep_peak(f)   # düşmeden önceki yakınlık da sayılır (eskiden yalnız düşmüş değer yazılıyordu)
	f["bond"] = clampi(int(f["bond"]) + n, -100, 100)
	f["peak"] = maxi(int(f.get("peak", 0)), int(f["bond"]))   # en yüksek yakınlık (ihanet/kaçış sonrası da hatırlanır: Mangekyō)
	var after = level_name(int(f["bond"]))
	if after != before:
		Hud.banner(after.to_upper(), "%s ile aranız: %s" % [f["name"], after], level_color(int(f["bond"])))
	elif not quiet:
		Hud.msg("%s: bağ %+d (%d, %s)" % [f["name"], n, int(f["bond"]), after], level_color(int(f["bond"])))


# ------------------------------------------------------------------ konuşma
static func is_ninja(v: Node) -> bool:
	if v is ClanResident:
		return String(v.look.get("age", "adult")) != "child"
	# tanıştığın köy ninjası (ad etiketli) yine ninjadır: eskiden ad verilince ninja sayılmıyordu (kaçağa saldırmıyordu)
	# üniformalı ninja (sokakta yürüyen / sohbet eden genin, chūnin, jōnin) da ninjadır: kan alarmında köylü gibi kaçıyordu (2026-11-29)
	if not v.interior and String(v.get("oarch")) in ["genin", "chunin", "jonin", "guard", "anbu"]:
		return true
	# dünyanın gerçek ninjası (WorldPeople) ya da alın bandı takan: ninjadır (sokakta yürüyen jōnin / chūnin sivil sayılıp kaçıyordu)
	if not v.interior and (String(v.get_meta("world_person", "")) != "" or (v.look is Dictionary and v.look.get("band") != null and String(v.look.get("band_style", "head")) != "none" and String(v.look.get("age", "adult")) != "child")):
		return true
	return v.role in NINJA_ROLES and not v.interior and (v.display_override == "" or v.has_meta("friend_id"))


## Köylüye / klan üyesine [F]: konuşma seçenekleri (Villager.talk, ClanResident.talk)
static func options_for(v: Node) -> Array:
	if pr().is_empty():
		return []
	var id = String(v.get_meta("friend_id", ""))
	if id != "" and all().has(id):
		return _friend_opts(id, v)
	if v.has_meta("act_fid"):   # birlikte yemekte / yürüyüşte olduğun arkadaş: tanışma yok, yalnız birkaç söz
		var af: Dictionary = all().get(String(v.get_meta("act_fid")), {})
		if not af.is_empty() and v.has_method("say"):
			v.say(LazyFx.g("Talk").hello(af), 4.0)
		return []
	if v.has_meta("grad_id"):
		return [{"label": "Kendini tanıt (yeni mezun)", "cb": func(): _meet_grad(v)}]
	if v.role == "teacher" and v.interior:
		return _teacher_opts()
	if v.has_meta("kage_vid") and String(v.get_meta("kage_vid")) == Progress.home():
		return _kage_teach_opts()
	if v.has_meta("school_kid"):
		return LazyFx.g("SchoolVisit").opts(v)   # akademi avlusundaki çocuğun
	if String(v.role) == "kid" and v.interior:
		return HomeLife.kid_opts(v)   # kendi çocuğun: dersler, oyun
	if v.has_meta("world_person"):
		return [{"label": "Kendini tanıt", "cb": func(): WorldDay.meet(v)}]   # dünya ninjası: gerçek kimliğiyle tanışılır
	if not is_ninja(v):
		return []   # sıradan köylüler, çocuklar, özel kişiler (Kage, hocalar) dost/takım olmaz
	return [{"label": "Kendini tanıt", "cb": func(): _meet(v)}]


## Kulağı Delik (Sosyal): köylü gerçek bir yer söyler ve haritada işaretlenir; yoksa sıradan dedikodu
static func _gossip_tip(nm: String) -> void:
	if not LazyFx.g("Stats").has_unlock(pr(), "gossip") or Game.player == null:
		Hud.dialog(nm, String(RUMORS.pick_random()), [])
		return
	var pm = Game.to_map(Game.player.global_position)
	var cands = Game.pois.filter(func(q): return String(q.get("t", "")) in ["ruin", "camp", "shrine", "onsen", "monument", "bandit"] 		and Vector2(float(q["x"]), float(q["y"])).distance_to(pm) < 6000.0)
	if cands.is_empty():
		Hud.dialog(nm, String(RUMORS.pick_random()), [])
		return
	var q: Dictionary = cands.pick_random()
	var lines = {"ruin": "Eski bir harabede hâlâ açılmamış sandıklar varmış diyorlar.", "camp": "Yol üstünde haydutlar kamp kurmuş, kervanlar korkuyor.",
		"bandit": "Yol üstünde haydutlar kamp kurmuş, kervanlar korkuyor.", "shrine": "Ormandaki eski tapınakta tuhaf ışıklar görülmüş.",
		"onsen": "Dağdaki kaplıcanın suyu yaraları kapatırmış.", "monument": "Eski bir anıtın dibinde bir şey gömülüymüş."}
	var at = Game.from_map(Vector2(float(q["x"]), float(q["y"])))
	at.y = float(q.get("g", Game.ground_height(at.x, at.z)))
	pr()["waypoint"] = [at.x, at.y, at.z, String(q.get("name", "Söylenti"))]
	pr()["track"] = "waypoint"
	Hud.dialog(nm, "%s Yeri: %s." % [lines.get(String(q["t"]), "Bir şeyler dönüyor oralarda."), String(q.get("name", "?"))], [])
	Hud.msg("Haritada işaretlendi: %s" % q.get("name", "Söylenti"), Color(0.8, 0.95, 1.0))


## Herhangi bir köylüyle kısa sohbet: köyde neler oluyor, yol tarifi, hal hatır (tek taraflı diyalog olmasın)
static func small_talk(v: Node) -> Array:
	if pr().is_empty() or v.get("interior"):
		return []
	var nm = String(v.get("display")) if v.get("display") else "Köylü"
	var opts = []
	opts.append({"label": "Köyde neler oluyor?", "cb": func():
		Hud.dialog(nm, LazyFx.g("Talk").village_news(), [
			{"label": "İlginç, sağ ol.", "cb": func(): pass},
			{"label": "Başka ne duydun?", "cb": func(): _gossip_tip(nm)}])})
	opts.append({"label": "Buralarda yemek/konaklama nerede?", "cb": func():
		var best = {}
		var bd = 1500.0
		for it in Interact.items:
			if String(it.get("kind", "")) in ["ramen", "inn", "inn_sleep"] or (String(it.get("kind", "")) == "enter" and String(it.get("room", "")) in ["teahouse", "bbq", "inn"]):
				if it.get("interior", false):
					continue
				var d = Game.player.global_position.distance_to(it["pos"])
				if d < bd:
					bd = d
					best = it
		if best.is_empty():
			Hud.dialog(nm, "Bu civarda bilmiyorum, kusura bakma.", [])
			return
		var p: Vector3 = best["pos"]
		Game.profile["waypoint"] = [p.x, p.y, p.z, "Yemek / konaklama"]
		Game.profile["track"] = "waypoint"
		Hud.dialog(nm, "Şuradan dümdüz git, %d adım kadar. Haritana işaretledim." % int(bd), [])})
	opts.append({"label": "Kolay gelsin.", "cb": func(): Hud.dialog(nm, (["...Sağ ol. Sen buralı değilsin, değil mi?", "Alnındaki çizik... Ben bir şey görmedim, tamam mı?", "Kolay gelsin. Muhafızlar dolaşıyor, bilesin."] if Orgs.is_rogue() else ["Sana da ninja! Dikkatli ol.", "Sağ ol evlat.", "Köyümüzü koruduğunuz için teşekkürler."]).pick_random(), [])})   # kaçağa "köyümüzü koruduğun için" denmez
	return opts


## Sabit yerdeki NPC'ler (kapı nöbetçisi, hoca, klan sakini) bölgeye her girişte yeniden kurulur: konumları kalıcı anahtar
static func site_key(p: Vector3) -> String:
	return "%d:%d" % [roundi(p.x), roundi(p.z)]


## Bu sabit yerde tanıştığın biri varsa (köyde, sağ, kaçmamış): kimliği
static func at_site(key: String) -> String:
	var fs = all()
	for id in fs:
		var f: Dictionary = fs[id]
		if String(f.get("site", "")) == key and String(f.get("status", "")) == "" and not f.get("party", false) and String(f.get("kage", "")) == "":
			if _on_stage(String(id)):
				continue   # zaten sahnede (yuvasında, takımda ya da sana saldırıyor): yuva onu ikinci kez doğurmaz
			return String(id)
	return ""


## Bu tanıdık şu an dünyada bir bedenle var mı (köylü, klan sakini ya da düşmana dönmüş hali). 2026-12-16 Discord:
## köy alarmı Uchiha bölgesindeki babayı düşmana çeviriyor, boşalan yuva onu yeniden doğuruyor, alarm onu da çeviriyordu:
## 20+ "baba" (Sharingan çiftliği).
static func _on_stage(id: String) -> bool:
	var tree := Game.get_tree()
	for gname in ["talkers", "fighters"]:
		for n in tree.get_nodes_in_group(gname):
			if is_instance_valid(n) and not n.is_queued_for_deletion() and (String(n.get_meta("friend_id", "")) == id or String(n.get_meta("slain_fid", "")) == id):
				if n.has_method("is_dead") and n.is_dead():
					continue
				return true
	return false


## Başındaki isim etiketi: ad + rütbe, bağ rengiyle
static func tag(v: Node) -> void:
	var id = String(v.get_meta("friend_id", ""))
	if id == "" or not all().has(id) or not v.has_method("set_name_tag"):
		return
	var f: Dictionary = all()[id]
	v.set_name_tag("%s\n%s" % [f["name"], rank_label(f)], level_color(int(f["bond"])).lerp(Color.WHITE, 0.3))


## Selamlama (bağa ve son habere göre)
static func greeting(id: String) -> String:
	var f: Dictionary = all()[id]
	var b = int(f["bond"])
	var kk = LazyFx.g("KinTalk").key(f)   # anne / baba / kardeş arkadaş gibi konuşmaz
	if kk != "" and b < 0 and not is_rogue(f):
		return LazyFx.g("KinTalk").hello(kk, String(pr().get("name", "")), true)
	if b <= -30:
		return HOSTILE.pick_random()
	if b < 0:
		return COLD.pick_random()
	if is_rogue(f) and not f.get("rogue", false):   # eski kayıt: kaçmış ama bayrağı yok -> köy haberi kalmasın
		f["rogue"] = true
		f["news"] = ""
	var news = String(f.get("news", ""))
	if news != "":
		f["news"] = ""
		return news
	if is_rogue(f):
		return LazyFx.g("Talk").rogue_hello(f)
	return LazyFx.g("Talk").hello(f)   # ilişkiye (aile, eş, sevgili, çocuk, öğrenci, hoca, takım, dost) ve gerçek duruma göre


## Kişilik: sohbet konusu ve hediyeye tepkiyi belirler (3 sohbetten sonra öğrenirsin)
const TRAITS := {
	"ciddi": {"like": ["antrenman"], "hate": ["şaka", "dedikodu"], "desc": "Ciddi — antrenmandan konuşmayı sever, şakadan hoşlanmaz"},
	"neşeli": {"like": ["şaka", "dedikodu"], "hate": [], "desc": "Neşeli — şakaya ve köy dedikodusuna bayılır"},
	"utangaç": {"like": ["aile"], "hate": ["dedikodu", "övgü"], "desc": "Utangaç — ailesinden söz etmeyi sever, övülünce kızarır"},
	"gururlu": {"like": ["övgü", "antrenman"], "hate": ["şaka"], "desc": "Gururlu — övülmeyi ve güç konuşmayı sever"},
	"sıcakkanlı": {"like": ["aile", "şaka"], "hate": [], "desc": "Sıcakkanlı — herkesle iyi geçinir, aile sohbetini sever"},
	"alaycı": {"like": ["dedikodu"], "hate": ["övgü", "aile"], "desc": "Alaycı — dedikoduya bayılır, duygusal laflardan hoşlanmaz"},
}
const TOPICS := [["antrenman", "Antrenmandan, tekniklerden konuş"], ["aile", "Ailesini sor"], ["şaka", "Şaka yap"], ["dedikodu", "Köy dedikodusu anlat"], ["övgü", "Onu öv"]]
const REPLIES := {"like": ["Haha, tam da bunu konuşmak istiyordum!", "Seninle konuşmak gerçekten iyi geliyor.", "Beni iyi tanıyorsun."],
	"neutral": ["Hmm, olabilir.", "Anlıyorum.", "İlginç."], "hate": ["...Bunu konuşmasak?", "Pek hoşuma gitmedi bu.", "Ciddi misin?"]}
## Hediyeler: [ad, fiyat]; herkes birini sever, birinden hoşlanmaz
## Konuşmanın ikinci yarısı: dostun sözü ve senin cevap seçeneklerin [üslup, söz]
## Kaçak ninjanın sözleri: köyden ayrılmış, saklanan, av ninjalarından kaçan biri (köy hayatı/akademi/aile haberi yok)
const ROGUE_CHAT := ["Sesini alçak tut. Bu yolda av ninjaları dolaşıyor.", "Bandımı çizdiğim gün geri dönüş yolunu da çizdim.",
	"Bingo Kitabı'nda yüzüm biraz daha yaşlı çizilmiş. Hah.", "Sığınakta ateş yakmıyorum artık; duman ele veriyor.",
	"Eski köyümün kokusunu bazen rüzgârda alıyorum. Geçiyor sonra.", "Simsar yine iş buldu. Kimin kanı, sormadım."]
const ROGUE_TOPIC_TALK := {
	"antrenman": ["Kaçakken antrenman başka: kimse seni izlemiyor, kimse de düzeltmiyor. Hatan seni ilk kavgada öldürür.",
		[["destek", "Yine de hâlâ ayaktasın."], ["dürüst", "O yüzden dikkatsiz olamazsın."], ["şaka", "Hocasız da iyi gidiyorsun ama."]]],
	"aile": ["Ailem mi? Kaçtığım gün benim adımı ağızlarına almamaya yemin ettiler. Belki doğrusu da buydu.",
		[["dinle", "Anlat, dinliyorum."], ["destek", "Belki bir gün affederler."], ["dürüst", "Seçimini sen yaptın."]]],
	"şaka": ["Ödülüm arttı, biliyor musun? Artık beni teslim edip zengin olabilirsin. ...Şaka. Değil mi?",
		[["şaka", "Fiyatın daha düşük olsa düşünürdüm!"], ["dinle", "Merak etme."], ["dürüst", "Böyle şeylerle şaka yapma."]]],
	"dedikodu": ["Yeraltında söylenti var: bir örgüt kuyruklu canavarların peşindeymiş. İkişer ikişer geziyorlarmış.",
		[["şaka", "Sen de katılsana, kıyafetleri güzelmiş."], ["dürüst", "Uzak dur onlardan."], ["dinle", "Başka ne duydun?"]]],
	"övgü": ["Övgü mü? Benim gibi birine? ...Garip bir insansın.",
		[["övgü", "Ciddiyim, güçlüsün."], ["destek", "Herkes geçmişinden ibaret değil."], ["şaka", "Tamam, şımarma."]]],
}
## Kişiliğe göre sevilen / sevilmeyen cevap üslubu
const STYLE_TASTE := {
	"ciddi": {"like": ["dürüst", "dinle"], "hate": ["şaka"]}, "neşeli": {"like": ["şaka", "destek"], "hate": ["dürüst"]},
	"utangaç": {"like": ["dinle", "destek"], "hate": ["şaka"]}, "gururlu": {"like": ["övgü", "destek"], "hate": ["dürüst"]},
	"sıcakkanlı": {"like": ["destek", "dinle"], "hate": []}, "alaycı": {"like": ["şaka", "dürüst"], "hate": ["övgü"]},
}
const STYLE_REACT := {"like": ["Ha! Tam da bunu duymak istiyordum.", "Seninle konuşmak gerçekten iyi geliyor.", "İşte bu yüzden seninle takılıyorum."],
	"ok": ["Hmm... olabilir.", "Haklı olabilirsin.", "Bunu düşüneceğim."],
	"hate": ["...Peki. Bunu söylemene gerek yoktu.", "Tch. Hiç komik değil.", "Bunu senden beklemezdim."]}
## Köylülerle sohbet: köyde neler oluyor
const RUMORS := ["Kage Kulesi'nde bu hafta çok hareket var, bir şeyler dönüyor.", "Sınırda av ninjaları görülmüş. Kaçaklar ormanda saklanıyormuş.",
	"Ichiraku tarzı tezgâh yeni bir tarif denemiş, sıra kapıya kadar.", "Akademide bu dönem çok yetenekli bir öğrenci varmış, herkes ondan bahsediyor.",
	"Yol hanında gece kapüşonlu biri oturuyormuş. Kimse yüzünü görmemiş.", "Geçen gece mezarlıkta tütsü yanıyordu. Biri yine birini kaybetmiş.",
	"Tüccarlar kervan yolunda haydutlardan şikâyetçi. Görev panosuna iş düşer yakında.", "Kuzeydeki çiftliklerde hasat bu yıl iyi, şenlik yapılacakmış."]


const GIFTS := [["Dango kutusu", 60], ["Kunai takımı", 160], ["Eski parşömen", 260], ["Çiçek demeti", 40], ["Ramen kuponu", 90], ["Sake", 120]]
const GIFT_CD := 1800.0
const TRAIN_CD := 1200.0


static func _ensure_persona(f: Dictionary) -> void:
	if not f.has("trait"):
		f["trait"] = TRAITS.keys().pick_random()
		var gs = range(GIFTS.size())
		gs.shuffle()
		f["gift_like"] = gs[0]
		f["gift_hate"] = gs[1]
		f["talks"] = 0
	if not f.has("loyalty"):
		# herkes iyi değildir ama çoğu iyidir: ~%6'sı gizlice hain ruhlu (eskiden %20: "herkes hain oldu")
		f["loyalty"] = randi_range(5, 30) if randf() < 0.06 else randi_range(40, 100)
		f["loyalty_v2"] = true
		f["ambition"] = LazyFx.g("FriendPlots").AMBITIONS.pick_random()
		f["love"] = 0
	# eski kayıtlar (%20 hain oranıyla zar atılmış): bir kez yeniden zar — yeni oranla
	if not f.get("loyalty_v2", false):
		f["loyalty_v2"] = true
		if int(f.get("loyalty", 50)) < 30 and randf() > 0.3:
			f["loyalty"] = randi_range(40, 100)
	# takım hocası (Akademi'nin atadığı jōnin) gizli hain olamaz: kötü plan/hırsızlık/ihbar/arkadan saldırı/kaçış onu seçmez.
	# Eski kayıtlarda sadakati düşük gelip bu yüzden Düşman'a dönmüş hoca bir kez onarılır.
	if String(f.get("role", "")) == "teacher":
		if int(f.get("loyalty", 50)) < 65:
			f["loyalty"] = randi_range(65, 100)
		if not f.get("teacher_fix", false):
			f["teacher_fix"] = true
			if int(f.get("bond", 0)) < 10 and not f.get("rogue", false):
				f["bond"] = 10
				f.erase("plot")


static func trait_known(f: Dictionary) -> bool:
	return int(f.get("talks", 0)) >= 3


## Oyuncunun rütbesi (0 Akademi, 1 Genin, 2 Chūnin, 3 Jōnin...) dostun rütbesinden düşükse takıma girmez
static func rank_ok(f: Dictionary) -> bool:
	return LazyFx.g("Gear").eff_rank(pr()) >= int(f.get("rank", 0))   # kaçakta Bingo sınıfı eşdeğer rütbe


static func _friend_opts(id: String, v: Node) -> Array:
	var f: Dictionary = all()[id]
	if v != null and (v.get_meta("bedside", false) or v.get_meta("captive", false)):
		return LazyFx.g("KinDrama").opts(id, v)   # hastanede yatan / bağlı tutulan yakın: gündelik seçenekler çıkmaz
	_ensure_persona(f)
	var b = int(f["bond"])
	var opts = []
	var now = Time.get_unix_time_from_system()
	var can_talk = now - float(f.get("last_talk", 0.0)) >= TALK_CD
	if f.get("rogue", false) and String(f.get("status", "")) == "kaçak":
		opts.append_array(LazyFx.g("RogueBonds").options(id))   # kaçak dostun kendi işleri (kamp ateşi, sake, ortak iş, geçmişi, sonlar)
	opts.append_array(LazyFx.g("Kin").opts(id, v))   # baban / annen / kardeşin
	opts.append_array(LazyFx.g("KinDrama").opts(id, v))   # hastanede yatan yakın: başucu
	opts.append_array(LazyFx.g("Legacy").opts(id, v))   # mezun çocuğun: yolunu ona bırak
	if f.get("child", false) and String(f.get("status", "")) == "":
		opts.append({"label": "Sana bir teknik öğreteyim... (Güç %d)" % int(f.get("pupil_lv", 6)), "cb": func(): PupilSquad._teach_menu(id)})
	opts.append_array(PupilSquad.options(id))   # öğrencin: göreve götür / teknik öğret / gelişimi
	opts.append_array(LazyFx.g("FriendPlots").option(id))
	if String(f.get("squad_key", "")) == "sensei" and String(f.get("status", "")) == "" and int(pr().get("rank", 0)) == 1:
		opts.append({"label": "Görev var mı, hocam?", "cb": func(): LazyFx.g("GeninSquad").request_mission()})
		opts.append({"label": "Bana bir teknik öğretir misin?", "cb": func():
			var sqn = (Engine.get_main_loop() as SceneTree).current_scene.find_child("GeninSquad", true, false)
			if sqn and sqn.has_method("_lesson_menu"):
				sqn._lesson_menu()})
	if b < 0:
		if can_talk:
			opts.append({"label": "Özür dile, arayı düzelt", "cb": func():
				f["last_talk"] = Time.get_unix_time_from_system()
				var ok = randf() < (0.6 if b > -60 else 0.25)
				Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "sorry_ok" if ok else "sorry_no"), [])
				add_bond(id, 8 if ok else 0)})
	elif can_talk:
		opts.append({"label": "Sohbet et...", "cb": func(): _topic_dialog(id)})
	if now - float(f.get("last_gift", 0.0)) >= GIFT_CD:
		opts.append({"label": "Hediye ver...", "cb": func(): _gift_dialog(id)})
	if b >= 0 and f.get("ninja", true):
		opts.append({"label": "Silah ver...", "cb": func(): weapon_dialog(String(f["name"]), f, func(): _rearm(id))})
		opts.append({"label": "Aksesuar ver...", "cb": func(): accessory_dialog(String(f["name"]), f, func(): _rearm(id))})
	var rogue = f.get("rogue", false) and String(f.get("status", "")) == "kaçak"   # kaçak köye giremez: köy içi etkinlikler yok
	if b >= 15 and now - float(f.get("last_train", 0.0)) >= TRAIN_CD and not rogue:
		opts.append({"label": "Antrenman alanına gidip idman yapalım", "cb": func(): begin_activity(id, "train")})
	if b >= 25 and now - float(f.get("last_meal", 0.0)) >= TRAIN_CD and not rogue:
		opts.append({"label": "Birlikte yemeğe gidelim (150 Ryō)", "cb": func():
			if int(pr().get("ryo", 0)) < 150:
				Hud.msg("Yeterli Ryō yok.", Color(1, 0.5, 0.4))
				return
			begin_activity(id, "meal")})
	if b > -60:
		opts.append({"label": "Laf sok / kışkırt", "cb": func():
			Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "provoke"), [])
			add_bond(id, -14)})
	opts.append_array(_romance_opts(id))
	opts.append_array(LazyFx.g("BeastTransfer").friend_options(id, f))   # mühür kabındaki canavarı içine mühürle
	if f.get("pupil", false):
		pass   # öğrencin zaten senin takımın (görevlere PupilSquad ile gelir)
	elif f.get("party", false):
		opts.append({"label": "Takımdan ayrıl (köyde bekle)", "cb": func(): set_party(id, false)})
	elif b >= JOIN_BOND and rank_ok(f):
		opts.append({"label": "Takımıma katıl", "cb": func():
			if set_party(id, true) and v != null and is_instance_valid(v) and v.has_method("vanish"):
				v.vanish()})
	elif b >= JOIN_BOND:
		opts.append({"label": "Takım (o bir %s, sen henüz değilsin)" % rank_label(f), "cb": func():
			Hud.msg("%s: \"Bir %s rütbesi daha düşük birinin peşinden gitmez. Rütbe atla, sonra konuşuruz.\"" % [f["name"], rank_label(f)], Color(0.9, 0.85, 0.6))})
	elif b >= 0:
		opts.append({"label": "Takım (bağ %d gerekir, şu an %d)" % [JOIN_BOND, b], "cb": func():
			Hud.msg("%s seni daha iyi tanımak istiyor: doğru konuları konuş, sevdiği hediyeyi bul, birlikte antrenman yap." % f["name"], Color(0.9, 0.85, 0.6))})
	return opts


## Sohbet: konu seç; kişiliğine uyan konu bağı artırır, uymayan düşürür
static func _topic_dialog(id: String) -> void:
	var f: Dictionary = all()[id]
	var opts = []
	var kk = LazyFx.g("KinTalk").key(f) if not is_rogue(f) else ""
	for tp in TOPICS:
		var key = String(tp[0])
		opts.append({"label": String(LazyFx.g("KinTalk").LABEL[kk][key]) if kk != "" else (tp[1] if is_rogue(f) else LazyFx.g("Talk").label(f, key, tp[1])), "cb": func():
			f["last_talk"] = Time.get_unix_time_from_system()
			f["talks"] = int(f.get("talks", 0)) + 1
			var tr: Dictionary = TRAITS[f["trait"]]
			var kind = "like" if key in tr["like"] else ("hate" if key in tr["hate"] else "neutral")
			var txt = (LazyFx.g("KinTalk").REPLY[kk] if kk != "" else REPLIES)[kind].pick_random()
			if int(f["talks"]) == 3:
				txt += "\n\n(Onu artık daha iyi tanıyorsun: %s)" % tr["desc"]
			add_bond(id, {"like": 5, "neutral": 3, "hate": -5}[kind], true)   # 2026-11-30 kullanıcı: "bağ 1-2 geliyor, çok az, 5 yap"
			if kind == "hate":
				Hud.dialog(String(f["name"]), txt, [])
				return
			# dost konuyu açar, sen cevap verirsin: kişiliğine göre hoşuna gider ya da gitmez
			var tk: Array = LazyFx.g("Talk").rogue_topic(f, key) if is_rogue(f) else (LazyFx.g("Talk").kin_topic(f, kk, key) if kk != "" else LazyFx.g("Talk").topic(f, key))
			var ropts = []
			for r in tk[1]:
				var style = String(r[0])
				var said = String(r[1])
				ropts.append({"label": said, "cb": func():
					var ts: Dictionary = STYLE_TASTE.get(String(f["trait"]), {})
					var res = "like" if style in ts.get("like", []) else ("hate" if style in ts.get("hate", []) else "ok")
					add_bond(id, {"like": 5, "ok": 3, "hate": -2}[res])
					Hud.dialog(String(f["name"]), String((LazyFx.g("KinTalk").REACT[kk] if kk != "" else STYLE_REACT)[res].pick_random()), [])})
			Hud.dialog(String(f["name"]), "%s\n\n%s" % [txt, tk[0]], ropts)})
	Hud.dialog(String(f["name"]), "Ne hakkında konuşalım?" + (("\n(%s)" % TRAITS[f["trait"]]["desc"]) if trait_known(f) else ""), opts)


## Silah ver (2026-12-08 Discord): çantandaki (kuşanılmamış) bir silahı takım arkadaşına / örgüt üyesine verirsin; o silahı taşır ve
## onunla dövüşür (NPC silah kuralları oyuncuyla aynı: Gear.weapon_of). Eşya çantandan çıkar, istersen geri alırsın.
## holder: dost kaydı ya da dünya kişisi (WorldPeople); "weapon" alanı ikisinde de silahı belirler.
static func weapon_dialog(who: String, holder: Dictionary, after: Callable) -> void:
	var L = LazyFx.g("Lang")
	var p := pr()
	var opts := []
	for g in p.get("gear", []):
		var gid := String(g.get("id", ""))
		if not Gear.item(gid).has("weapon") or Gear.is_equipped(p, g):
			continue
		var gg: Dictionary = g
		opts.append({"label": String(Gear.item(gid).get("name", gid)), "cb": func():
			_weapon_back(holder)
			(p["gear"] as Array).erase(gg)
			if not holder.has("weapon_prev"):
				holder["weapon_prev"] = holder.get("weapon", "")
			holder["given_wpn"] = gg
			holder["weapon"] = String(gg["id"])
			Hud.msg(L.t("%s artık %s taşıyor.") % [who, L.t(String(Gear.item(String(gg["id"])).get("name", "")))], Color(0.7, 0.95, 0.8))
			after.call()})
	if holder.has("given_wpn"):
		opts.append({"label": L.t("Verdiğin silahı geri al (%s)") % L.t(String(Gear.item(String(holder["given_wpn"].get("id", ""))).get("name", ""))), "cb": func():
			_weapon_back(holder)
			Hud.msg(L.t("Silahını geri aldın."), Color(0.8, 0.85, 0.9))
			after.call()})
	var txt: String = L.t("Çantandaki silahlardan birini ver; onu taşır ve onunla dövüşür. Kuşandığın silah verilemez.") if opts.size() > (1 if holder.has("given_wpn") else 0) else L.t("Çantanda verebileceğin bir silah yok (kuşandığın silah verilemez).")
	Hud.dialog(who, txt, opts)


## Verilen silah çantana döner, kişi eski silahına döner
static func _weapon_back(holder: Dictionary) -> void:
	if not holder.has("given_wpn"):
		return
	(pr()["gear"] as Array).append(holder["given_wpn"])
	holder.erase("given_wpn")
	var prev := String(holder.get("weapon_prev", ""))
	holder.erase("weapon_prev")
	if prev == "":
		holder.erase("weapon")
	else:
		holder["weapon"] = prev


## Aksesuar ver (silah verme ile aynı akış): çantandaki kuşanılmamış sırt / kafa eşyasını (kabak, küp, parşömen, maske, şapka...)
## verirsin; üstünde taşır. Altı Yol hazinesi gibi "sahip olunan araç" ise onun tekniğini de kullanır (oyuncuyla aynı şart).
## Yuva başına bir eşya; aynı yuvaya yenisini verince eskisi çantana döner, istersen geri alırsın.
const GIVE_ACC_SLOTS := ["sirt", "kafa"]


static func acc_slot(gid: String) -> String:
	for s in GIVE_ACC_SLOTS:
		if Gear.fits(gid, s):
			return s
	return ""


static func accessory_dialog(who: String, holder: Dictionary, after: Callable) -> void:
	var L = LazyFx.g("Lang")
	var p := pr()
	var opts := []
	for g in p.get("gear", []):
		var gid := String(g.get("id", ""))
		var sl := acc_slot(gid)
		if sl == "" or Gear.is_equipped(p, g) or bool(g.get("_tmp", false)):
			continue
		var gg: Dictionary = g
		opts.append({"label": String(Gear.item(gid).get("name", gid)), "cb": func():
			_acc_back(holder, sl)
			(p["gear"] as Array).erase(gg)
			if not holder.has("given_acc"):
				holder["given_acc"] = {}
			holder["given_acc"][sl] = gg
			Hud.msg(L.t("%s artık %s taşıyor.") % [who, L.t(String(Gear.item(String(gg["id"])).get("name", "")))], Color(0.7, 0.95, 0.8))
			after.call()})
	var n_back := 0
	for sl in (holder.get("given_acc", {}) as Dictionary).keys():
		var ssl := String(sl)
		n_back += 1
		opts.append({"label": L.t("Verdiğin eşyayı geri al (%s)") % L.t(String(Gear.item(String(holder["given_acc"][ssl].get("id", ""))).get("name", ""))), "cb": func():
			_acc_back(holder, ssl)
			Hud.msg(L.t("Eşyanı geri aldın."), Color(0.8, 0.85, 0.9))
			after.call()})
	var txt: String = L.t("Çantandaki sırt ya da kafa eşyalarından birini ver; üstünde taşır. Kuşandığın eşya verilemez.") if opts.size() > n_back else L.t("Çantanda verebileceğin bir aksesuar yok (kuşandığın eşya verilemez).")
	Hud.dialog(who, txt, opts)


## Verilen aksesuar çantana döner
static func _acc_back(holder: Dictionary, slot: String) -> void:
	var ga: Dictionary = holder.get("given_acc", {})
	if not ga.has(slot):
		return
	(pr()["gear"] as Array).append(ga[slot])
	ga.erase(slot)
	if ga.is_empty():
		holder.erase("given_acc")


## Verilen aksesuarları görünüşe giydirir (oyuncudaki Gear.apply_look ile aynı yuva kuralı: renk, setin kendi başlığı)
static func wear_given(L: Dictionary, holder: Dictionary) -> void:
	var ga: Dictionary = holder.get("given_acc", {})
	for s in ga:
		var g: Dictionary = ga[s]
		var it: Dictionary = Gear.item(String(g.get("id", "")))
		if it.is_empty():
			continue
		if String(s) == "kafa" and L.get("set_id") != null and Gear.has_set_head(String(L["set_id"])):
			continue   # set kendi başlığını getirir: kafa eşyası görünmez (oyuncuyla aynı)
		var lk: Dictionary = it.get("look", {})
		var c1 := Color.html(String(g.get("c1", "ffffff")))
		for k in lk:
			L[k] = lk[k]
		match String(it.get("slot", "")):
			"sirt":
				L["backc"] = c1
			"yuz":
				L["facegear"] = c1
			"kafa":
				if String(lk.get("band_style", "none")) != "none":
					L["band"] = c1
					L["band_wear"] = "alin"
				if lk.has("head_style"):
					L["headgear"] = c1
					if lk["head_style"] == "bandana":
						L["band"] = c1


## Verilen araç "sahip olunan araç" tekniği taşıyorsa (Kōkinjō, Benihisago, Kohaku no Jōhei) dövüşte onu kullanır:
## düşmandaki "own:" şartıyla aynı kural (Enemy: arch.owns)
static func arm_given(a: Dictionary, holder: Dictionary) -> void:
	var ga: Dictionary = holder.get("given_acc", {})
	if ga.is_empty():
		return
	var owns: Array = (a.get("owns", []) as Array).duplicate()
	var js: Array = (a.get("jutsu", []) as Array).duplicate()
	for s in ga:
		var gid := String(ga[s].get("id", ""))
		if gid == "" or gid in owns:
			continue
		owns.append(gid)
		for jid in Data.jutsu:
			if String(Data.jutsu[jid].get("need", "")) == "own:" + gid and not jid in js:
				js.append(jid)
	a["owns"] = owns
	a["jutsu"] = js


## Bu eşya bir dostunda / dünya kişisinde mi (verilmiş silah ya da aksesuar)?
static func given_away(id: String) -> bool:
	for src in [all(), WorldPeople.all()]:
		for k in src:
			var h = src[k]
			if not h is Dictionary:
				continue
			if String((h.get("given_wpn", {}) as Dictionary).get("id", "")) == id:
				return true
			var ga: Dictionary = h.get("given_acc", {})
			for s in ga:
				if String(ga[s].get("id", "")) == id:
					return true
	return false


## Silahı değişen takım arkadaşı yanındaysa yeni silahıyla yeniden kurulur
static func _rearm(id: String) -> void:
	var fi := inst()
	if fi == null:
		return
	for m in fi.members:
		if String(m["id"]) == id and m.get("node") != null and is_instance_valid(m["node"]):
			var at: Vector3 = (m["node"] as Node3D).global_position
			(m["node"] as Node).queue_free()
			var n = fi._spawn(id)
			if n is Node3D:
				n.global_position = at
			m["node"] = n


## Hediye: seç ve ver; sevdiği hediye çok, sevmediği eksi
static func _gift_dialog(id: String) -> void:
	var f: Dictionary = all()[id]
	var opts = []
	for gi in GIFTS.size():
		var g: Array = GIFTS[gi]
		var idx = gi
		var known = int(f.get("gift_known", -1)) == idx
		opts.append({"label": "%s (%d Ryō)%s" % [g[0], int(g[1]), "  ♥ sever" if known else ""], "cb": func():
			if int(pr().get("ryo", 0)) < int(g[1]):
				Hud.msg("Yeterli Ryō yok.", Color(1, 0.5, 0.4))
				return
			Progress.add_ryo(-int(g[1]))
			var tnow = Time.get_unix_time_from_system()
			f["last_gift"] = tnow
			var recent: Array = (f.get("gift_times", []) as Array).filter(func(x): return tnow - float(x) < 7200.0)
			recent.append(tnow)
			f["gift_times"] = recent
			var bnd = int(f["bond"])
			if recent.size() > 3:
				Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "gift_spam"), [])
				add_bond(id, -3)
				return
			var mult = [1.0, 1.0, 0.5, 0.25][recent.size() - 1]
			if idx == int(f["gift_like"]):
				f["gift_known"] = idx
				Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "gift_like", String(g[0])), [])
				add_bond(id, maxi(1, int((10 if bnd >= 0 else 6) * mult)))
				f["love"] = mini(100, int(f.get("love", 0)) + maxi(5, int(4 * mult)))
			elif idx == int(f["gift_hate"]):
				Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "gift_hate", String(g[0])), [])
				add_bond(id, -4)
			else:
				Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "gift_ok" if bnd >= 0 else "gift_cold", String(g[0])), [])
				add_bond(id, maxi(0, int(5 * mult)))})
	Hud.dialog(String(f["name"]), "(Hangi hediyeyi vereceksin? Her hediyeden sonra bir süre beklemelisin.)", opts)


## Şu an birlikte olduğun kişi (sevgili / eş; bu kişi hariç). Ölen sevgilinin bağı kendiliğinden çözülür
## (2026-12-01 Discord: listede görünmeyen eski bir sevgili yüzünden flört hep "başka biriyle birliktesin" diyordu)
static func partner_id(except := "") -> String:
	for k in all():
		if k == except or not romance_of(k) in ["sevgili", "eş"]:
			continue
		var st := String(all()[k].get("status", ""))
		if st in ["öldü", "dead"]:
			if romance_of(k) == "sevgili":
				all()[k]["romance"] = ""
			continue
		return String(k)
	return ""


## Sevgiliden ayrıl: yüz yüze ya da (uzaktaysa) haber göndererek. Eşten ayrılık burada değil (evlilik ayrı)
static func break_up(id: String, by_letter: bool) -> void:
	if not all().has(id) or romance_of(id) != "sevgili":
		if all().has(id) and romance_of(id) == "eş":
			Hud.msg(LazyFx.g("Lang").t("Eşinden böyle ayrılamazsın."), Color(1, 0.7, 0.5))
		return
	var f: Dictionary = all()[id]
	f["romance"] = ""
	f["love"] = int(int(f.get("love", 0)) / 3)
	log_event(f, "Ondan ayrıldın" if not by_letter else "Ondan haber göndererek ayrıldın")
	if by_letter:
		Hud.msg(LazyFx.g("Lang").t("%s'ye ayrılmak istediğini bildirdin. Artık birlikte değilsiniz.") % String(f["name"]), Color(1, 0.75, 0.8), 5.0)
	else:
		Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "breakup"), [])
	add_bond(id, -40 if not by_letter else -50)


## Karşı cinsle aşk: bağ 60+ çıkma teklifi, sevgiliyken 80+ evlilik, evliyken çocuk (eşin klanıyla melez)
static func _romance_opts(id: String) -> Array:
	var f: Dictionary = all()[id]
	var b = int(f["bond"])
	var opts = []
	if f.has("kin"):
		return opts   # kendi ailen
	if String(f["look"].get("gender", "m")) == player_gender():
		return opts
	if String(f.get("status", "")) != "" and not available(f):
		return opts   # öldü / hapiste / kaçak; yanında konuştuğun kişi kısa "köy dışında" süresindeyse bile flört açık (eskiden tüm ♡ seçenekleri kayboluyordu)
	if f.get("pupil", false) or int(f.get("rank", 0)) == 0:
		return opts   # genin (çocuk) ve öğrencin: flört yok
	if not romance_age_ok(f) and romance_of(id) in ["", "flört"]:
		return opts   # 2026-12-13 kullanıcı: flört / evlilik iki taraf da 18 ve üstüyken; oyuncu 18 olunca kendiliğinden açılır
	# niyet en baştan seçilir: flört (başkasıyla evlenmez, hemen flört aşaması) ya da sadece arkadaş
	var wed = (f.get("family", []) as Array).any(func(m): return String(m["rel"]) in ["Karısı", "Kocası"])
	if romance_of(id) == "" and not wed and String(f.get("intent", "")) == "":
		opts.append({"label": "Ona ilgi duyduğunu belli et (flört) ♡", "cb": func():
			f["intent"] = "flirt"
			f["romance"] = "flört"
			f["love"] = maxi(int(f.get("love", 0)), 30)
			log_event(f, "Ona ilgi duyduğunu söyledin")
			Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "flirt_start"), [])
			Hud.banner("FLÖRT", "%s ile aranızda bir şeyler başlıyor..." % f["name"], Color(1, 0.65, 0.8))})
		opts.append({"label": "Sadece arkadaş kalalım", "cb": func():
			f["intent"] = "friend"
			Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "friend_only"), [])})
	if b < 35 and romance_of(id) == "":
		return opts
	var rm = romance_of(id)
	var love = int(f.get("love", 0))
	var now = Time.get_unix_time_from_system()
	var pid := partner_id(id)
	var taken = pid != ""
	if rm in ["", "flört"] and taken:
		var pn := String(all()[pid]["name"])
		opts.append({"label": LazyFx.g("Lang").t("Flört (%s ile birliktesin)") % pn, "cb": func():
			Hud.dialog(String(f["name"]), LazyFx.g("Lang").t("%s ile birlikteyken flört ilerlemez. Ondan ayrılmak istiyor musun?") % pn, [
				{"label": LazyFx.g("Lang").t("%s'ye ayrılmak istediğini haber gönder") % pn, "cb": func(): break_up(pid, true)},
				{"label": LazyFx.g("Lang").t("Vazgeç"), "cb": func(): pass}])})
	if rm in ["", "flört", "sevgili"] and not taken:
		# flört ve sevgili: gönül ölçeği (ayrı) iltifat ve gece yürüyüşüyle dolar; bağ tek başına yetmez (2026-12-01 Discord: sevgili
		# olunca ♡ seçenekleri kayboluyordu, evlilik için gönül 85'e çıkmanın tek yolu 20 dk'da bir randevuydu)
		var fl_left = 600.0 - (now - float(f.get("last_flirt", 0.0)))
		if fl_left > 0.0:   # bekleme süresinde seçenek kaybolmaz, kalan süreyi söyler
			opts.append({"label": LazyFx.g("Lang").t("İltifat et ♡ (%d dk sonra)") % ceili(fl_left / 60.0), "cb": func():
				Hud.msg("Az önce iltifat ettin; biraz zaman geçsin.", Color(1, 0.75, 0.8))})
		else:
			opts.append({"label": "İltifat et ♡", "cb": func():
				f["last_flirt"] = Time.get_unix_time_from_system()
				var g = {"gururlu": 9, "utangaç": 7, "sıcakkanlı": 6, "neşeli": 5, "ciddi": 3, "alaycı": 1}.get(String(f.get("trait", "")), 4)
				if b < 50:
					g = int(g / 2)
				g = int(round(g * (1.0 + LazyFx.g("Stats").skill(pr(), "love"))))   # Sosyal: Çekici / Karizma
				g = maxi(g, 5)   # 2026-11-30 kullanıcı: "flört gönülü 1-2 geliyor, en az 5 yap"
				f["love"] = mini(100, love + g)
				Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "compliment"), [])
				Hud.msg("Gönül %+d (%d/100)" % [g, f["love"]], Color(1, 0.6, 0.75))
				_flirt_stage(id)})
		var night = Game.world and (Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.78)
		if b >= 50:
			var wk_left = 1200.0 - (now - float(f.get("last_walk", 0.0)))
			if wk_left > 0.0:
				opts.append({"label": LazyFx.g("Lang").t("Ay ışığında yürüyüş ♡ (%d dk sonra)") % ceili(wk_left / 60.0), "cb": func():
					Hud.msg("Yakın zamanda birlikte yürüdünüz; biraz zaman geçsin.", Color(1, 0.75, 0.8))})
			elif night:
				opts.append({"label": "Ay ışığında yürüyüşe çıkalım ♡", "cb": func(): begin_activity(id, "walk")})
			else:
				opts.append({"label": "Ay ışığında yürüyüş ♡ (gece olmalı)", "cb": func():
					Hud.msg("Ay ışığında yürüyüş için gece olmasını bekle.", Color(1, 0.75, 0.8))})
		if rm == "flört":
			var need = []
			if love < 60:
				need.append(Lang.t("gönül %d/60") % love)
			if b < 65:
				need.append(Lang.t("bağ %d/65") % b)
			if need.is_empty():
				opts.append({"label": "Çıkma teklif et ♥", "cb": func():
					if randf() < clampf((love - 40) / 40.0, 0.3, 0.95):
						f["romance"] = "sevgili"
						f["since"] = Time.get_unix_time_from_system()
						log_event(f, "Seninle sevgili oldu")
						Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "date_yes"), [])
						Hud.banner("SEVGİLİ", "%s ile artık birliktesiniz ♥" % f["name"], Color(1, 0.55, 0.7))
					else:
						f["love"] = maxi(0, love - 8)
						Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "date_no"), [])})
			else:
				opts.append({"label": "Çıkma teklifi (henüz değil: %s)" % ", ".join(need), "cb": func():
					Hud.msg("Önce aranızdaki bağı ve gönlü büyüt: iltifat, gece yürüyüşü, sevdiği hediye, birlikte görev.", Color(1, 0.75, 0.8))})
	if rm == "sevgili":
		var dating = now - float(f.get("since", now))
		var need2 = []
		if love < 85:
			need2.append(Lang.t("gönül %d/85") % love)
		if b < 85:
			need2.append(Lang.t("bağ %d/85") % b)
		if dating < 1800.0:
			need2.append(Lang.t("birlikte %d dk daha") % int((1800.0 - dating) / 60.0))
		if spouse_id() != "":
			need2.append(Lang.t("zaten evlisin"))
		if Wedding.pending():
			if String(pr()["wedding"].get("id", "")) == id:
				opts.append({"label": "Tören alanını haritada göster 💍", "cb": func(): Wedding.mark()})
		elif need2.is_empty():
			opts.append({"label": "Evlenme teklif et 💍", "cb": func(): _marry(id)})
		else:
			opts.append({"label": "Evlilik (henüz değil: %s)" % ", ".join(need2), "cb": func():
				Hud.msg("Evlilik için sevgili olarak zaman geçirin; gönül ve bağ 85'e ulaşsın.", Color(1, 0.75, 0.8))})
		var dt_left = 1200.0 - (now - float(f.get("last_walk", 0.0)))
		if dt_left <= 0.0:
			opts.append({"label": "Randevuya çıkalım ♡", "cb": func(): begin_activity(id, "date")})
		else:   # bekleme süresinde kaybolmaz, kalan süreyi söyler
			opts.append({"label": LazyFx.g("Lang").t("Randevu ♡ (%d dk sonra)") % ceili(dt_left / 60.0), "cb": func():
				Hud.msg("Yakın zamanda birlikte vakit geçirdiniz; biraz zaman geçsin.", Color(1, 0.75, 0.8))})
		opts.append({"label": "Ayrıl", "cb": func(): break_up(id, false)})
	elif rm == "eş":
		opts.append_array(HomeLife.spouse_opts(id))
		var due = float(pr().get("baby_due", 0.0))
		if due <= 0.0:
			opts.append({"label": "Çocuk sahibi olalım", "cb": func():
				pr()["baby_due"] = Time.get_unix_time_from_system() + randf_range(480.0, 900.0)
				Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "baby"), [])})
		opts.append({"label": "Boşan", "cb": func():
			f["romance"] = ""
			pr()["spouse"] = ""
			pr()["baby_due"] = 0.0
			pr()["birth_wait"] = 0.0
			log_event(f, "Senden boşandı")
			add_bond(id, -60)})
	return opts


static func _flirt_stage(id: String) -> void:
	var f: Dictionary = all()[id]
	if romance_of(id) == "" and int(f.get("love", 0)) >= 30 and romance_age_ok(f):
		f["romance"] = "flört"
		log_event(f, "Aranızda bir şeyler başladı")
		Hud.banner("FLÖRT", "%s ile aranızda bir şeyler başlıyor..." % f["name"], Color(1, 0.65, 0.8))


static func _marry(id: String) -> void:
	var f: Dictionary = all()[id]
	if randf() > clampf((int(f.get("love", 0)) - 70) / 25.0, 0.4, 0.97):
		Hud.dialog(String(f["name"]), LazyFx.g("Talk").react(f, "propose_no"), [])
		return
	if Wedding.plan(id):
		# gerçek tören: konuklar toplanır, nikâhı Kage / klan büyüğü kıyar (evlilik törenin sonunda kesinleşir)
		log_event(f, "Evlenme teklifini kabul etti")
		Hud.dialog(String(f["name"]), "...Evet! Evet, tabii ki! Herkese haber salıyorum; tören alanında buluşalım. Gelinliğimi... yani, hazırlanmam lazım!" if String(f.get("look", {}).get("gender", "m")) == "f" else "...Evet. Seninle bir ömür. Herkese haber salıyorum; tören alanında buluşalım.", [])
		return
	wed_done(id)   # kaçak hayatı: tören yok
	Hud.banner("DÜĞÜN", "%s ile evlendiniz ♥" % f["name"], Color(1, 0.6, 0.75))


## Evlilik kesinleşir (törenin sonunda)
static func wed_done(id: String) -> void:
	if not all().has(id):
		return
	var f: Dictionary = all()[id]
	f["romance"] = "eş"
	f["party"] = f.get("party", false)
	pr()["spouse"] = id
	pr().erase("wedding")
	pr()["home_away"] = 0.0
	log_event(f, "Seninle evlendi")
	f["news"] = "Evliliğimizin ilk günü! Köyde herkes bizden bahsediyor."
	add_bond(id, 15, true)


static var _birth_fix_pr = null   # yarım kalmış sancıyı yüklemede bir kez sıfırlamak için (hangi kayıt için bakıldı)


## Doğum vakti: haber gelir, eve koşarsın; sahne evde oynanır (HomeLife._birth_scene). 10 dk gelmezsen sensiz doğar.
static func _baby_tick() -> void:
	var due = float(pr().get("baby_due", 0.0))
	if due <= 0.0 or spouse_id() == "" or not all().has(spouse_id()):
		return
	var now = Time.get_unix_time_from_system()
	if now < due:
		return
	var sp: Dictionary = all()[spouse_id()]
	var wait = float(pr().get("birth_wait", 0.0))
	if wait > 0.0 and not is_same(_birth_fix_pr, pr()):
		# kayıt yüklendi ve sancı yarıda kalmış (eski sürümde evdeyken doğum hiç olmuyordu): sancı baştan başlar
		wait = 0.0
		pr()["birth_wait"] = 0.0
	_birth_fix_pr = pr()
	if wait <= 0.0:
		var door = HomeLife.door_pos()
		if door == Vector3.INF or Orgs.is_rogue() or not available(sp):
			var k0 = birth()   # ev yok / kaçak hayatı: sahnesiz
			if not k0.is_empty():
				Hud.banner("BİR %s OLDU!" % ("KIZINIZ" if k0["gender"] == "f" else "OĞLUNUZ"), "%s dünyaya geldi ♥" % k0["name"], Color(1, 0.75, 0.8))
			return
		pr()["birth_wait"] = now
		sp["party"] = false   # takımdaysa doğum için eve döner (takımda kalırsa evde olmaz, doğum sahnesi hiç gelmezdi)
		if is_instance_valid(HomeLife.cur) and HomeLife.labor_here():
			Hud.banner("DOĞUM BAŞLADI", "%s sancılandı, ebe geldi!" % sp["name"], Color(1, 0.75, 0.8))
			return
		pr()["waypoint"] = [door.x, door.y, door.z, "Evin (doğum!)"]
		pr()["track"] = "waypoint"
		Hud.banner("DOĞUM BAŞLADI", "%s sancılandı, ebe evde. Eve koş!" % sp["name"], Color(1, 0.75, 0.8))
		return
	if is_instance_valid(HomeLife.cur) and HomeLife.labor_here():
		return   # evdeydin (bir sahne bitmesini bekliyordu): doğum şimdi evde
	if now - wait > 600.0 and (not is_instance_valid(HomeLife.cur) or not HomeLife.spouse_home()):
		var k1 = birth()
		if not k1.is_empty():
			Hud.msg("%s sensiz doğdu. %s evde seni bekliyor." % [String(k1["name"]).split(" ")[-1], sp["name"]], Color(1, 0.8, 0.85), 7.0)
			add_bond(spouse_id(), -4, true)


## Çocuk kaydı oluşur (kalıtımla). Doğum beklenmiyorsa boş döner.
static func birth() -> Dictionary:
	if float(pr().get("baby_due", 0.0)) <= 0.0 or spouse_id() == "" or not all().has(spouse_id()):
		return {}
	pr()["baby_due"] = 0.0
	pr()["birth_wait"] = 0.0
	var sp: Dictionary = all()[spouse_id()]
	var fem = randf() < 0.5
	var my_clan = String(pr().get("clan", "none"))
	var sp_clan = String(sp.get("clan", ""))
	var sur = ClanWorld.clan_name(my_clan) if my_clan != "none" else (ClanWorld.clan_name(sp_clan) if sp_clan != "" else String(Missions.BB_FAMILY.pick_random()))
	var kid = {"name": "%s %s" % [sur, (ClanWorld.GIVEN_F if fem else ClanWorld.GIVEN_M).pick_random()], "gender": "f" if fem else "m",
		"clans": [my_clan, sp_clan].filter(func(c): return c != "" and c != "none"), "born": Time.get_unix_time_from_system()}
	if not pr().has("children"):
		pr()["children"] = []
	var taken: Array = (pr()["children"] as Array).map(func(c): return String(c.get("name", "")).split(" ")[-1])
	for _t in 6:   # kardeşiyle aynı ad çıkmasın (soy ağacı / miras adla da eşleşiyordu)
		if not String(kid["name"]).split(" ")[-1] in taken:
			break
		kid["name"] = "%s %s" % [sur, (ClanWorld.GIVEN_F if fem else ClanWorld.GIVEN_M).pick_random()]
	LazyFx.g("KidLife").kid_id(kid)
	LazyFx.g("KidLife").ensure(kid)   # kalıtım: saç / ten / göz / klan / doğa iki ebeveynden
	pr()["children"].append(kid)
	log_event(sp, "%s adında bir %s oldu (seninle)" % [kid["name"], "kızınız" if fem else "oğlunuz"])
	return kid


static func _family(clan: String, female: bool, rank: int) -> Array:
	var sur = ClanWorld.clan_name(clan) if clan != "" else String(Missions.BB_FAMILY.pick_random())
	var nm = func(fem: bool) -> String:
		return "%s %s" % [sur, (ClanWorld.GIVEN_F if fem else ClanWorld.GIVEN_M).pick_random()]
	var fam = [{"rel": "Babası", "name": nm.call(false), "alive": randf() < 0.85}, {"rel": "Annesi", "name": nm.call(true), "alive": randf() < 0.85}]
	if randf() < 0.6:
		var sf = randf() < 0.5
		fam.append({"rel": "Kız kardeşi" if sf else "Erkek kardeşi", "name": nm.call(sf), "alive": true})
	if rank >= 1 and randf() < 0.35:
		fam.append({"rel": "Kocası" if female else "Karısı", "name": "%s %s" % [String(Missions.BB_FAMILY.pick_random()), (ClanWorld.GIVEN_M if female else ClanWorld.GIVEN_F).pick_random()], "alive": true})
		if randf() < 0.5:
			var kf = randf() < 0.5
			fam.append({"rel": "Kızı" if kf else "Oğlu", "name": nm.call(kf), "alive": true})
	return fam


## Tanışılan ninjanın rütbesi giydiği üniformadan: chūnin yeleği giyen kendini genin diye tanıtmaz (eskiden yelek alanına
## bakılıyordu; üniformalar sete geçince rütbe yazı turaya kalmıştı)
static func _rank_of(v: Node, age: String) -> int:
	if age == "teen":
		return 0
	# 2026-12-13 Discord: bazıları yanlış rütbeyle tanışıyordu (tüm görünüm yazılarında "jonin" / "chunin" aranıyordu; set adları
	# karışıyordu). Önce kişinin kendi kıyafet arketipi ve ad etiketi ("Iwa Jōnin") — bunlar ne diyorsa o
	var arch := String(v.get("oarch")) if v.get("oarch") != null else ""
	var disp := String(v.get("display")) if v.get("display") != null else ""
	if arch == "jonin" or disp.ends_with("Jōnin") or _is_anbu(v):
		return 2
	if arch == "chunin" or disp.ends_with("Chūnin") or disp.ends_with("Chunin"):
		return 1
	if arch == "genin":
		return 0
	var worn = String(v.get("oarch")) if v.get("oarch") != null else ""
	for val in (v.look as Dictionary).values():
		if val is String:
			worn += " " + String(val)
	if _is_anbu(v) or worn.contains("jonin") or v.role in ["teacher", "guard"]:
		return 2
	if worn.contains("chunin") or v.look.get("vest") != null:
		return 1
	if worn.contains("genin"):
		return 0
	return randi_range(0, 1)


## ANBU nöbetçisi / devriyesi (köy hayatı işi) ya da ANBU kıyafetli kişi
static func _is_anbu(v: Node) -> bool:
	if String(v.get("job")) .begins_with("anbu_") or String(v.get("oarch")) == "anbu":
		return true
	for val in (v.look as Dictionary).values():
		if val is String and String(val).contains("anbu"):
			return true
	return false


static func _meet(v: Node, name_over := "", silent := false) -> void:
	var fs = all()
	var female = String(v.look.get("gender", "m")) == "f"
	var given = (ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M).pick_random()
	var clan = ""
	var eye = [0, 0]
	if v is ClanResident:
		given = String(v.given)
		clan = String(v.clan)
		eye = [int(v.eye_kind), int(v.eye_lvl)]
	var jin := String(v.get_meta("jinchuriki_of", ""))
	var jh: Dictionary = TailedBeasts.host_of(jin) if jin != "" else {}
	if name_over != "":
		given = name_over
	elif not jh.is_empty():
		given = String(jh.get("name", given))   # köyün jinchūriki'si: kendi adıyla tanışılır (eskiden rastgele ad alıp başkasına dönüşüyordu)
	elif clan == "":
		given = _free_given(fs, female)   # tanıdıklarında aynı ad olmasın
		var ns = LazyFx.g("VillageFall").new_surname(LazyFx.g("VillageFall").vid_at(v.global_position, 1.05))   # yeniden kurulan köyün yeni aileleri
		if ns != "":
			given = "%s %s" % [ns, given]
	if clan != "" and jh.is_empty() and name_over == "" and fs.values().any(func(q): return String(q.get("name", "")) == given):
		given = "%s %s" % [ClanWorld.clan_name(clan), given]   # aynı adlı başka tanıdık var: soyadıyla ayrılır
	var age = String(v.look.get("age", "adult"))
	var rank = 2 if not jh.is_empty() else _rank_of(v, age)
	var is_anbu := _is_anbu(v)
	var id = "f%d" % (int(pr().get("friend_seq", 0)) + 1)
	pr()["friend_seq"] = int(pr().get("friend_seq", 0)) + 1
	var lk: Dictionary = v.look.duplicate()
	lk.erase("age")
	# köydeki itibarın ilk bakışı belirler (kötü şöhretliysen soğuk başlar)
	# 2026-12-13 Discord: başka köyün ninjası "senin köyünden" yazılıyordu (köy hep oyuncunun köyüydü). Kişinin köyü: alın
	# bandındaki köy, yoksa tanışılan yer, o da yoksa oyuncunun köyü
	var vil := String(v.look.get("village", "")) if v.look.get("village") is String else ""
	if vil == "" or Game.village(vil).is_empty():
		vil = LazyFx.g("VillageFall").vid_at(v.global_position, 1.3)
	if vil == "":
		vil = Progress.home()
	var rep = int(pr().get("rep", {}).get(vil, 0))
	var start = clampi(rep / 10, -25, 20)
	fs[id] = {"name": given, "role": v.role, "ninja": true, "look": _ser(lk), "bond": start, "village": vil, "party": false,
		"last_talk": Time.get_unix_time_from_system(), "element": ELS.pick_random(), "clan": clan, "eye": eye, "rank": rank,
		"family": _family(clan, female, rank), "status": "", "log": [], "news": "", "anbu": is_anbu,
		"title": ("%s klanı" % ClanWorld.clan_name(clan)) if clan != "" else "%s ninjası" % String(Game.village(Progress.home()).get("name", "Köy"))}
	if v.role == "nurse" or (v.role == "job" and String(v.job) in ["heal", "supply", "stretcher", "chart"]):
		# iryō-nin (hastane / sahra şifacısı): dost olunca da şifacı kalır (unvan, iryō-nin kıyafeti, Shōsen) — 2026-12-08 Discord
		fs[id]["medic"] = true
		fs[id]["title"] = "Iryō-nin (%s)" % String(Game.village(Progress.home()).get("name", "Köy"))
	if v.has_meta("rogue_npc") or String(v.look.get("band_style", "")) == "slashed":
		# sığınaktaki kaçak: köy rütbesi, köy ailesi yok; rütbesi Bingo Kitabı sınıfı (Nukenin)
		fs[id]["rogue"] = true
		fs[id]["family"] = []
		fs[id]["village"] = String(v.look.get("village", Progress.home()))
		fs[id]["title"] = "Kaçak ninja (%s)" % String(Game.village(fs[id]["village"]).get("name", "?"))
		# yolda tanıştığın kaçak sığınaktaki ateş başına yerleşir (boş yer varsa)
		if not v.has_meta("site_key"):
			for k in 4:
				var sk = "hideout_%d" % k
				if at_site(sk) == "":
					fs[id]["site"] = sk
					break
	if not jh.is_empty():
		# jinchūriki: canavar kayıtta kalır (dost olarak da canavarının chakrası / teknikleriyle dövüşür), köyü taşıyıcının köyü
		fs[id]["beast"] = jin
		fs[id]["jin_name"] = given
		# kalıcı kimlik bağı (inceleme #67): kayıt bu dostu gösterir; söküm / ölüm / yükleme onarımı adla değil kimlikle bulur
		var jl := String(jh.get("friend", ""))
		if jl == "" or not fs.has(jl) or String(fs[jl].get("status", "")) == "öldü":
			jh["friend"] = id
		fs[id]["village"] = String(jh.get("village", fs[id]["village"]))
		fs[id]["title"] = "%s jinchūriki" % TailedBeasts._bname(jin)
	if v.has_meta("site_key"):
		fs[id]["site"] = String(v.get_meta("site_key"))   # aynı yerde (kapı, avlu) yeniden kurulunca yine o
	var hp: Vector3 = v.global_position
	fs[id]["home"] = [snappedf(hp.x, 0.1), snappedf(hp.y, 0.1), snappedf(hp.z, 0.1)]   # haritada bulmak için
	if clan != "" and String(v.vid) != "":
		fs[id]["village"] = String(v.vid)
	v.set_meta("friend_id", id)
	v.display = given
	v.display_override = given if jh.is_empty() else "%s (%s jinchūriki)" % [given, TailedBeasts._bname(jin)]
	tag(v)
	_ensure_persona(fs[id])
	if silent:
		if v.has_method("say"):
			v.say(LazyFx.g("Talk").react(fs[id], "meet"), 5.0)
	else:
		Hud.dialog(given, LazyFx.g("Talk").react(fs[id], "meet"), [])
	Hud.msg("Yeni tanıdık: %s (Tab > İlişkiler)" % given, Color(0.6, 1.0, 0.7))


## Sahnede olmayan kalıcı biriyle tanışma (gezen köy takımlarının üyeleri): dost kaydı açar, kimliği döner
static func add_person(given: String, look: Dictionary, rank: int, role: String, village: String, pos: Vector3, title := "") -> String:
	var fs = all()
	var female = String(look.get("gender", "m")) == "f"
	var id = "f%d" % (int(pr().get("friend_seq", 0)) + 1)
	pr()["friend_seq"] = int(pr().get("friend_seq", 0)) + 1
	var lk: Dictionary = look.duplicate()
	lk.erase("age")
	var rep = int(pr().get("rep", {}).get(village, 0))
	fs[id] = {"name": given, "role": role, "ninja": true, "look": _ser(lk), "bond": clampi(rep / 10, -25, 20), "village": village, "party": false,
		"last_talk": Time.get_unix_time_from_system(), "element": ELS.pick_random(), "clan": "", "eye": [0, 0], "rank": rank,
		"family": _family("", female, rank), "status": "", "log": [], "news": "",
		"title": title if title != "" else "%s ninjası" % String(Game.village(village).get("name", "Köy")),
		"home": [snappedf(pos.x, 0.1), snappedf(pos.y, 0.1), snappedf(pos.z, 0.1)]}
	Hud.msg("Yeni tanıdık: %s (Tab > İlişkiler)" % given, Color(0.6, 1.0, 0.7))
	return id


## Unut (İlişkiler > Unut): unutulamayacak biri ise sebebi döner
static func forget_block(id: String) -> String:
	var f: Dictionary = all().get(id, {})
	if f.is_empty():
		return "Bu kişi zaten listende yok."
	if romance_of(id) == "eş":
		return "Eşini unutamazsın."
	if f.get("pupil", false):
		return "Öğrencini unutamazsın (öğrenci takımından ayrılınca)."
	if String(f.get("squad_key", "")) == "sensei" or String(f.get("role", "")) == "teacher":
		return "Takım hocanı unutamazsın."
	return ""


static func forget(id: String) -> void:
	if forget_block(id) != "" or not all().has(id):
		return
	var nm = String(all()[id].get("name", ""))
	all().erase(id)
	for n in Engine.get_main_loop().get_nodes_in_group("talkers") if Engine.get_main_loop() else []:
		if is_instance_valid(n) and String(n.get_meta("friend_id", "")) == id:
			n.remove_meta("friend_id")
	Hud.msg("%s ilişkiler listenden silindi." % nm, Color(0.8, 0.8, 0.85))


static func set_party(id: String, on: bool) -> bool:
	var f: Dictionary = all().get(id, {})
	if f.is_empty():
		return false
	if on:
		if not available(f):
			var why = "şu an köyde değil"
			if Orgs.is_rogue() and not is_rogue(f):
				why = "kaçak birinin takımına girmez (köyüne bağlı)"
			elif Time.get_unix_time_from_system() < float(f.get("away", 0.0)):
				why = "şu an uzakta (görevde ya da yaralı)"
			Hud.msg("%s %s." % [f["name"], why], Color(1, 0.7, 0.4))
			return false
		if party_ids().size() >= party_max():
			Hud.msg("Takımın dolu (en fazla %d kişi). Önce birini köyde beklet." % party_max(), Color(1, 0.7, 0.4))
			return false
		f["party"] = true
		Hud.msg("%s takımına katıldı!" % f["name"], Color(0.6, 1.0, 0.7))
	else:
		f["party"] = false
		Hud.msg("%s köyde bekleyecek." % f["name"], Color(0.7, 0.9, 1.0))
	return true


## Oyuncu köyden kaçınca: herkes kırılır, takım dağılır
static func on_player_defect() -> void:
	for id in all():
		var f: Dictionary = all()[id]
		f["party"] = false
		add_bond(id, -35 if int(f["bond"]) < 60 else -20, true)
		log_event(f, "Köyden kaçmana çok kızdı")
	if not all().is_empty():
		Hud.msg("Köydeki dostların kaçışını duydu. Çoğu sana küstü.", Color(1, 0.55, 0.5), 5.0)


static func on_player_pardon() -> void:
	for id in all():
		add_bond(id, 10, true)


## Ninja dostun savaşçı arketipi: seviye oyuncuya ve rütbesine göre
static func arch(f: Dictionary) -> Dictionary:
	var lv = maxi(5, int(pr().get("level", 1)) - 2 + int(f.get("rank", 0)) * 4 + randi_range(-1, 1))
	if f.has("pupil_lv"):
		lv = int(f["pupil_lv"])   # öğrencin: oyuncuya göre değil, kendi gelişimiyle
	var c = String(f.get("clan", ""))
	var a: Dictionary
	if c != "":
		# kaçak dost köy yeleği (chūnin) giymez: kaçak kıyafeti + çizik bant
		a = ClanWorld.make_enemy(c, lv, {"outfit": "rogue" if is_rogue(f) else "chunin", "village": String(f.get("village", "konoha")), "female": f["look"].get("gender", "m") == "f"})
		a["aggr"] = 0.6
	else:
		a = Enemy.archetype("genin_rival", 0)
		a["no_clan"] = true
		a["element"] = f.get("element", ELS[absi(hash(String(f.get("name", "")))) % ELS.size()])   # elementsiz eski kayıt: isimden sabit, eşit dağılım
		var auto = Enemy.auto_jutsu("genin_rival", String(a["element"]), lv)
		if not auto.is_empty():
			a["jutsu"] = auto
			a["auto_jutsu"] = auto.duplicate()
			a["auto_lv"] = lv
	a["name"] = "%s (%s)" % [f["name"], rank_label(f)]
	a["respawn"] = false
	if LazyFx.g("BeastTransfer").holds(f):
		# içine canavar mühürlenmiş dost: canavarın chakrası ve teknikleriyle dövüşür (yalnız kayıt canavarı gerçekten onda gösteriyorsa:
		# eskiden kayıt serbest / kapta derken de pelerin açıyordu)
		a["beast"] = String(f["beast"])
		var hh: Dictionary = TailedBeasts.host_of(String(f["beast"]))
		lv = maxi(lv, maxi(int(hh.get("level", 100)), 100))
	# tanıdık ninja: ortak eğri. Jinchūriki köyde saldırılan taşıyıcıyla AYNI (TailedBeasts.attack_host: rol 1.6, beceri) —
	# genin rakip kalıbında 1.0 ile kalıyor, idmanda pelerine girse de kolayca yeniliyordu (Discord 2026-12-06)
	LazyFx.g("Stats").npc_ninja(a, lv, 1.6 if a.has("beast") else 1.0)
	if a.has("beast"):
		a["skill"] = clampf(0.25 + lv * 0.005, 0.3, 0.85)
		a["aggr"] = maxf(float(a.get("aggr", 0.6)), 0.8)
	if f.has("taught"):   # hocasının öğrettiği teknikler önce
		var js: Array = (a.get("jutsu", []) as Array).duplicate()
		for jid in f["taught"]:
			if not jid in js:
				js.push_front(jid)
		a["jutsu"] = js.slice(0, 5)
		a.erase("auto_jutsu")
	LazyFx.g("Epithet").arm_kit(f, a)   # eski sen: kendi öğrendiği teknikler (lakabına göre öğrenmeye devam eder)
	if f.get("medic", false):   # şifacı dost: Shōsen bilir (yaralanınca kendini iyileştirir)
		var mj: Array = (a.get("jutsu", []) as Array).duplicate()
		if not "shousen" in mj:
			mj.push_front("shousen")
		a["jutsu"] = mj.slice(0, 5)
		a.erase("auto_jutsu")
		a["medic"] = true
	a["xp"] = 0
	a["ryo"] = 0
	# 2026-12-08 Discord: "chūnin / jōnin takıma girince kıyafet rengi değişiyor" — kayıtlı görünüş arketipin rastgele görünüşünün
	# üstüne yazılıyordu; kayıtta olmayan parçalar (şapka, atkı, palto, renkler) her çağrıda rastgele kalıyordu. Sokaktaki gibi yalnız kendi kaydı.
	var L: Dictionary = look_of(f)
	a["look"] = L
	L["keep_hair"] = true   # tanıdık: yanındaki saçı portresindeki / ilk tanıştığın saçla aynı (rastgele saç ikamesi yok)
	var hi = Progress.home_info()
	L["band"] = hi["band"]
	L["band_style"] = "head"
	L["village"] = Progress.home()
	if f.get("medic", false):
		Gear.preview_set_look(L, "set_iryonin")
		L["set_id"] = "set_iryonin"
	elif int(f.get("rank", 0)) >= 1 and _raw_set(f) == "":
		LazyFx.g("Outfits").village_set(L, Progress.home(), int(f.get("rank", 0)) >= 2)   # kendi seti olan kendi kıyafetinde kalır
	if String(f.get("weapon", "")) != "":
		L["weapon_r"] = String(f["weapon"])   # senin verdiğin silah: taşır, çeker, o silahın kombosuyla vurur
	wear_given(L, f)   # köy forması sırt / kafa eşyasını ezmesin: verdiğin aksesuar en son giyilir
	arm_given(a, f)
	return a


# ------------------------------------------------------------------ dinamik yaşam
func _life_event() -> void:
	var fs = all()
	# seni arayan / yanına yürüyen / seninle etkinlikteki dost o an hayat olayına (göreve çıkma, yaralanma...) seçilmez
	# (2026-12-16 Discord: "Enji seni arıyor" bildiriminden hemen sonra uzun göreve çıkıyor, hiç gelmiyordu)
	var busy_id := ""
	if is_instance_valid(visitor):
		busy_id = String(visitor.get_meta("friend_id", ""))
	var act_id := String(act.get("id", ""))
	var home_ids = fs.keys().filter(func(k): return String(fs[k].get("status", "")) == "" and String(k) != busy_id and String(k) != act_id)
	if not home_ids.is_empty():
		var id = String(home_ids.pick_random())
		var f: Dictionary = fs[id]
		var now = Time.get_unix_time_from_system()
		var b = int(f["bond"])
		var rank = int(f.get("rank", 0))
		var fam: Array = f.get("family", [])
		var spouse = fam.any(func(m): return String(m["rel"]) in ["Karısı", "Kocası"])
		var defect_p = 0.008 + (0.04 if b < 0 else 0.0) + (0.03 if f.get("grief", false) else 0.0) - (0.008 if b >= 60 else 0.0)
		var r = randf()
		_ensure_persona(f)
		var teacher = String(f.get("role", "")) == "teacher"
		var close = LazyFx.g("KinDrama").is_family(id)   # yakınların: sessiz haberle kaçmaz / ölmez (aile dramı sahneleri yönetir)
		if teacher or close:
			defect_p = 0.0   # takım hocası köyünü bırakıp kaçmaz
		if Orgs.is_rogue() and not is_rogue(f):
			defect_p = 0.0   # sen kaçınca köydeki tanıdıkların da birer birer kaçmasın (kullanıcı: "buna hiç gerek yok")
		if not teacher and int(f.get("loyalty", 50)) < 30 and b < 70 and randf() < 0.3:
			_betrayal_event(id)
		elif r < defect_p:
			_defect(id)
		elif r < defect_p + 0.3 and rank < 3 and randf() < [0.9, 0.6, 0.35][rank]:
			f["rank"] = rank + 1
			if f.get("rogue", false):
				# kaçağın köy terfisi olmaz: Bingo Book'taki sınıfı yükselir (başına konan ödül artar)
				log_event(f, "Bingo Book'ta %s oldu" % rank_label(f))
				f["news"] = "Bingo Book'ta adım yükselmiş: artık %s. Başıma konan ödül arttı, gözünü dört aç." % rank_label(f)
				Hud.msg("Haber: %s artık %s" % [f["name"], rank_label(f)], Color(0.95, 0.6, 0.5), 5.0)
			else:
				log_event(f, "%s oldu" % RANKS[rank + 1])
				f["news"] = "Duydun mu? Artık %s oldum! Yeleği giyince insan bir tuhaf oluyor." % RANKS[rank + 1]
				Hud.msg("Haber: %s %s oldu!" % [f["name"], RANKS[rank + 1]], Color(0.6, 1.0, 0.75), 5.0)
		elif r < defect_p + 0.33 and randf() < 0.4 and not spouse and rank >= 1 and romance_of(id) == "" and not likes_you(f) and not String(f.get("kin", "")) in ["baba", "anne"] and LazyFx.g("Lineage").gen_of(f) == 0 and Aging.person_years(f) >= LazyFx.g("Lineage").WED_AGE:   # evlilik: arada bir (eskiden olayların %12si)
			var fem = String(f["look"].get("gender", "m")) == "f"
			# kimi zaman tanıdığın başka bir dostla evlenir (ikisi de bekâr, karşı cins, aynı köy, sana gönlü olmayan)
			var mates = fs.keys().filter(func(k): return k != id and String(fs[k].get("status", "")) == "" and int(fs[k].get("rank", 0)) >= 1 and LazyFx.g("Lineage").gen_of(fs[k]) == 0 and Aging.person_years(fs[k]) >= LazyFx.g("Lineage").WED_AGE 				and String(fs[k]["look"].get("gender", "m")) != String(f["look"].get("gender", "m")) and String(fs[k].get("village", "")) == String(f.get("village", "")) 				and romance_of(k) == "" and not likes_you(fs[k]) and not (fs[k].get("family", []) as Array).any(func(m): return String(m["rel"]) in ["Karısı", "Kocası"]))
			if not mates.is_empty() and randf() < 0.5:
				_wed(id, String(mates.pick_random()))
				return
			# eş kimi zaman köyün başka bir klanından: çocukları melez olur
			var vclans: Array = []
			for c in Data.clans:
				if c != "none" and String(f.get("village", "konoha")) in Data.clans[c].get("villages", []) and not c in Progress.UNPLAYABLE_CLANS and c != String(f.get("clan", "")):
					vclans.append(c)
			var sc = String(vclans.pick_random()) if not vclans.is_empty() and randf() < 0.45 else ""
			var sp = ClanWorld.person_name(sc, not fem) if sc != "" else "%s %s" % [String(Missions.BB_FAMILY.pick_random()), (ClanWorld.GIVEN_M if fem else ClanWorld.GIVEN_F).pick_random()]
			fam.append({"rel": "Kocası" if fem else "Karısı", "name": sp, "alive": true, "clan": sc})
			log_event(f, "%s ile evlendi" % sp)
			f["news"] = "%s ile evlendim! Düğüne gelemedin ama hediyeni bekliyorum, haha." % sp
			Hud.msg("Haber: %s, %s ile evlendi." % [f["name"], sp], Color(1, 0.85, 0.6), 5.0)
		elif r < defect_p + 0.52 and spouse and fam.filter(func(m): return String(m["rel"]) in ["Oğlu", "Kızı"]).size() < 3:
			var kf = randf() < 0.5
			var sur = String(f["name"]).split(" ")[0] if " " in String(f["name"]) else String(Missions.BB_FAMILY.pick_random())
			var kn = "%s %s" % [sur, (ClanWorld.GIVEN_F if kf else ClanWorld.GIVEN_M).pick_random()]
			var sclan = ""
			for m2 in fam:
				if String(m2["rel"]) in ["Karısı", "Kocası"]:
					sclan = String(m2.get("clan", ""))
			var kid = {"rel": "Kızı" if kf else "Oğlu", "name": kn, "alive": true, "born": now}
			if sclan != "" and String(f.get("clan", "")) != "" and sclan != String(f["clan"]):
				kid["mix"] = "%s × %s melezi" % [ClanWorld.clan_name(String(f["clan"])), ClanWorld.clan_name(sclan)]
			fam.append(kid)
			for m3 in fam:   # eşi de tanıdığınsa çocuk onun ailesine de yazılır (aynı kayıt)
				if String(m3["rel"]) in ["Karısı", "Kocası"] and fs.has(String(m3.get("fid", ""))):
					(fs[String(m3["fid"])]["family"] as Array).append(kid)
			log_event(f, "%s adında bir %s oldu" % [kn, "kızı" if kf else "oğlu"])
			f["news"] = "Bir %s oldu! Adı %s. Bir gün akademiye gidecek." % ["kızım" if kf else "oğlum", kn]
			Hud.msg("Haber: %s'in bir %s oldu." % [f["name"], "kızı" if kf else "oğlu"], Color(1, 0.85, 0.6), 5.0)
		elif r < defect_p + 0.7:
			f["away"] = now + randf_range(300.0, 600.0)
			log_event(f, "Uzun bir göreve çıktı")
			f["news"] = "Görevden yeni döndüm. Sınırda işler karışık, haberin olsun."
			Hud.msg("Haber: %s uzun bir göreve çıktı." % f["name"], Color(0.7, 0.85, 1.0))
		elif r < defect_p + 0.8 and close:
			injure(id, "Görevde yaralandı")   # hastanede yatar: başucuna gidebilirsin
		elif r < defect_p + 0.8:
			f["away"] = now + 300.0
			log_event(f, "Görevde yaralandı, hastanede")
			f["news"] = "Hastaneden çıktım. Bir dahaki sefere kimseye sırtımı dönmeyeceğim."
			Hud.msg("Haber: %s görevde yaralandı, hastanede yatıyor." % f["name"], Color(1, 0.75, 0.5))
		elif r < defect_p + 0.81 and not close:
			LazyFx.g("KinDrama").slain_far(id, "Bir görevde öldü")
		else:
			var alive = fam.filter(func(m): return m.get("alive", true) and String(m["rel"]) in ["Babası", "Annesi"])
			if not alive.is_empty():
				var m: Dictionary = alive.pick_random()
				m["alive"] = false
				f["grief"] = true
				log_event(f, "%s (%s) bir görevde öldü" % [m["name"], String(m["rel"]).to_lower()])
				f["news"] = "%s... bir görevden dönmedi. Bu köy için savaştı. Ben de öyle yapacağım... sanırım." % m["name"]
				Hud.msg("Haber: %s'in %s bir görevde hayatını kaybetti." % [f["name"], String(m["rel"]).to_lower()], Color(0.8, 0.8, 0.9), 5.0)   # tam sözcük ("babası"): kırpınca Türkçede "babas", İngilizcede çevrilmeden kalıyordu
	# köyden kimi zaman tanımadığın ninjalar da kaçar (Bingo Kitabı'na girer)
	if randf() < 0.03 and not WorldPeople.bingo_from_world(Progress.home()).is_empty():
		pass   # dünyadan gerçek biri kaçtı (haber WorldPeople.defect'te)
	elif randf() < 0.12:
		var e: Dictionary = Missions._bb_new(["C", "B", "B", "A"].pick_random())
		var hv = Progress.home()
		e["village"] = hv
		e["look"]["village"] = hv
		e["crimes"].append("%s köyünden kaçtı" % Game.village(hv).get("name", hv))
		Missions._bingo()["list"].append(e)
		Hud.msg("Haber: köyden bir ninja kaçtı — %s (Bingo Kitabı)" % e["name"], Color(1, 0.6, 0.5), 5.0)


## Dost köyden kaçar: takımdan ayrılır, Bingo Kitabı'na girer (yakalarsan öldürmek ya da affettirmek sana kalmış değil: o artık kaçak)
func _defect(id: String) -> void:
	var f: Dictionary = all()[id]
	f["status"] = "kaçak"
	f["rogue"] = true   # rütbesi Nukenin olur, köy haberleri/sohbetleri biter
	f["title"] = "Kaçak ninja"
	f["news"] = ""
	f["party"] = false
	var rank = int(f.get("rank", 0))
	var e: Dictionary = Missions._bb_new(["C", "B", "A", "S"][rank])
	e["name"] = String(f["name"])
	e["alias"] = ["Dönek", "Kayıp Gölge", "Kırık Bant", "Yalnız Kurt"].pick_random()
	e["village"] = String(f.get("village", Progress.home()))
	# kimliği (yüz, saç, ten, cinsiyet) kendisinin; kıyafeti artık kaçak kıyafeti (_bb_new'in rogue seti) — chūnin yeleğiyle gezmez
	var lk = look_of(f)
	for k in ["gender", "hair", "hair_style", "skin", "eye", "face", "face_id", "face_cut", "face_v", "eye_art", "beard", "age", "face_mark", "eye_kind"]:
		if lk.has(k):
			e["look"][k] = Missions._hex(lk[k]) if lk[k] is Color else lk[k]
	e["look"]["vest"] = null
	e["look"]["band_style"] = "slashed"
	f["look"] = _ser(Missions._bb_look(e))   # dost kaydındaki görünüş de kaçak kıyafeti (karşılaşmada aynı görünsün)
	e["look"]["village"] = e["village"]
	if String(f.get("clan", "")) != "":
		e["clan"] = f["clan"]
	else:
		e.erase("clan")
	e["crimes"] = ["%s köyünden kaçtı" % Game.village(e["village"]).get("name", e["village"]),
		"Eskiden senin %s idi" % level_name(maxi(0, int(f["bond"]))).to_lower()]
	if int(f["bond"]) <= -30:
		e["crimes"].append("Sana kin besliyor")
	e["friend_id"] = id
	Missions._bingo()["list"].append(e)
	log_event(f, "Köyden kaçtı — artık Bingo Kitabı'nda")
	Hud.banner("%s KÖYDEN KAÇTI" % String(f["name"]).to_upper(), "Bandını çizip gitti. Artık Bingo Kitabı'nda bir kaçak.", Color(1, 0.45, 0.4))


## Dost gözünün önünde öldü: kalıcı. Mangekyō: yanında ölen dost da gözü uyandırır (yakın birini kendi elinle öldürmenin yanında).
func _die_in_battle(id: String, n: Node) -> void:
	LazyFx.g("KinDrama").slain(id, n, [], Game.player.global_position, "Senin yanında savaşırken öldü")



## Yakınlık (Mangekyō şartı): dostluk, gönül ve bugüne kadarki en yüksek bağın en büyüğü
static func closeness(id: String) -> int:
	var f: Dictionary = all().get(id, {})
	if f.is_empty():
		return 0
	return maxi(maxi(int(f.get("bond", 0)), int(f.get("love", 0))), int(f.get("peak", 0)))


## Kaçak dostun Bingo durumu: "alive" / "dead" / ""
static func bingo_status(id: String) -> String:
	if Game.profile.is_empty() or not Game.profile.has("bingo"):
		return ""
	for e in Game.profile["bingo"].get("list", []):
		if String(e.get("friend_id", "")) == id:
			return String(e.get("status", ""))
	return ""


# ------------------------------------------------------------------ dünyada eşlik
func _active() -> bool:
	if pr().is_empty() or Game.player == null or not is_instance_valid(Game.player):
		return false
	if Exams.cur != "" or int(ChuninExam.stage) != 0:
		return false
	var life = get_parent().get_node_or_null("VillageLife")
	if life and life.interiors and life.interiors.inside != "":
		return false
	return true


## Takım seninle gelir: dışarıda ve dövüş geçen iç mekânlarda (mağara / deney ini); dükkân ve evlerde kapıda bekler
func _party_ok() -> bool:
	if _active():
		return true
	if pr().is_empty() or Game.player == null or Exams.cur != "" or int(ChuninExam.stage) != 0:
		return false
	# kaçak sığınağı (örgütün üssü): takım Kara Cerrah'a kadar gelir (dosta göz nakli için yanında olmalı)
	return Interiors.inst != null and (Interiors.inst.inside.begins_with("lair_") or Interiors.inst.inside == "rogue_hideout")


func _despawn(m: Dictionary) -> void:
	var n = m.get("node")
	if n != null and is_instance_valid(n):
		FX.smoke_puff(n.global_position + Vector3.UP, 0.6, 8)
		n.queue_free()


func _spawn(id: String) -> Node:
	var f: Dictionary = all()[id]
	var e = Enemy.new()
	e.setup(arch(f))
	e.team = "player"
	e.set_meta("teammate", true)
	e.set_meta("respawn", false)
	e.set_meta("friend_id", id)
	get_tree().current_scene.add_child(e)
	if e.nameplate:
		e.nameplate.modulate = Color(0.55, 1.0, 0.75)
	var c = String(f.get("clan", ""))
	var ek: Array = f.get("eye", [0, 0])
	if int(ek[0]) > 0 and (c != "" or f.has("eye_sides")):   # klansız dosta da nakledilen göz (EyeSurgery.friend_*)
		EyeSurgery.apply_friend_eyes(e, f)
	if c != "":
		var tr = ClanTrait.new()
		tr.name = "ClanTrait"
		tr.clan = c
		tr.eye_kind = int(ek[0])
		e.add_child(tr)
	var pp = Game.player.global_position
	var back = -Game.player.face_dir() if Game.player.has_method("face_dir") else Vector3.BACK
	var q = pp + back * 4.0 + back.cross(Vector3.UP) * randf_range(-3.0, 3.0)
	q.y = Game.jutsu_floor_at(q).y
	e.global_position = q
	e.home = q
	FX.smoke_puff(q + Vector3.UP, 0.8, 10)
	return e


## Köydeyken takımda olmayan bir dostun ara sıra seni görüp yanına gelir (düşmanların da gelir: laf atar)
func _visit(dt: float) -> void:
	visit_t -= dt
	if visitor != null and is_instance_valid(visitor):
		if visitor.global_position.distance_to(Game.player_anchor()) > 90.0 or visit_t < -150.0:
			visitor.vanish()
			visitor = null
		elif visitor.global_position.distance_to(Game.player.global_position) > 3.5:
			visitor.goal = Game.player.global_position
		return
	if visit_t > 0.0:
		return
	visit_t = randf_range(120.0, 240.0)
	if Orgs.is_rogue():
		# kaçakken dostların (kaçak olanlar) sığınakta seni bulur
		if Game.player.global_position.distance_to(Orgs.hideout_pos()) > 70.0:
			return
	else:
		var v = Game.village(Progress.home())
		if v.is_empty() or Game.to_map(Game.player.global_position).distance_to(Vector2(v["x"], v["y"])) > float(v["r"]):
			return
	var trio := _orphan_trio()
	var cands = all().keys().filter(func(k): return not all()[k].get("party", false) and available(all()[k]) and not String(all()[k].get("wid", "")) in trio)
	if cands.is_empty():
		return
	var id = String(cands.pick_random())
	var f: Dictionary = all()[id]
	var d = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 16.0
	visitor = _spawn_npc(id, Game.player.global_position + d, true)
	visit_t = 0.0
	var b = int(f["bond"])
	Hud.msg(("%s seni gördü, yanına geliyor." if b >= 0 else "%s sana doğru geliyor... pek dostça görünmüyor.") % f["name"], level_color(b))


## Amegakure'nin üç yetimi birlikte gezer (WorldAkatsuki yürütür): tanıdık olsalar da ziyaretçi olarak tek başına gelmezler
## (2026-12-14 Discord: arkadaş olunca Rinnegan'lı çocuk ötekilerle gezmeyi bırakıyordu)
static func _orphan_trio() -> Array:
	var o = pr().get("orphans", {})
	if not o is Dictionary or pr().get("orphan_start", false):
		return []
	return [String(pr().get("aka_heir", "")), String(o.get("lead", "")), String(o.get("girl", ""))].filter(func(x): return x != "")


var _prep_looks := {}   # id -> sahneye girmeden hazırlanan görünüş


func _npc_look(id: String) -> Dictionary:
	var f: Dictionary = all()[id]
	var lk = look_of(f)
	if f.get("medic", false):
		Gear.preview_set_look(lk, "set_iryonin")   # şifacı dost iryō-nin kıyafetiyle
		lk["set_id"] = "set_iryonin"
	elif int(f.get("rank", 0)) >= 1 and lk.get("set_id") in [null, ""] and String(f.get("beast", "")) == "":   # jinchūriki: köyde göründüğü kıyafetle
		# seti olmayan eski kayıt köyünün üniformasını giyer; tanıştığın kıyafeti (klan / jōnin seti) olan kendi kıyafetinde kalır
		# (2026-12-07 oyuncu: Uchiha jōnin kıyafetliyle tanıştım, konuşunca köy kıyafetine döndü)
		LazyFx.g("Outfits").village_set(lk, Progress.home(), int(f.get("rank", 0)) >= 2)
	lk["keep_hair"] = true
	return lk


## Tanıdığın yüzü / saçı hazır mı (değilse arka planda başlar): hazır olmadan sahneye girerse saçı karede hesaplanıp
## oyunu takıyordu (300 ms). Hazırlanan görünüş saklanır, kişi aynı görünüşle doğar.
func npc_ready(id: String) -> bool:
	if not _prep_looks.has(id):
		_prep_looks[id] = _npc_look(id)
	return CharacterModel.prepare(_prep_looks[id])


## Dostu dünyada köylü olarak doğur (ziyaret / haritada bulma); walk: oyuncuya yürüsün
func _spawn_npc(id: String, at: Vector3, walk: bool) -> Villager:
	var f: Dictionary = all()[id]
	var vg: Villager
	if String(f.get("clan", "")) != "":
		var r = ClanResident.new()
		r.clan = String(f["clan"])
		r.vid = String(f.get("village", "konoha"))
		r.given = String(f["name"])
		var ek: Array = f.get("eye", [0, 0])
		r.eye_kind = int(ek[0])
		r.eye_lvl = int(ek[1])
		r.lines_override = ClanWorld.LORE.get(r.clan, ["Köyümüzü korumak görevimiz."])
		vg = r
	else:
		vg = Villager.new()
	vg.role = "nurse"
	var lk: Dictionary = _prep_looks[id] if _prep_looks.has(id) else _npc_look(id)
	_prep_looks.erase(id)
	vg.look_extra = lk
	vg.display_override = String(f["name"])
	vg.set_meta("friend_id", id)
	get_parent().add_child(vg)
	var ek0: Array = f.get("eye", [0, 0])
	if String(f.get("clan", "")) == "" and int(ek0[0]) > 0 and not f.has("eye_sides") and vg.get("model") and vg.model:
		# klansız ama gözü olan dünya kişisi (Rinnegan'lı yetim...): düz köylü olarak doğup gözsüz görünüyordu (2026-12-14 Discord)
		vg.model.set_dojutsu_eyes(int(ek0[0]), int(ek0[1]), int(ek0[0]), int(ek0[1]), false)
	if f.has("eye_sides") and vg.get("model") and vg.model:   # nakille göz başına dōjutsu (tek göz — Kakashi): gündelik hayatta Mangekyō kapalı
		var sd: Array = f["eye_sides"]
		var vv = []
		for s in sd:
			vv.append([1, 3] if int(s[0]) in [4, 5] else [int(s[0]), int(s[1])])
		vg.model.set_dojutsu_eyes(int(vv[0][0]), int(vv[0][1]), int(vv[1][0]), int(vv[1][1]), false)
	var q = at
	q.y = Game.ground_height(q.x, q.z)
	vg.global_position = q
	vg.home = q
	vg.goal = Game.player.global_position if walk else q
	if not walk:
		vg.wander_r = 3.0
	return vg


## Haritada bul: dostun bulunduğu yer (sabit yeri / tanıştığınız yer; kaçaksa Bingo bölgesi ya da sığınak)
static func where(id: String) -> Vector3:
	var f: Dictionary = all().get(id, {})
	if f.is_empty() or String(f.get("status", "")) == "öldü":
		return Vector3.INF
	if String(f.get("status", "")) == "kaçak":
		if f.has("lair"):   # bağışladığın kaçak: kendi gizli kampı
			return Game.from_map(Vector2(float(f["lair"][0]), float(f["lair"][1])))
		if Orgs.is_rogue():
			return Orgs.hideout_spawn() + Vector3(3, 0, 0)
		for e in Game.profile.get("bingo", {}).get("list", []):
			if String(e.get("friend_id", "")) == id and String(e.get("status", "")) == "alive":
				var a: Array = e.get("area", e.get("hide", [0, 0]))
				return Game.from_map(Vector2(float(a[0]), float(a[1])))
		return Vector3.INF
	if String(f.get("kage", "")) != "" or String(f.get("status", "")) != "":
		return Vector3.INF
	if id == HomeLife.host_id() and HomeLife.host_home():   # eşin / annen evde: kapının önü işaretlenir (kendisi içeride)
		var hd = HomeLife.door_pos()
		if hd != Vector3.INF:
			return hd
	return _job_pos(f)   # işine göre: kapıda nöbet, antrenman alanı, evi; görevdeyse köy dışında (bilinmez)


static func show_on_map(id: String) -> void:
	# 2026-12-14 Discord (hauw): kaçakken annemi haritada gösterdim, "vardın" dedi ama kimse yok — köyde kalan yakınlar dışarıda
	# doğmaz (kaçağı görmezden gelirler); aileni ancak gece evinde gizlice görürsün: evin kapısı işaretlenir
	var f0: Dictionary = all().get(id, {})
	if Orgs.is_rogue() and not f0.is_empty() and String(f0.get("status", "")) == "" and not is_rogue(f0):
		if LazyFx.g("KinDrama").is_family(id) and HomeLife.door_pos() != Vector3.INF:
			var hd: Vector3 = HomeLife.door_pos()
			Game.profile["waypoint"] = [hd.x, hd.y, hd.z, LazyFx.g("Lang").t("Evin (gece gizlice)")]
			Game.profile["track"] = "waypoint"
			Game.profile.erase("find_friend")
			Hud.msg(LazyFx.g("Lang").t("Kaçaksın: %s seni köyde açıkta görmez. Ailenle ancak gece evinde, gizlice buluşabilirsin; evin işaretlendi.") % String(f0["name"]), Color(0.95, 0.8, 0.5), 7.0)
		else:
			Hud.msg(LazyFx.g("Lang").t("Kaçaksın: %s köyde kaldı ve artık seninle görüşmüyor.") % String(f0["name"]), Color(1, 0.7, 0.5), 6.0)
		return
	var p = where(id)
	if p == Vector3.INF:
		var ff: Dictionary = all().get(id, {})
		Hud.msg("%s görevde, köy dışında. Yolda karşılaşabilirsin." % ff.get("name", "") if job_of(ff) == "görev" and String(ff.get("status", "")) == "" else "Nerede olduğunu bilmiyorsun.", Color(1, 0.7, 0.4))
		return
	Game.profile["waypoint"] = [p.x, p.y, p.z, "Dost: %s" % all()[id]["name"]]
	Game.profile["track"] = "waypoint"
	Game.profile["find_friend"] = id
	Hud.msg("%s haritada işaretlendi (ışık sütunu). L: görev / diğer hedeflere geri dön." % all()[id]["name"], Color(0.6, 1.0, 0.75))



## ---------------------------------------------------------------- dinamik işler, yerler, olaylar
## İş: nöbet (köy kapısı), antrenman (köyün antrenman yeri), evde (yaşadığı yer), görev (köy dışında: yolda karşılaşılabilir)
const JOBS := [["nöbet", 25], ["antrenman", 25], ["evde", 30], ["görev", 20]]
## Aile/arkadaş satırlarında kısa yer bilgisi (nerede olduğunu menüden bilmek için)
static func where_text(id: String) -> String:
	var f: Dictionary = all().get(id, {})
	if f.is_empty():
		return "?"
	var st = String(f.get("status", ""))
	if st == "öldü":
		return LazyFx.g("Lang").t("öldü")
	if st == "kaçak":
		return LazyFx.g("Lang").t("kaçak")
	if st == "hapiste":
		return LazyFx.g("Lang").t("hapiste")
	if f.get("party", false):
		return LazyFx.g("Lang").t("takımında, yanında")
	if f.get("abducted", false):
		return LazyFx.g("Lang").t("kaçırıldı")
	if Orgs.is_rogue() and st == "" and LazyFx.g("KinDrama").is_family(id):
		return LazyFx.g("Lang").t("köyde — gece gizlice evine uğrayabilirsin")
	if not available(f):
		# tanıdıklar listesiyle aynı kural: yara bu ayrılışınki mi (iyileşip sonra göreve çıkanda eski yara kaydı kalıyordu: Aile sekmesi
		# "hastanede", liste "görevde" diyordu — Discord yaparque.png)
		return LazyFx.g("Lang").t("hastanede") if in_hospital(f) else LazyFx.g("Lang").t("köy dışında (görev)")
	return LazyFx.g("Lang").t(String(JOB_NAMES.get(job_of(f), "Evde")).to_lower()) + LazyFx.g("Lang").t("  (tıkla: haritada göster)")


const JOB_NAMES := {"nöbet": "Kapıda nöbette", "antrenman": "Antrenmanda", "evde": "Evde", "görev": "Görevde (köy dışında)", "hastane": "Hastanede"}
var present := {}   # id -> köylü düğümü (işinin başında duran dost)
var fights: Array = []   # [{fid, foes, ally, at, t, title}]
var _wt := 0.0
var _enc_t := 600.0
var _plot_t := 900.0


## Sahnedeki yönetici: ağaca girince kendini kaydeder (eskiden her çağrı 128 bin düğümlük ağacı arıyordu, kare başına ~20 ms)
static var _inst: Friends = null


static func inst() -> Friends:
	return _inst if is_instance_valid(_inst) else null


func _enter_tree() -> void:
	_inst = self


func _exit_tree() -> void:
	if _inst == self:
		_inst = null


static func job_of(f: Dictionary) -> String:
	var j = String(f.get("job", "evde"))
	# gece ev halkı (annen, baban, kardeşin, eşin) evdedir: menü "antrenmanda" derken adam sofrada oturuyordu
	if j != "görev" and j != "evde" and HomeLife.night() and _household(f):
		return "evde"
	return j


static func _household(f: Dictionary) -> bool:
	var ids = [spouse_id()]
	for rel in ["anne", "baba", "kardeş"]:
		ids.append(LazyFx.g("Kin").id_of(rel))
	for id in ids:
		if id != "" and all().has(id) and is_same(all()[id], f):
			return true
	return false


static func _job_pos(f: Dictionary) -> Vector3:
	var v = Game.village(String(f.get("village", Progress.home())))
	if v.is_empty():
		return Vector3.INF
	var c = Vector2(float(v["x"]), float(v["y"]))
	var r = float(v["r"])
	var seed_a = float(hash(String(f.get("name", ""))) % 1000) / 1000.0
	match job_of(f):
		"nöbet":
			var gates: Array = v.get("gates", [180.0])
			var g = float(gates[int(seed_a * 97.0) % maxi(1, gates.size())])
			var gp = c + Vector2(sin(deg_to_rad(g)), cos(deg_to_rad(g))) * (r * 0.9) + Vector2(seed_a * 10.0 - 5.0, 0)
			return Game.from_map(gp)
		"antrenman":
			return Game.from_map(c + Vector2(cos(seed_a * TAU), sin(seed_a * TAU)) * r * 0.35)
		"hastane":   # şifacı lakaplı (Epithet.job_for): köyünün hastanesinin önünde
			var hq: Vector3 = Exams.find_point(["hospital"], String(f.get("village", Progress.home())))
			return hq + Vector3(seed_a * 6.0 - 3.0, 0.0, 3.0)
		"görev":
			return Vector3.INF
	var h = f.get("home")
	if h is Array and h.size() >= 3 and not f.has("from_fall"):   # köyü yıkılıp taşınanın eski evi eski köyde kaldı: yeni köyünde
		return Vector3(float(h[0]), float(h[1]), float(h[2]))
	return Game.from_map(c)


## Eşin seninle aynı evde yaşar: köyü senin köyündür (tek doğru kaynak). Köyün yıkılınca başka köye sığınan, başka köyden
## evlendiğin ya da sığınmacı olarak köy değiştirdiğinde geride kalan eş senin (ayakta olan) köyüne taşınır. Eskiden eşin
## kaydı sığınak köyde kalıp ev sahnesi / gece "evde" yeri eski köyü gösteriyordu: harita işareti iki köy arasında gidip geliyordu.
static func _spouse_sync() -> void:
	var sid = spouse_id()
	if sid == "" or not all().has(sid) or Orgs.is_rogue():
		return
	var f: Dictionary = all()[sid]
	var hv = Progress.home()
	if String(f.get("village", hv)) == hv or String(f.get("status", "")) != "" or f.get("rogue", false) or String(f.get("kage", "")) != "" \
			or LazyFx.g("VillageFall").down(hv):
		return
	f["village"] = hv
	f.erase("home")
	f.erase("from_fall")
	var vn = WorldPeople.vname(hv)
	log_event(f, "Seninle aynı evde yaşamak için %s köyüne taşındı" % vn)
	if Game.player != null:
		Hud.msg("%s seninle aynı evde yaşamak için %s köyüne taşındı." % [String(f.get("name", "")), vn], Color(1, 0.75, 0.8), 7.0)


## Kaçağın gizli kampı: çadır, kamp ateşi, eşya (kaçak düğümüyle birlikte gelir/gider)
func _lair_props(n: Node3D) -> void:
	var root = Node3D.new()
	root.top_level = true
	n.add_child(root)
	root.global_position = n.global_position
	var b = MB.new()
	var gy = func(x: float, z: float) -> float: return Game.ground_height(n.global_position.x + x, n.global_position.z + z) - n.global_position.y
	# çadır ateşe bakar; ateş, tencere sehpası, sandık, kütük oturak, kurumaya asılmış bez
	LazyFx.g("CampKit").tent(b, Transform3D(Basis(Vector3.UP, deg_to_rad(60.0)), Vector3(-3.6, gy.call(-3.6, -2.4), -2.4)), Color(0.5, 0.45, 0.35))
	LazyFx.g("CampKit").campfire(b, Transform3D(Basis(), Vector3(1.6, gy.call(1.6, 0.6), 0.6)))
	b.add("box", Vector3(-1.4, gy.call(-1.4, 2.4) + 0.3, 2.4), Vector3(0.7, 0.6, 0.5), Color(0.45, 0.32, 0.2), Vector3(0, 20, 0))
	b.add("box", Vector3(-1.4, gy.call(-1.4, 2.4) + 0.62, 2.4), Vector3(0.74, 0.06, 0.54), Color(0.35, 0.25, 0.15), Vector3(0, 20, 0))
	b.add("cyl", Vector3(3.6, gy.call(3.6, -0.2) + 0.22, -0.2), Vector3(0.44, 1.5, 0.44), Color(0.42, 0.3, 0.18), Vector3(90, 70, 0), 8)
	var mi = MeshInstance3D.new()
	mi.mesh = b.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	LazyFx.g("CampKit").fire_fx(root, root.global_position + Vector3(1.6, gy.call(1.6, 0.6), 0.6))


## Tanıdığın klanı kayda yazılır: dünyadaki gerçek kişiden, yoksa soyadından (eskiden yol / takım tanışmalarında boş kalıyor,
## oyun yeniden açılınca kişi klansız görünüyordu). Eski kayıtlardaki tanıdıklar da böyle düzelir.
static func fill_clan(f: Dictionary) -> void:
	f["clan_ck"] = true
	if not String(f.get("clan", "")) in ["", "none"]:
		return
	var nm = String(f.get("name", ""))
	var c = ""
	for q in WorldPeople.all().values():
		if String(q.get("name", "")) == nm:
			c = String(q.get("clan", ""))
			f["wid"] = String(q["id"])
			if c != "":
				f["eye"] = (q.get("eye", [0, 0]) as Array).duplicate()
				f["element"] = String((q["els"] as Array)[0])
			break
	if c == "":
		var sur = nm.split(" ")[0]
		for k in Data.clans:
			if k != "none" and ClanWorld.clan_name(String(k)) == sur:
				c = String(k)
				break
	if c == "":
		return
	f["clan"] = c
	if String(f.get("title", "")).ends_with("ninjası"):
		f["title"] = "%s klanı" % ClanWorld.clan_name(c)


func _world_tick(dt: float) -> void:
	_wt -= dt
	if _wt > 0.0:
		_fights_tick(dt)
		return
	_wt = 1.0
	for cf in all().values():
		if not cf.has("clan_ck"):
			fill_clan(cf)
	_spouse_sync()
	_funeral_tick()
	LazyFx.g("RogueBonds").tick()
	var now = Time.get_unix_time_from_system()
	var pp = Game.player.global_position
	# işler değişir
	for id in all():
		var f: Dictionary = all()[id]
		if String(f.get("status", "")) != "" or f.get("party", false):
			continue
		if now >= float(f.get("job_until", 0.0)):
			var tot = 0
			for jb in JOBS:
				tot += int(jb[1])
			var r = randi() % tot
			for jb in JOBS:
				r -= int(jb[1])
				if r < 0:
					f["job"] = LazyFx.g("Epithet").job_for(f, String(jb[0]))   # lakabı olan (eski sen) gününü lakabının işiyle geçirir
					break
			f["job_until"] = now + randf_range(360.0, 840.0)
	# işinin başında: yakınındaysan orada durur (sen gidersin; o sana gelmez)
	for id in present.keys():
		var n = present[id]
		if not is_instance_valid(n) or n.global_position.distance_to(pp) > 110.0 or not all().has(id) or not available(all()[id]) or all()[id].get("party", false):
			if is_instance_valid(n):
				n.queue_free()
			present.erase(id)
	var spawned = 0
	var busy_id = String(act.get("id", ""))   # birlikte bir şey yapılan dost ikinci kez yerinde belirmez
	if busy_id != "" and present.has(busy_id):
		var pn = present[busy_id]
		if is_instance_valid(pn) and pn != act.get("node") and pn != act.get("orig"):
			pn.queue_free()
			present.erase(busy_id)
	for id in all():
		if present.has(id) or spawned >= 1 or id == busy_id:
			continue
		var f: Dictionary = all()[id]
		if not available(f) or f.get("party", false):
			continue
		var p = where(id)
		if p == Vector3.INF or p.distance_to(pp) > 70.0:
			continue
		if id == HomeLife.host_id() and HomeLife.host_home():
			continue   # evin içinde
		if is_instance_valid(Wedding.cur) and Wedding.cur.sid == id:
			continue   # tören alanında
		var here = false
		for n in get_tree().get_nodes_in_group("talkers"):
			if String(n.get_meta("friend_id", "")) == id:
				here = true
		if here:
			continue
		if not npc_ready(id):
			continue   # sonraki turda yeniden bakılır
		present[id] = _spawn_npc(id, p, false)
		if all()[id].get("rogue", false):
			_lair_props(present[id])
		spawned += 1
	# işaretlenen dosta varınca
	var fid = String(Game.profile.get("find_friend", ""))
	if fid != "" and all().has(fid):
		var fp = where(fid)
		if fp != Vector3.INF and pp.distance_to(fp) < 45.0:
			Game.profile.erase("find_friend")
			if not available(all()[fid]):
				Hud.msg("%s şu an burada değil (%s)." % [all()[fid]["name"], "görevde" if job_of(all()[fid]) == "görev" else "köyde yok"], Color(1, 0.75, 0.5))
	# yolda: görevdeki dost saldırıya uğramış (köy dışındaysan)
	var quiet_now = Missions.quiet()   # görev / antrenman / sınav sırasında araya olay girmez
	if not quiet_now:
		_enc_t -= 1.0
	if _enc_t <= 0.0 and fights.is_empty():
		_enc_t = randf_range(600.0, 1000.0)
		# olay sıklığı tanıdık sayısıyla orantılı: 5 kişilik çevrede herkes sırayla pusuya düşmez (20 tanıdıkta eski sıklık)
		if LazyFx.g("Crime")._village_at(pp) == "" and randf() < clampf(all().size() / 20.0, 0.1, 1.0):
			var onm = all().keys().filter(func(k): return String(all()[k].get("status", "")) == "" and job_of(all()[k]) == "görev" and not all()[k].get("party", false) and not LazyFx.g("KinDrama").is_family(String(k)))
			if not onm.is_empty():
				var id2 = String(onm.pick_random())
				# pusu tanıdığın GERÇEKTEN bulunduğu yerde olur (köyünden çıkan yolun üstü); yanına ışınlanmaz.
				# Yakınındaysa (1,2 km) haberini alırsın ve gidersen yardım edersin; uzaktaysa olay sensiz sonuçlanır.
				var sp2 = _mission_spot(all()[id2])
				if sp2 != Vector3.INF and sp2.distance_to(pp) < 1200.0:
					Hud.msg("Haber: %s görev yolunda pusuya düşmüş (%d m). Haritada işaretlendi." % [all()[id2]["name"], int(sp2.distance_to(pp))], Color(1, 0.75, 0.5), 7.0)
					ambush(id2, ["bandit", "rogue"].pick_random(), randi_range(3, 5), "Yol pususu", true, sp2)
				elif randf() < 0.3:
					all()[id2]["away"] = now + 600.0
					LazyFx.g("Friends").log_event(all()[id2], "Görev yolunda pusuya düştü, yaralı döndü")
					all()[id2]["news"] = "Görev yolunda pusuya düştük. Ucuz atlattım, birkaç gün dinleneceğim."
	# arka planda ilerleyen planlar
	if not quiet_now:
		_plot_t -= 1.0
	if _plot_t <= 0.0:
		_plot_t = randf_range(500.0, 900.0)
		_plot_tick()


## Planlar kendi kendine ilerler: dost planı kurar, sana açar; kötü planlar ANBU'ya yakalanabilir (Kage görevi verir),
## başarıya yaklaşırsa acil olay olur, kimi zaman da başarır.
func _plot_tick() -> void:
	var fs = all()
	var cands = fs.keys().filter(func(k): return String(fs[k].get("status", "")) == "" and not fs[k].has("plot"))
	if not cands.is_empty() and randf() < 0.35:
		var id = String(cands.pick_random())
		_ensure_persona(fs[id])
		LazyFx.g("FriendPlots").start(id)
		return
	for id in fs:
		var f: Dictionary = fs[id]
		var p: Dictionary = f.get("plot", {})
		if p.is_empty() or String(p.get("stage", "")) == "done" or String(f.get("status", "")) != "":
			continue
		var sc = LazyFx.g("FriendPlots").scenario(String(p["id"]))
		if sc.is_empty() or sc["good"]:
			# iyi planı sen dinlemezsen bir süre sonra kendi başına yapar
			if Time.get_unix_time_from_system() - float(p.get("t", 0.0)) > 1800.0:
				p["stage"] = "done"
				LazyFx.g("Friends").log_event(f, "%s planını kendi başına yürüttü" % sc.get("title", ""))
			continue
		if Time.get_unix_time_from_system() - float(p.get("t", 0.0)) < 600.0:
			continue
		var r = randf()
		if r < 0.35:
			p["stage"] = "done"
			_kage_order(id, sc, false)
		elif r < 0.55:
			p["stage"] = "done"
			_kage_order(id, sc, true)
		elif r < 0.72:
			p["stage"] = "done"
			LazyFx.g("FriendPlots")._outcome(id, sc, false)
		return


## ANBU kötü planı fark etti: Kage sana durdurma görevi verir (acil = plan başarıya çok yakın)
func _kage_order(id: String, sc: Dictionary, urgent: bool) -> void:
	var f: Dictionary = all()[id]
	# Kage A-rank emri Chūnin'e, S-rank (acil) emri Jōnin'e verir; genin/akademi öğrencisine değil — işi ANBU halleder
	if int(pr().get("rank", 0)) < (3 if urgent else 2) or Orgs.is_rogue():
		log_event(f, "ANBU '%s' planını bozdu" % sc.get("title", ""))   # seninle ilişkisi bundan bozulmaz
		Hud.msg("Köyde fısıltı: ANBU, %s'in gizli bir planını son anda bozmuş." % f["name"], Color(0.85, 0.8, 0.95), 6.0)
		return
	var vid = String(f.get("village", Progress.home()))
	var kt = Kage.kage_name(vid)
	var lv = int(pr().get("level", 1))
	var at = Missions._spot(vid, 250, 600)
	var m = {"title": ("ACİL: " if urgent else "") + "%s'i Durdur" % f["name"], "rank": "A" if not urgent else "S", "village": vid, "giver": kt,
		"hook": "Friends.order_done", "fid": id,
		"brief": "ANBU raporu: %s, '%s' adlı bir plan yürütüyor. %s Onu durdur — gerekirse zorla." % [f["name"], sc["title"], "Plan başarıya çok yakın, vakit yok!" if urgent else ""],
		"steps": [{"kind": "kill", "at": at, "enemy": "rogue", "n": 3 if not urgent else 4, "camp": true,
			"boss": {"name": "%s (hain)" % f["name"], "hp": 900.0 + lv * 40.0, "level": lv + 2, "power": 1.6 + lv * 0.02, "flee": false},
			"text": "%s ve adamlarını yen." % f["name"]}]}
	Hud.banner("ANBU RAPORU" if not urgent else "ACİL OLAY", "%s'in planı ortaya çıktı: %s" % [f["name"], sc["title"]], Color(1, 0.5, 0.35))
	if Missions.active().is_empty():
		Hud.dialog(kt, String(m["brief"]), [{"label": "Görevi kabul et", "cb": func(): Missions.accept(m)},
			{"label": "Reddet (ANBU halleder)", "cb": func(): _anbu_handles(id, sc, urgent)}])
	else:
		_anbu_handles(id, sc, urgent)


func _anbu_handles(id: String, sc: Dictionary, urgent: bool) -> void:
	var f: Dictionary = all()[id]
	if urgent and randf() < 0.5:
		LazyFx.g("FriendPlots")._outcome(id, sc, false)   # yetişemediler: plan başarılı oldu (ya da patladı)
	else:
		f["status"] = "hapiste"
		f["party"] = false
		LazyFx.g("Friends").log_event(f, "ANBU tarafından tutuklandı")
		Hud.msg("ANBU %s'i tutukladı." % f["name"], Color(0.8, 0.85, 1.0), 5.0)


## Kage görevi bitti: hain dost yakalandı (canlı yakalanması zor: çoğu dövüşte düşer)
func order_done(m: Dictionary, ok: bool) -> void:
	var id = String(m.get("fid", ""))
	if not ok or not all().has(id):
		return
	var f: Dictionary = all()[id]
	f["status"] = "öldü" if randf() < 0.6 else "hapiste"
	f["party"] = false
	LazyFx.g("Friends").log_event(f, "Kage'nin emriyle onu durdurdun (%s)" % ("öldü" if f["status"] == "öldü" else "tutuklandı"))
	Missions._rep(String(f.get("village", Progress.home())), 25)


## Görevdeki tanıdığın dünyadaki yeri: köyünden çıkan yollardan birinin üstünde, köyden 300-1500 m ötede (göreve göre sabit).
static func _mission_spot(f: Dictionary) -> Vector3:
	var vid = String(f.get("village", Progress.home()))
	var v = Game.village(vid)
	if v.is_empty():
		return Vector3.INF
	var rs = Game.roads.filter(func(r): return String(r["kind"]) == "road" and (String(r["a"]) == vid or String(r["b"]) == vid))
	if rs.is_empty():
		return Vector3.INF
	var h = absi(hash(String(f.get("name", "")) + str(int(float(f.get("job_until", 0.0))))))
	var rd: Dictionary = rs[h % rs.size()]
	var pts: Array = Array(rd["pts"])
	if String(rd["a"]) != vid:
		pts.reverse()
	var c = Vector2(float(v["x"]), float(v["y"]))
	var want = float(v["r"]) + 300.0 + float((h / 7) % 1200)
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		if b.distance_to(c) >= want:
			var da = a.distance_to(c)
			var t = clampf((want - da) / maxf(b.distance_to(c) - da, 1.0), 0.0, 1.0)
			return Game.from_map(a.lerp(b, t))
	return Vector3.INF


## Yakında dövüş: düşmanlar + (ally ise) dost yanında savaşır. Kazanırsan bağ, kaybedersen dost ölebilir.
func ambush(id: String, kind: String, n: int, title: String, ally: bool, spot := Vector3.INF) -> void:
	if int(ChuninExam.stage) != 0 or Exams.cur != "":
		return   # sınav sürerken pusu olayı yok
	if Game.player == null:
		return
	var f: Dictionary = all()[id]
	var pp = Game.player.global_position
	var dir = Vector3.FORWARD
	var cam = get_viewport().get_camera_3d()
	if cam:
		dir = -cam.global_transform.basis.z
		dir.y = 0.0
		dir = dir.normalized()
	var at = Missions.open_ground(pp + dir * 25.0, 25.0)   # birlikte gittiğiniz iş: yanında
	if spot != Vector3.INF:
		at = Missions.open_ground(spot, 25.0)   # dünyadaki gerçek yeri (yanına ışınlanmaz)
	var foes = []
	var lv = int(pr().get("level", 1))
	for i in 1:   # 1v1: kalabalık yerine tek güçlü düşman
		var a = Enemy.archetype(kind, i)
		a["respawn"] = false
		a["level"] = Enemy.world_level(at)
		a["hp"] = (120.0 + a["level"] * 14.0) * 2.0
		a["power"] = 1.0 + a["level"] * 0.025
		a["xp"] = 30 + a["level"] * 8
		a["ryo"] = 20 + a["level"] * 4
		Enemy.toughen(a, n, "B")
		var e = Enemy.new()
		e.setup(a)
		get_tree().current_scene.add_child(e)
		var q = Missions.open_ground(at + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)), 20.0)
		e.global_position = q
		e.home = q
		foes.append(e)
	var al = null
	if ally:
		al = _spawn(id)
		al.global_position = Missions.open_ground(at, 20.0)
		al.home = al.global_position
		al.set_meta("teammate", true)
	Game.profile["waypoint"] = [at.x, at.y, at.z, "Olay: %s" % title]
	Game.profile["track"] = "waypoint"
	fights.append({"fid": id, "foes": foes, "ally": al, "at": at, "t": 0.0, "title": title, "grace": 60.0 + at.distance_to(pp) / 5.0})


func _fights_tick(dt: float) -> void:
	for fg in fights.duplicate():
		fg["t"] = float(fg["t"]) + dt
		var alive = (fg["foes"] as Array).filter(func(e): return is_instance_valid(e) and not e.is_dead())
		var al = fg["ally"]
		var ally_dead = al != null and (not is_instance_valid(al) or al.is_dead())
		var far = Game.player.global_position.distance_to(fg["at"]) > 250.0 and float(fg["t"]) > float(fg.get("grace", 60.0))   # uzaktaysa yola çıkacak kadar süre
		var id = String(fg["fid"])
		if not all().has(id):
			fights.erase(fg)
			continue
		var f: Dictionary = all()[id]
		if alive.is_empty() or ally_dead or far or float(fg["t"]) > 400.0 + float(fg.get("grace", 60.0)):
			fights.erase(fg)
			if Game.profile.has("waypoint") and String(Game.profile["waypoint"][3]).begins_with("Olay:"):
				Game.profile.erase("waypoint")
			if alive.is_empty() and not ally_dead:
				add_bond(id, 10)
				LazyFx.g("Friends").log_event(f, "%s: birlikte kazandınız" % fg["title"])
				Hud.msg("%s: \"Sen olmasan bitmiştim. Borçluyum.\"" % f["name"], Color(0.6, 1.0, 0.75), 5.0)
			elif ally_dead or (far and randf() < 0.35):
				if randf() < 0.15:
					LazyFx.g("KinDrama").slain(id, al, fg["foes"], fg["at"], "%s sırasında öldü" % fg["title"])
				else:
					f["away"] = Time.get_unix_time_from_system() + 600.0
					LazyFx.g("Friends").log_event(f, "%s: ağır yaralandı" % fg["title"])
			if is_instance_valid(al):
				FX.smoke_puff(al.global_position + Vector3.UP, 0.6, 8)
				al.queue_free()


## İhanet: dost sana saldırır (yanında 2 kiralık kaçakla)
func betray_attack(id: String) -> void:
	var f: Dictionary = all()[id]
	f["party"] = false
	f["bond"] = -100
	f["status"] = "kaçak"
	LazyFx.g("Friends").log_event(f, "Sana pusu kurdu")
	var e = _spawn(id)
	e.team = "enemy"
	e.set_meta("teammate", false)
	e.target = Game.player
	if e.nameplate:
		e.nameplate.modulate = Color(1, 0.4, 0.35)
	e.display_name = "%s (HAİN)" % f["name"]
	Hud.banner("İHANET", "%s sana arkadan saldırdı!" % f["name"], Color(1, 0.3, 0.25))


## Hırsızlıktan sonra: köylüysen Kage'ye bildir (tutuklanır, paran geri gelir); kaçaksan kanun yok — peşine düş, kavgayla al
func theft_dialog(id: String) -> void:
	var f: Dictionary = all()[id]
	var amt = int(f.get("stolen", 0))
	var opts: Array = []
	if not Orgs.is_rogue():
		opts.append({"label": "%s'ye bildir" % Progress.home_info().get("kage", "Kage"), "cb": func():
			f["status"] = "hapiste"
			f["party"] = false
			Progress.add_ryo(amt)
			f["stolen"] = 0
			LazyFx.g("Friends").log_event(f, "Hırsızlıktan tutuklandı")
			Hud.banner("TUTUKLANDI", "%s yakalandı; çaldığı %d Ryō sana geri verildi." % [f["name"], amt], Color(0.7, 0.85, 1.0))})
	opts.append({"label": "Peşine düş (kavgayla geri al)", "cb": func(): _chase_thief(id)})
	opts.append({"label": "Bırak gitsin", "cb": func(): pass})
	Hud.dialog("Hırsızlık", "%s kesenden %d Ryō aldı ve kaçtı. Ne yapacaksın?" % [f["name"], amt], opts)


## Hırsızın izini sürersin: yakınında yakalarsın, dövüşürsün; yenince parayı geri alırsın (ölürse kaydı kalıcı)
func _chase_thief(id: String) -> void:
	var f: Dictionary = all()[id]
	f["party"] = false
	var e = _spawn(id)
	if e == null:
		return
	e.team = "enemy"
	e.set_meta("teammate", false)
	e.set_meta("stolen_ryo", int(f.get("stolen", 0)))
	e.set_meta("thief_id", id)
	var pp = Game.player.global_position
	var q = Missions.open_ground(pp + Game.player.face_dir() * 14.0, 6.0)
	e.global_position = q
	e.home = q
	e.target = Game.player
	if e.nameplate:
		e.nameplate.modulate = Color(1, 0.45, 0.35)
	e.display_name = "%s (HIRSIZ)" % f["name"]
	Hud.banner("PEŞİNDESİN", "%s kaçarken yakaladın!" % f["name"], Color(1, 0.55, 0.35))


## Hain ruhlu dostların küçük ihanetleri (yaşam olayı)
func _betrayal_event(id: String) -> void:
	var f: Dictionary = all()[id]
	# sevdiği kişiye kazık atmaz: karanlık işine ORTAK olmayı teklif eder (kötülükte anlaşabilirsiniz)
	if int(f.get("bond", 0)) >= 30:
		if not f.has("plot"):
			LazyFx.g("FriendPlots").start(id)
		return
	var r = randf()
	if f.get("party", false) and r < 0.35:
		betray_attack(id)
	elif r < 0.65:
		# kesene ancak yanındaysa (takımında) uzanabilir — uzaktaki biri "rastgele" çalamaz
		if not f.get("party", false):
			return
		var amt = int(int(pr().get("ryo", 0)) * randf_range(0.1, 0.2))
		Progress.add_ryo(-amt)
		keep_peak(f)
		f["bond"] = mini(int(f["bond"]), -40)
		f["party"] = false
		LazyFx.g("Friends").log_event(f, "Kesenden %d Ryō çaldı" % amt)
		if amt > 0:   # eskiden sessizdi: para kendi kendine azalıyor sanılıyordu
			Hud.msg("Kesen hafifledi... %s %d Ryō'nu çalıp ortadan kayboldu!" % [f["name"], amt], Color(1, 0.45, 0.4), 8.0)
			LazyFx.g("Journal").add("%s kesemden %d Ryō çaldı." % [f["name"], amt], "milestone")
		Hud.banner("HIRSIZLIK", "%s kesenden %d Ryō çalıp ortadan kayboldu!" % [f["name"], amt], Color(1, 0.5, 0.4))
		f["stolen"] = int(f.get("stolen", 0)) + amt
		theft_dialog(id)
	else:
		Missions._rep(Progress.home(), -15)
		if LazyFx.g("Crime").heat() > 0:
			Game.profile["flags"]["crime_heat"] = mini(100, LazyFx.g("Crime").heat() + 20)
		keep_peak(f)
		f["bond"] = mini(int(f["bond"]), -30)
		LazyFx.g("Friends").log_event(f, "Seni Kage'ye şikâyet etti")
		Hud.banner("İHBAR", "%s seni Kage'ye şikâyet etmiş (−15 itibar)." % f["name"], Color(1, 0.55, 0.45))


## Birlikte görev / öldürme bağı artırır (takımdakiler)
static func on_mission_done(rank: String) -> void:
	var risk: Array = {"D": [0.0, 0.03], "C": [0.005, 0.08], "B": [0.012, 0.12], "A": [0.025, 0.18], "S": [0.04, 0.22]}.get(rank, [0.01, 0.1])
	for id in party_ids():
		var f0: Dictionary = all()[id]
		if f0.get("student", false):
			f0["sm"] = int(f0.get("sm", 0)) + {"D": 1, "C": 1, "B": 2, "A": 3, "S": 4}.get(rank, 1)
			var need = [6, 20, 45]
			var rk = int(f0.get("rank", 0))
			if rk < 3 and int(f0["sm"]) >= int(need[rk]):
				f0["rank"] = rk + 1
				log_event(f0, "Senin eğitimin sayesinde %s oldu" % rank_label(f0))
				Hud.banner("ÖĞRENCİN %s OLDU" % rank_label(f0).to_upper(), "%s seninle çıktığı görevlerde büyüdü." % f0["name"], Color(0.7, 0.9, 1.0))
		var r = randf()
		if r < float(risk[0]):
			LazyFx.g("KinDrama").slain_far(String(id), "%s-rank görevde hayatını kaybetti" % rank)
			continue
		elif r < float(risk[0]) + float(risk[1]):
			injure(id, "görevde yaralandı")
			continue
		add_bond(id, {"D": 2, "C": 3, "B": 4, "A": 6, "S": 8}.get(rank, 3), true)
		var f: Dictionary = all()[id]
		f["love"] = mini(100, int(f.get("love", 0)) + 5) if romance_of(id) != "" else int(f.get("love", 0))
	if not party_ids().is_empty():
		Hud.msg("Takımdaki dostlarla bağınız güçlendi.", Color(0.6, 1.0, 0.75))


## Seninle flört/sevgili aşamasında olan başkasıyla evlenmez (diğerleri normal evlenir)
## flört / sevgili / evlilik yaşı: oyuncu da karşı taraf da 18 ve üstü
const ROMANCE_AGE := 18.0
static func romance_age_ok(f: Dictionary) -> bool:
	return Aging.player_years() >= ROMANCE_AGE and Aging.person_years(f) >= ROMANCE_AGE


static func likes_you(f: Dictionary) -> bool:
	return String(f.get("romance", "")) != ""


## İki tanıdık dost birbiriyle evlenir
static func _wed(a: String, b: String) -> void:
	var fa: Dictionary = all()[a]
	var fb: Dictionary = all()[b]
	var a_fem = String(fa["look"].get("gender", "m")) == "f"
	if not fa.has("family"):
		fa["family"] = []
	if not fb.has("family"):
		fb["family"] = []
	fa["family"].append({"rel": "Kocası" if a_fem else "Karısı", "name": fb["name"], "alive": true, "clan": String(fb.get("clan", "")), "fid": b})
	fb["family"].append({"rel": "Karısı" if a_fem else "Kocası", "name": fa["name"], "alive": true, "clan": String(fa.get("clan", "")), "fid": a})
	log_event(fa, "%s ile evlendi" % fb["name"])
	log_event(fb, "%s ile evlendi" % fa["name"])
	fa["news"] = "%s ile evlendik! İkimizi de tanıyorsun, düğüne gelmeliydin!" % fb["name"]
	fb["news"] = "%s ile evlendik. Bize bir ziyarete gel." % fa["name"]
	Hud.banner("DÜĞÜN", "%s ile %s evlendi!" % [fa["name"], fb["name"]], Color(1, 0.85, 0.6))


## ---------------------------------------------------------------- birlikte etkinlik: gerçekten gidilir, yapılır
## meal: en yakın ramen tezgâhı / yakiniku / çay evi / han; train: antrenman alanında dostça idman maçı;
## walk: gece seyir noktasına yürüyüş; date: çay evi ya da ramen. Dost yanında yürür; varınca sahne oynanır.
var act := {}


static func begin_activity(id: String, kind: String) -> void:
	var me = inst()
	if me == null or Game.player == null:
		return
	if not me.act.is_empty():
		Hud.msg("Şu an zaten %s ile birliktesin." % all().get(String(me.act["id"]), {}).get("name", "biri"), Color(1, 0.75, 0.5))
		return
	var dest = me._dest_for(kind)
	if dest.is_empty():
		Hud.msg("Yakınlarda buna uygun bir yer yok.", Color(1, 0.75, 0.5))
		return
	var f: Dictionary = all()[id]
	var orig: Node = null
	for n in me.get_tree().get_nodes_in_group("talkers"):
		if String(n.get_meta("friend_id", "")) == id:
			orig = n
	var start = orig.global_position if orig else Game.player.global_position + Vector3(2, 0, 2)
	var comp = me._spawn_npc(id, start, true)
	comp.set_meta("act", true)
	comp.remove_meta("friend_id")   # yoldayken konuşma menüsü açılmasın
	comp.set_meta("act_fid", id)   # etkinlikteki arkadaş: "Kendini tanıt" çıkmasın (yabancı sanılıp aynı kişiden ikinci tanıdık açılıyordu)
	if orig:
		orig.visible = false
		orig.remove_from_group("talkers")
	# takımdaki (seninle yürüyen) aynı dost: etkinlik süresince gizlenir — yoksa aynı kişi iki tane görünüyordu (sake/yemek)
	var mates: Array = []
	for n in me.get_tree().get_nodes_in_group("fighters"):
		# 2026-12-09 kullanıcı: "karakter iki tane oluyor, biri de saldırıyor" — dost dünyada dövüşçü olarak da durabiliyor (kaçak dost,
		# sığınak / yol): yalnız takımdaki değil, aynı dostun her dövüşçü bedeni etkinlik süresince gizlenir
		if n != comp and String(n.get_meta("friend_id", "")) == id and n.visible:
			n.visible = false
			n.set_physics_process(false)
			n.set_process(false)
			mates.append(n)
	me.act = {"id": id, "kind": kind, "dest": dest, "node": comp, "orig": orig, "mates": mates, "t": 0.0, "stage": "go"}
	var lbl = String(dest["name"])
	Game.profile["waypoint"] = [dest["pos"].x, dest["pos"].y, dest["pos"].z, "%s ile: %s" % [f["name"], lbl]]
	Game.profile["track"] = "waypoint"
	var lines = {"meal": "Acıktım zaten! %s'e gidelim, yol boyu anlatırım." % lbl, "train": "Antrenman alanına mı? Hadi, ısınarak gidelim!",
		"walk": "Gece yürüyüşü... Peki. Kimsenin olmadığı bir yere gidelim." if Orgs.is_rogue() else "Gece yürüyüşü... Peki. Seyir yerine çıkalım mı?", "date": "Randevu mu? ...Tamam. %s olsun." % lbl}
	comp.say(String(lines.get(kind, "Hadi gidelim!")), 3.5)
	Hud.msg("%s seninle geliyor — %s (haritada işaretli)" % [f["name"], lbl], Color(0.6, 1.0, 0.75))


func _dest_for(kind: String) -> Dictionary:
	var pp = Game.player.global_position
	var best = {}
	var bd = 2500.0   # 2026-12-14: Konoha antrenman alanı lokantalara ~1150 m: 900 m sınırında "yakında yer yok" çıkıyordu
	match kind:
		"meal", "date":
			for it in Interact.items:
				var k = String(it.get("kind", ""))
				var ok = k == "ramen" or (k == "enter" and String(it.get("room", "")) in (["teahouse", "bbq"] if kind == "meal" else ["teahouse"])) or (kind == "meal" and k in ["inn", "inn_sleep"])
				if not ok or it.get("interior", false):
					continue
				var d = pp.distance_to(it["pos"])
				if d < bd:
					bd = d
					var nm = {"ramen": "Ramen tezgâhı", "inn": "Han", "inn_sleep": "Han"}.get(k, Interiors.TITLES.get(String(it.get("room", "")), "Lokanta"))
					best = {"pos": it["pos"], "type": k, "it": it, "name": nm}
			if best.is_empty() and kind == "date":
				return _dest_for("meal")
		"sake":
			var bd2 = 3000.0
			for p in Game.pois:
				if String(p.get("t", "")) != "inn":
					continue
				var w = Game.from_map(Vector2(float(p["x"]), float(p["y"])))
				if w.distance_to(pp) < bd2:
					bd2 = w.distance_to(pp)
					best = {"pos": Missions.open_ground(w + Vector3(0, 0, 6), 15.0), "type": "inn_poi", "name": String(p.get("name", "Yol hanı"))}
		"train":
			if Orgs.is_rogue():
				# kaçağın köy antrenman alanı yok: sığınak yakınsa onun önü, değilse bulunduğun yerin yakınında ıssız bir açıklık
				var hp: Vector3 = Orgs.hideout_spawn()
				var tq: Vector3 = hp + Vector3(8, 0, 0) if hp.distance_to(pp) < 400.0 else pp + Game.player.face_dir() * 30.0
				tq = Missions.open_ground(tq, 25.0)
				tq.y = Game.ground_height(tq.x, tq.z)
				best = {"pos": tq, "type": "train", "name": "Sığınak önü" if hp.distance_to(pp) < 400.0 else "Issız açıklık"}
			else:
				var tp = Exams.find_point(["training"])
				best = {"pos": tp, "type": "train", "name": "Antrenman Alanı"}
		"walk":
			if Orgs.is_rogue():
				# 2026-12-09 kullanıcı: "rogue iken moonlight yürüyüşü şehre atıyor" — kaçağın köy seyir yeri yok (köye girerse
				# muhafızlar saldırır): bulunduğun yerin yakınında ıssız bir açıklığa yürünür
				if Interiors.inst and Interiors.inst.inside != "" and not Interiors.inst.door.is_empty():   # içerideysen (sığınak) hedef kapının dışına göre
					pp = Interiors.inst.door.get("out", Interiors.inst.door["pos"])
				var wq: Vector3 = Missions.open_ground(pp + Game.player.face_dir() * 45.0, 25.0)
				if Vector2(wq.x - pp.x, wq.z - pp.z).length() > 120.0:   # açıklık araması çok uzağa düştü (yapıların arasındaysan): yakında kal
					wq = pp + Game.player.face_dir() * 35.0
				wq.y = Game.ground_height(wq.x, wq.z)
				best = {"pos": wq, "type": "walk", "name": "Issız açıklık"}
			else:
				var lp = Exams.find_point(["lookout"])
				if lp.distance_to(pp) > 900.0:
					lp = Exams.find_point(["training"])
				best = {"pos": lp, "type": "walk", "name": "Seyir yeri"}
	return best


func _act_tick(dt: float) -> void:
	if act.is_empty():
		return
	var n = act["node"]
	if not is_instance_valid(n) or not all().has(String(act["id"])):
		_act_end("")
		return
	act["t"] = float(act["t"]) + dt
	var pp = Game.player.global_position
	match String(act["stage"]):
		"go":
			# yanında yürür; geride kalırsa (yavaş yürür) arkana yetişir
			var side = Game.player.face_dir().cross(Vector3.UP) * 1.6
			n.goal = pp + side - Game.player.face_dir() * 1.2
			if n.global_position.distance_to(pp) > 16.0 and Interiors.inst and Interiors.inst.inside == "":
				var q = pp - Game.player.face_dir() * 5.0 + side
				q.y = Game.ground_height(q.x, q.z)
				n.global_position = q
				n.home = q
			if pp.distance_to(act["dest"]["pos"]) < 5.5:
				act["stage"] = "scene"
				act["t"] = 0.0
				_act_arrive()
			elif float(act["t"]) > 600.0 or pp.distance_to(n.global_position) > 300.0:
				_act_end("%s: \"Sen gelmedin... Başka zaman o zaman.\"" % all()[String(act["id"])]["name"])
		"spar":
			var e = act.get("e")
			var won = e == null or not is_instance_valid(e) or e.is_dead() or e.hp < e.max_hp * 0.25
			var lost = Game.player.hp < Game.player.max_hp * 0.3
			if won or lost or float(act["t"]) > 180.0:
				_spar_end(won and not lost)


func _act_arrive() -> void:
	var id = String(act["id"])
	var f: Dictionary = all()[id]
	var n = act["node"]
	var d: Dictionary = act["dest"]
	Game.profile.erase("waypoint")
	match String(act["kind"]):
		"meal", "date", "sake":
			var seated_pair := false
			if int(pr().get("ryo", 0)) < 150 and act["kind"] != "date":
				_act_end("Kesende para kalmamış...")
				return
			if String(d["type"]) == "enter":
				# iç mekâna birlikte girilir; dost karşına oturur
				await Interiors.inst.enter(d["it"])
				await get_tree().create_timer(0.6).timeout
				if act.is_empty():
					return
				n = _spawn_npc(id, Game.player.global_position, false)
				n.remove_meta("friend_id")
				n.set_meta("act_fid", id)
				if is_instance_valid(act["node"]):
					act["node"].queue_free()
				act["node"] = n
				var fw = Vector3(0, 0, -1)
				n.reparent(Interiors.inst.room)
				n.global_position = Game.player.global_position + fw * 1.6
				Interiors.inst.npcs.append(n)
				seated_pair = Interiors.inst.seat_pair(n)   # odanın gerçek oturaklarına (karşılıklı bank / yan yana)
			elif String(d["type"]) == "ramen":
				var seats: Array = d["it"].get("seats", [])
				Progress._sit_at(seats, float(d["it"].get("seat_face", 0.0)))   # 2026-12-05 oyuncu raporu: arkadaşla ramende tezgâha sırtı dönük oturuyordu
				var my: Vector3 = Game.player.global_position
				var other = my + Vector3(0.9, 0, 0)
				for q in seats:
					if q.distance_to(my) > 0.5 and q.distance_to(my) < other.distance_to(my) + 0.5:
						other = q
				n.global_position = other
			else:
				n.global_position = Game.player.global_position + Game.player.face_dir() * 1.5
			n.home = n.global_position
			n.goal = n.global_position
			n.wander_r = 0.0
			n.wait = 30.0
			# oturur: tezgâhta tezgâha (oyuncuyla aynı yöne), masada karşına bakar; arada konuşur
			n.role = "customer"
			n.eat_mode = true
			n.fixed_face = true
			var to_p = Game.player.global_position - n.global_position
			if not seated_pair:
				n.facing = Game.player.facing if String(d["type"]) == "ramen" else atan2(-to_p.x, -to_p.z)
			n.stand_face = n.facing
			if n.model:
				n.model.rotation.y = n.facing
				n.model.play("sit", 0.2)
				n.model.set_drawn(false, false)   # sofrada silah elde durmaz: kınına / sırtına, kını yoksa gizli
			Game.player.model.play("sit", 0.2)
			Game.player.input_locked = 13.0
			var date = act["kind"] == "date"
			var topic = String(f.get("news", "")) if String(f.get("news", "")) != "" else (ROGUE_CHAT.pick_random() if is_rogue(f) else ["Geçen gün görevde öyle bir şey oldu ki...", "Akademideyken hep birinci olmak isterdim, biliyor musun?", "Bazen her şeyi bırakıp gezmek istiyorum."].pick_random())
			var seq = [[0.6, "İtadakimasu!"], [3.4, topic], [7.4, "Sen ne yapıyorsun bu aralar? Anlatsana." if not date else "Seninle böyle oturmak... iyi geliyor."],
				[10.6, "Bir dahakine ben ısmarlarım, söz!" if not date else "Bugün çok güzeldi."]]
			if act["kind"] == "sake":   # kaçakla handa: başını eğik tutar, kapıyı kollar
				seq = [[0.6, "Kampai. ...Kapıya göz kulak ol, olur mu?"], [3.6, "Hanın sahibi beni tanımıyor. Tanısaydı çoktan ihbar ederdi."],
					[7.4, "Köydeyken böyle bir akşam sıradandı. Şimdi lüks."], [10.6, "Hesabı sen öde, ben burada yokum. Hah."]]
			var mk = LazyFx.g("KinTalk").key(f) if not is_rogue(f) else ""
			if mk != "" and not date and act["kind"] != "sake":   # aile sofrası: kendi sözleri
				var ml: Array = LazyFx.g("KinTalk").MEAL[mk]
				seq = [[0.6, ml[0]], [3.4, topic if String(f.get("news", "")) != "" else ml[1]], [7.4, ml[2]], [10.6, ml[3]]]
			for s in seq:
				var tt = float(s[0])
				var txt = String(s[1])
				get_tree().create_timer(tt).timeout.connect(func():
					if not act.is_empty() and is_instance_valid(act["node"]):
						act["node"].say(txt, 3.2))
			get_tree().create_timer(3.0).timeout.connect(func():
				if Game.player:
					Game.player.hp = Game.player.max_hp
					Game.player.chakra = Game.player.max_chakra
					Hud.msg("Sıcak yemek... Can ve chakra doldu.", Color(1, 0.85, 0.55)))
			await get_tree().create_timer(13.0).timeout
			if act.is_empty():
				return
			f["last_meal" if not date else "last_walk"] = Time.get_unix_time_from_system()
			if act["kind"] == "sake":
				Progress.add_ryo(-150)
				add_bond(id, 5)
			elif not date:
				if not act.get("free", false):   # yemeğe çağıran dost ısmarlar (MealInvite)
					Progress.add_ryo(-150)
				add_bond(id, 4)
				Aging.feed(0.03)
			else:
				f["love"] = mini(100, int(f.get("love", 0)) + 8)
				add_bond(id, 3, true)
				Hud.msg("Gönül +8 (%d/100)" % f["love"], Color(1, 0.6, 0.75))
			log_event(f, "Birlikte yemek yediniz" if not date else "Randevuya çıktınız")
			_act_end("")
		"walk":
			n.goal = n.global_position
			n.wait = 20.0
			Game.player.input_locked = 9.0
			var seq2 = [[0.5, "Buradan gece bambaşka görünüyor..." if Orgs.is_rogue() else "Buradan köy bambaşka görünüyor..."], [3.6, "Yıldızlara bak. Çocukken onları sayardım."], [6.8, "Seninle yürümek iyi geldi."]]
			for s in seq2:
				var txt2 = String(s[1])
				get_tree().create_timer(float(s[0])).timeout.connect(func():
					if not act.is_empty() and is_instance_valid(act["node"]):
						act["node"].say(txt2, 3.0))
			await get_tree().create_timer(9.5).timeout
			if act.is_empty():
				return
			f["last_walk"] = Time.get_unix_time_from_system()
			f["love"] = mini(100, int(f.get("love", 0)) + 10)
			Hud.msg("Gönül +10 (%d/100)" % f["love"], Color(1, 0.6, 0.75))
			log_event(f, "Gece birlikte yürüdünüz")
			_flirt_stage(id)
			_act_end("")
		"train":
			n.say("Hazır mısın? Gardını al — ama abartma, dostça!", 3.0)
			await get_tree().create_timer(2.5).timeout
			if act.is_empty() or not is_instance_valid(n):
				return
			var a = arch(f)
			a["xp"] = 0
			a["ryo"] = 0
			a["respawn"] = false
			if not a.has("beast"):   # jinchūriki idmanda canavarının gücünü dizginleyemez (kanon): indirim yok
				a["power"] = float(a.get("power", 1.0)) * 0.8
			a["name"] = "%s (idman)" % f["name"]
			var e = Enemy.new()
			e.setup(a)
			e.set_meta("spar", true)
			e.set_meta("faction", "duel")   # dostça idman: köy yardıma koşmaz, kimse taraf tutmaz (Combat.friendly_bout)
			get_tree().current_scene.add_child(e)
			e.global_position = n.global_position
			e.home = n.global_position
			e.target = Game.player
			n.visible = false
			act["e"] = e
			act["stage"] = "spar"
			act["t"] = 0.0
			Hud.banner("İDMAN MAÇI", "%s ile dostça dövüş — %%25 cana inen kaybeder" % f["name"], Color(0.9, 0.85, 0.55))


func _spar_end(won: bool) -> void:
	var id = String(act["id"])
	var f: Dictionary = all()[id]
	var e = act.get("e")
	var n = act["node"]
	if is_instance_valid(e):
		FX.smoke_puff(e.global_position + Vector3.UP, 0.7, 8)
		if is_instance_valid(n):
			n.global_position = e.global_position
		e.queue_free()
	if is_instance_valid(n):
		n.visible = true
		n.say("Pes ediyorum! Gelişmişsin." if won else "Hah! Bu sefer ben kazandım. Bir dahakine!", 3.5)
	Game.player.hp = maxf(Game.player.hp, Game.player.max_hp * 0.3)
	var lv = int(pr().get("level", 1))
	Progress.add_xp(25 + lv * 6 + (10 if won else 0))
	f["last_train"] = Time.get_unix_time_from_system()
	add_bond(id, 3 if TRAITS.get(String(f.get("trait", "")), {}).get("like", []).has("antrenman") else 2)
	log_event(f, "Antrenman alanında idman yaptınız (%s)" % ("sen kazandın" if won else "o kazandı"))
	PupilSquad.on_spar(id, won)
	LazyFx.g("Kin").on_spar(id, won)
	act["stage"] = "done"
	await get_tree().create_timer(4.0).timeout
	_act_end("")


func _act_end(msg: String) -> void:
	if act.is_empty():
		return
	var n = act.get("node")
	var orig = act.get("orig")
	if msg != "":
		Hud.msg(msg, Color(0.9, 0.85, 0.7))
	if is_instance_valid(n):
		if n.has_method("vanish") and n.is_inside_tree() and (Interiors.inst == null or not Interiors.inst.npcs.has(n)):
			n.vanish()
		elif not (Interiors.inst and Interiors.inst.npcs.has(n)):
			n.queue_free()
	if is_instance_valid(orig):
		orig.visible = true
		orig.add_to_group("talkers")
	for m in act.get("mates", []):   # takımdaki dost yeniden yanında
		if is_instance_valid(m):
			if Game.player and m.has_meta("teammate") and bool(m.get_meta("teammate")):
				m.global_position = Game.player.global_position + Vector3(1.5, 0, 1.5)
			m.visible = true
			m.set_physics_process(true)
			m.set_process(true)
	if Game.player:
		Game.player.input_locked = 0.0
	act = {}


## ---------------------------------------------------------------- ölüm, cenaze, mezarlık
## Dost ölünce ~4 dk sonra köyünün mezarlığında cenaze töreni; gelirsen tören oynar (rahip, aile, yas tutanlar, son sözler).
## Tören bitince ya da 40 dk geçince defnedilir: İlişkiler listesinden düşer, mezar taşında adı kalır.
const EPITAPHS := ["Ateşin İradesi onda yaşadı", "Son nefesine kadar savaştı", "Arkadaşlarını korurken düştü", "Huzur içinde uyu", "Gölgesi köyü korumaya devam ediyor"]
var _gy_wait := {}   # köy -> mezarlık için köyün kurulmasını bekleme süresi (sn)
var graves := {}       # köy -> Graveyard düğümü
var funeral := {}      # süren tören


static func listed() -> Dictionary:
	var out = {}
	for id in all():
		# ailen (anne, baba, kardeş, eş, çocuk) defnedilse de listede ÖLDÜ olarak kalır (2026-12-16 Discord: ölü anne-babası
		# İlişkiler'de görünmüyordu; Rinne Tensei ile diriltmek istiyordu)
		if not all()[id].get("buried", false) or is_family(id):
			out[id] = all()[id]
	return out


static func is_family(id: String) -> bool:
	var f: Dictionary = all().get(id, {})
	return String(f.get("kin", "")) in ["baba", "anne", "kardeş"] or bool(f.get("child", false)) or id == String(pr().get("spouse", ""))


## Ölü dostu geri getirir (Gedō: Rinne Tensei): mezardan kalkar, köyünde yeniden yaşar
static func revive(id: String) -> void:
	var f: Dictionary = all().get(id, {})
	if f.is_empty() or String(f.get("status", "")) != "öldü":
		return
	f["status"] = ""
	for k in ["buried", "died_t", "killer"]:
		f.erase(k)
	log_event(f, "Gedō: Rinne Tensei ile hayata döndü")


func _funeral_tick() -> void:
	if Game.player.get("scene_hold"):
		return   # bir sahne sürüyor (son sözler...): ulak sonra gelir
	var now = Time.get_unix_time_from_system()
	var pp = Game.player.global_position
	for id in all():
		var f: Dictionary = all()[id]
		if String(f.get("status", "")) != "öldü" or f.get("buried", false):
			continue
		if not f.has("died_t") and is_rogue(f):
			# kaçak: köyü onu terk etmiş sayar — köy cenazesi, Kage konuşması, mezarlıkta adlı taş yok
			f["died_t"] = now
			f["buried"] = true
			f["party"] = false
			log_event(f, "Kaçak olarak öldü; köyü ona tören yapmadı")
			if int(f.get("bond", 0)) >= 0:
				Hud.msg("%s öldü. Kaçak olduğu için köyü cenaze töreni yapmayacak; adı kayıtlardan silindi." % String(f["name"]), Color(0.8, 0.8, 0.85), 6.0)
			continue
		if not f.has("died_t"):
			f["died_t"] = now
			f["funeral_t"] = now + 240.0
			f["epitaph"] = EPITAPHS.pick_random()
			var vn = Game.village(String(f.get("village", Progress.home()))).get("name", "Köy")
			if Orgs.is_rogue():
				# kaçaksın: köy seni cenazeye çağırmaz (ulak gelmez); haberi dolaylı duyarsın
				if int(f.get("bond", 0)) >= 0:
					Hud.msg("Kulağına bir haber çalındı: %s hayatını kaybetmiş. Kaçak olduğun için cenazesine çağrılmadın." % String(f["name"]), Color(0.8, 0.8, 0.85), 7.0)
			elif int(f.get("bond", 0)) >= 0:
				# ulak seni törene çağırır (isteğe bağlı)
				var gp = LazyFx.g("Graveyard").pos_of(String(f.get("village", Progress.home())))
				var nm = String(f["name"])
				Hud.dialog("Ulak", "%s hayatını kaybetti... Herkes %s mezarlığında toplanıyor; sen geldiğinde tören başlayacak. %s da konuşma yapacak. Ailesi seni de orada görmek istiyor." % [nm, vn, Kage.kage_name(String(f.get("village", Progress.home())))], [
					{"label": "Katılacağım", "cb": func():
						Game.profile["waypoint"] = [gp.x, gp.y, gp.z, "Cenaze: %s" % nm]
						Game.profile["track"] = "waypoint"
						Hud.msg("Mezarlık haritada işaretlendi.", Color(0.85, 0.85, 0.95))},
					{"label": "Katılamam", "cb": func(): Hud.msg("Tören sensiz yapılacak.", Color(0.8, 0.8, 0.85))}])
		elif funeral.is_empty() and now >= float(f["died_t"]) + 3.0:
			# mezarlığa varınca tören hemen başlar (eskiden ölümden 4 dk sonrasını bekliyordu: erken gelen boş mezarlıkta dikiliyordu)
			var gp2 = LazyFx.g("Graveyard").pos_of(String(f.get("village", Progress.home())))
			if gp2 != Vector3.INF and pp.distance_to(gp2) < 40.0 and not Hud.dialog_open() and not Orgs.is_rogue():   # kaçak törene katılamaz
				_start_funeral(id)
			elif now > float(f["died_t"]) + 2400.0:
				_bury(id, false)


## Yakındaki köylerin mezarlıkları kurulur / uzaktakiler kaldırılır (dostun olmasa da her köyde)
func _graves_tick() -> void:
	var pp = Game.player.global_position
	for v in Game.world_info.get("villages", []):
		var vid = String(v["id"])
		var near = Game.to_map(pp).distance_to(Vector2(float(v["x"]), float(v["y"]))) < float(v["r"]) + 600.0
		# mezarlık yeri köy TAMAMEN kurulunca seçilir (yoksa henüz yüklenmemiş yapıların / düzlenmemiş arazinin üstüne düşer);
		# köy kayıt vermezse 30 sn sonra yine kurulur
		var gk := false
		if near and graves.has(vid) and is_instance_valid(graves[vid]) and Time.get_ticks_msec() - int(graves[vid].get_meta("chk", 0)) > 5000:
			graves[vid].set_meta("chk", Time.get_ticks_msec())   # arazi parça parça yüklenir (Ame suyu / eğimi sonradan gelir): 5 sn'de bir zemine bak
			if not LazyFx.g("Graveyard").still_ok(vid):
				graves[vid].queue_free()   # köy kurulunca arazi değişti (eğim): mezarlık yeniden yerleşir
				graves.erase(vid)
		if near and not graves.has(vid):
			_gy_wait[vid] = float(_gy_wait.get(vid, 0.0)) + 1.0
			gk = Game.profile.get("flags", {}).get("graveyards4", {}).has(vid) or LazyFx.g("Graveyard").village_ready(vid) or float(_gy_wait[vid]) > 30.0
		elif not near:
			_gy_wait.erase(vid)
		if gk:
			var g = LazyFx.g("Graveyard").new()
			get_tree().current_scene.add_child(g)
			g.set_meta("born", Time.get_ticks_msec())
			g.build(vid, true)
			graves[vid] = g
			_funeral_wp_fix(vid)
		elif not near and graves.has(vid):
			if is_instance_valid(graves[vid]):
				graves[vid].queue_free()
			graves.erase(vid)


## Cenaze işareti mezarlığın GERÇEK yerine (oyuncu bildirimi 2026-12-05, Suna: işaret kum tepesini gösteriyordu, mezarlık yoktu):
## ulak işareti ölüm anında koyar; oyuncu uzaktaysa köy kurulmamıştır, yer tahminidir. Köy kurulup mezarlık yerleşince işaret taşınır.
func _funeral_wp_fix(vid: String) -> void:
	var wp = Game.profile.get("waypoint", [])
	if not (wp is Array and wp.size() >= 4 and String(wp[3]).begins_with("Cenaze")):
		return
	var nm := String(wp[3]).trim_prefix("Cenaze: ")
	for id in all():
		var f: Dictionary = all()[id]
		if String(f.get("name", "")) == nm and String(f.get("status", "")) == "öldü" and not f.get("buried", false) and String(f.get("village", Progress.home())) == vid:
			var gp: Vector3 = LazyFx.g("Graveyard").pos_of(vid)
			Game.profile["waypoint"] = [gp.x, gp.y, gp.z, wp[3]]
			return


func _rebuild_grave(vid: String) -> void:
	if graves.has(vid) and is_instance_valid(graves[vid]):
		graves[vid].queue_free()
	graves.erase(vid)   # bir sonraki tikte adlı taşla yeniden kurulur


func _bury(id: String, attended: bool) -> void:
	var f: Dictionary = all()[id]
	f["buried"] = true
	f["party"] = false
	log_event(f, "Köyün mezarlığına defnedildi" + (" (törene katıldın)" if attended else ""))
	if Game.profile.has("waypoint") and String(Game.profile["waypoint"][3]).begins_with("Cenaze"):
		Game.profile.erase("waypoint")
	_rebuild_grave(String(f.get("village", Progress.home())))


func _start_funeral(id: String) -> void:
	var f: Dictionary = all()[id]
	var vid = String(f.get("village", Progress.home()))
	var gp = LazyFx.g("Graveyard").pos_of(vid)
	var people = []
	var monk = Villager.new()
	monk.role = "guard"
	monk.display_override = "Rahip"
	monk.look_extra = {"top_style": "kimono", "top": Color(0.85, 0.82, 0.75), "top2": Color(0.3, 0.28, 0.25), "pants": Color(0.3, 0.28, 0.25), "pants_style": "sivil",
		"hair_style": "kase", "hair": Color(0.1, 0.1, 0.1), "age": "adult", "gender": "m", "vest": null, "band": null}
	people.append([monk, Vector3(0, 0, -4.0), "Rahip"])
	# köyün Kage'si de gelir ve konuşur
	var kg = Villager.new()
	kg.role = "guard"
	kg.display_override = Kage.kage_name(vid)
	kg.look_extra = LazyFx.g("KageAttire").look(vid)
	kg.look_extra["village"] = vid
	people.append([kg, Vector3(2.2, 0, -3.6), "Kage"])
	var mourners = []
	for m in f.get("family", []):
		if m.get("alive", true) and String(m["rel"]) in ["Babası", "Annesi", "Karısı", "Kocası", "Oğlu", "Kızı"]:
			mourners.append([String(m["name"]), String(m["rel"])])
	while mourners.size() < 4:
		mourners.append(["%s %s" % [Missions.BB_FAMILY.pick_random(), ClanWorld.GIVEN_M.pick_random()], "Silah arkadaşı"])
	for i in mourners.size():
		var v = Villager.new()
		v.role = "guard"
		v.display_override = mourners[i][0]
		var fem = String(mourners[i][1]) in ["Annesi", "Karısı", "Kızı"]
		v.look_extra = {"top": Color(0.08, 0.08, 0.1), "top2": Color(0.08, 0.08, 0.1), "pants": Color(0.08, 0.08, 0.1), "top_style": "kimono" if fem else "uzun",
			"pants_style": "sivil", "gender": "f" if fem else "m", "vest": null, "age": "adult"}
		people.append([v, Vector3(-3.0 + i * 1.6, 0, 1.2 + (i % 2) * 0.8), mourners[i][0]])
	# köyün diğer ninjaları arka sıralarda: önce aynı köyden hayattaki dostların, kalanı köy üniformalı ninjalar
	var guests = []
	for oid in all():
		var o: Dictionary = all()[oid]
		if oid != id and String(o.get("status", "")) == "" and String(o.get("village", "")) == vid and not o.get("party", false) and available(o):
			guests.append([String(o["name"]), look_of(o)])
	guests.shuffle()
	guests = guests.slice(0, 4)
	while guests.size() < 7:
		var lk = LazyFx.g("Outfits").roll(["chunin", "chunin", "jonin"].pick_random(), vid)
		lk["gender"] = ["m", "m", "f"].pick_random()
		lk["age"] = "adult"
		guests.append(["%s ninjası" % String(Game.village(vid).get("name", "Köy")), lk])
	for i in guests.size():
		var gv = Villager.new()
		gv.role = "guard"
		gv.display_override = String(guests[i][0])
		gv.look_extra = guests[i][1]
		people.append([gv, Vector3(-4.5 + (i % 4) * 3.0 + (1.5 if i >= 4 else 0.0), 0, 4.2 + int(i / 4) * 1.6), guests[i][0]])
	for pz in people:
		var n = pz[0]
		get_tree().current_scene.add_child(n)
		if pz[2] == "Kage":
			LazyFx.g("KageAttire").hat(n.model, vid)
		var q = gp + pz[1]
		q.y = Game.ground_height(q.x, q.z)
		n.global_position = q
		n.home = q
		n.goal = q
		n.wander_r = 0.0
		n.fixed_face = true
		var to = (gp + Vector3(0, 0, 3.6)) - q
		n.facing = atan2(-to.x, -to.z) if to.length() > 0.5 else 0.0
		n.stand_face = n.facing
	funeral = {"id": id, "people": people.map(func(x): return x[0])}
	Hud.banner("CENAZE TÖRENİ", "%s son yolculuğuna uğurlanıyor" % f["name"], Color(0.8, 0.8, 0.9))
	var first_rel = mourners[0]
	var seq = [[0.5, monk, "Bugün %s'i uğurluyoruz. Köyü için yaşadı, köyü için düştü." % f["name"]],
		[4.5, kg, "%s bu köyün bir ninjasıydı. Onun fedakârlığı sayesinde çocuklarımız bu gece güvende uyuyacak." % f["name"]],
		[9.0, kg, "Onun iradesini taşımak bizim borcumuz. Köy onu asla unutmayacak."],
		[13.0, people[2][0], "%s... Seni hep yanımda sanırdım." % String(f["name"]).split(" ")[-1] if first_rel[1] != "Silah arkadaşı" else "Son görevinde yanında olmak isterdim."],
		[17.0, people[3][0], "Onun bıraktığı yeri biz dolduracağız."],
		[21.0, monk, "Ateşin İradesi onu taşıyanla ölmez. Huzur içinde uyu."]]
	for s in seq:
		var who = s[1]
		var txt = String(s[2])
		get_tree().create_timer(float(s[0])).timeout.connect(func():
			if is_instance_valid(who):
				who.say(txt, 4.0))
	get_tree().create_timer(25.0).timeout.connect(func():
		Hud.dialog("Cenaze — %s" % f["name"], "Herkes sessizce sırasını bekliyor. Sıra sana geldi.", [
			{"label": "Tütsü yak", "cb": func(): _end_funeral(id, "Mezarına tütsü yaktın")},
			{"label": "Son sözlerini söyle: \"Seni unutmayacağım.\"", "cb": func(): _end_funeral(id, "Mezarı başında ona söz verdin")},
			{"label": "Sessizce dua et", "cb": func(): _end_funeral(id, "Mezarı başında dua ettin")}]))


func _end_funeral(id: String, what: String) -> void:
	var f: Dictionary = all()[id]
	log_event(f, what)
	Hud.msg("Tören sona erdi. %s artık köyün mezarlığında yatıyor." % f["name"], Color(0.85, 0.85, 0.95), 6.0)
	var people: Array = funeral.get("people", [])
	funeral = {}
	_bury(id, true)
	get_tree().create_timer(12.0).timeout.connect(func():
		for n in people:
			if is_instance_valid(n):
				if n.has_method("vanish"):
					n.vanish()
				else:
					n.queue_free())


## Yaralanma: takımdan düşer, hastanede yatar (bir süre köyde değil)
const INJURIES := ["kolu kırıldı", "kaburgaları çatladı", "ağır yanık", "zehirlendi", "chakra tükenmesi", "derin kılıç yarası", "bacağı kırıldı"]


## Şu an hastanede mi (yara bu ayrılışa ait): tanıdıklar listesi ve Aile sekmesi aynı yerden okur
static func in_hospital(f: Dictionary) -> bool:
	return in_hospital_raw(f) and not available(f)


static func in_hospital_raw(f: Dictionary) -> bool:
	return f.has("injury") and float(f.get("inj_away", -1.0)) == float(f.get("away", 0.0))


## Bir ayrılışın (görev / hastane) en uzun süresi (gerçek sn); kaçırılma ayrı
const AWAY_MAX := 1200.0


static func injure(id: String, why: String) -> void:
	var f: Dictionary = all()[id]
	# oyunda 1 gün = 20 gerçek dk: 3-8 dk = oyun saatiyle 4-10 saat (eskiden 12-30 dk = 14-36 oyun saati, aile "saatlerce" çıkmıyordu)
	var mins = randf_range(3.0, 8.0)
	f["away"] = Time.get_unix_time_from_system() + mins * 60.0
	f["injury"] = INJURIES.pick_random()
	f["inj_away"] = f["away"]
	f["party"] = false
	log_event(f, "%s (%s), hastaneye kaldırıldı" % [why, f["injury"]])
	Hud.banner("%s YARALANDI" % String(f["name"]).to_upper(), "%s — hastanede ~%d dk yatacak." % [String(f["injury"]).capitalize(), int(mins)], Color(1, 0.7, 0.45))


static func party_max() -> int:
	return 3 if pr().get("sensei", false) else PARTY_MAX


## ---------------------------------------------------------------- akademi döngüsü: mezuniyet, büyüyen çocuklar, öğretmenlik
const GRAD_EVERY := 1800.0    # ~30 dk oyunda bir mezuniyet
const CHILD_GROW := 12.0 * Aging.YEAR    # çocuklar ~1.5 saatte akademi çağına gelir
const HAIRS := [Color(0.1, 0.1, 0.12), Color(0.35, 0.22, 0.12), Color(0.85, 0.7, 0.35), Color(0.75, 0.35, 0.2), Color(0.2, 0.25, 0.45), Color(0.6, 0.6, 0.62), Color(0.9, 0.55, 0.65)]
var _grad_nodes := {}
var _gt := 0.0


static func grads() -> Array:
	if not pr().has("grads"):
		pr()["grads"] = []
	return pr()["grads"]


func _grad_tick(dt: float) -> void:
	var p = pr()
	p["grad_t"] = float(p.get("grad_t", GRAD_EVERY * 0.4)) - dt
	if float(p["grad_t"]) <= 0.0:
		if Missions.active().is_empty() and not Game.ui_open:
			p["grad_t"] = GRAD_EVERY * randf_range(0.8, 1.3)
			graduation()
		else:
			p["grad_t"] = 60.0
	_gt -= dt
	if _gt > 0.0:
		return
	_gt = 1.0
	_graves_tick()
	# mezunlar akademi avlusunda: yaklaşınca belirir, uzaklaşınca gider
	var now = Time.get_unix_time_from_system()
	var gl = grads()
	gl.assign(gl.filter(func(g): return now < float(g.get("until", 0.0))))
	var ac = Exams.find_point(["academy"])
	var pp = Game.player.global_position
	var near = ac != Vector3.ZERO and ac.distance_to(pp) < 90.0
	for gid in _grad_nodes.keys():
		var n = _grad_nodes[gid]
		if not is_instance_valid(n) or not near or n.has_meta("friend_id"):
			if is_instance_valid(n) and not near:
				n.queue_free()
			_grad_nodes.erase(gid)
	if not near:
		return
	# kapının önünde (geldiğin tarafta) yarım çember: binanın içine/arkasına düşmesinler
	var out = pp - ac
	out.y = 0.0
	out = out.normalized() if out.length() > 0.5 else Vector3.BACK
	var sd = out.cross(Vector3.UP)
	var i = 0
	for g in gl:
		i += 1
		if _grad_nodes.has(g["gid"]):
			continue
		var k = float(i) - (gl.size() + 1) * 0.5
		_grad_nodes[g["gid"]] = _spawn_grad(g, ac + out * (6.0 + absf(k) * 0.8) + sd * k * 2.2)


static func _new_grad(vid: String, female: bool, clan: String, nm: String) -> Dictionary:
	if clan == "" and nm == "" and randf() < 0.45:
		var cs = ClanWorld._clans_of(vid)
		if not cs.is_empty():
			clan = String(cs.pick_random())
	if nm == "":
		nm = ClanWorld.person_name(clan, female) if clan != "" else "%s %s" % [Missions.BB_FAMILY.pick_random(), (ClanWorld.GIVEN_F if female else ClanWorld.GIVEN_M).pick_random()]
	var lk = ClanWorld.clan_look(clan, "genin", vid, female, "teen")
	if clan == "":
		lk["hair"] = HAIRS.pick_random()
		lk["hair_style"] = CharacterModel.HAIR_STYLES.keys().pick_random()
	return {"gid": "g%d" % randi(), "name": nm, "female": female, "clan": clan, "look": _ser(lk), "village": vid,
		"until": Time.get_unix_time_from_system() + 3600.0, "parent": "", "parent_id": ""}


## Mezuniyet töreni: rastgele yeni geninler + büyüyen çocuklar (seninkiler ve dostlarınınkiler)
func graduation() -> void:
	var vid = Progress.home()
	var now = Time.get_unix_time_from_system()
	var gl = grads()
	var names = []
	var cohort = []
	for kid in pr().get("children", []):
		if not kid.get("grad", false) and now - float(kid.get("born", now)) >= CHILD_GROW:
			kid["grad"] = true
			var fem = String(kid.get("gender", "m")) == "f"
			var cl: Array = kid.get("clans", [])
			var lk = LazyFx.g("KidLife").look(kid, "teen")   # büyümüş hâli: aynı saç / ten / göz, klanının genin kıyafeti
			cl = kid.get("clans", [])
			var id = _make_friend(String(kid["name"]), String(cl[0]) if not cl.is_empty() else "", lk, 80, "Senin %s" % ("kızın" if fem else "oğlun"))
			LazyFx.g("KidLife").graduate_into(kid, all()[id])   # doğası, verdiğin derslerle kazandığı Güç, klan gözü
			all()[id]["loyalty"] = 95
			all()[id]["blood"] = cl.duplicate()   # iki ebeveynin klanı (yarı Senju vb.): Senju kanı nakil / Rinnegan için sayılır
			all()[id]["family"] = [{"rel": "Ebeveyni", "name": "%s (sen)" % pr().get("name", ""), "alive": true}]
			if kid.get("sib", false):   # miras sonrası: evdeki küçük kardeşin mezun oldu
				all()[id].erase("child")
				all()[id]["kin"] = "kardeş"
				all()[id]["title"] = "Kardeşin"
				all()[id]["family"] = [{"rel": "Kardeşi", "name": "%s (sen)" % pr().get("name", ""), "alive": true}]
			elif kid.has("aunt"):   # miras torunaysa: evdeki küçükler teyze / amca kuşağı (mirasçı olmaz)
				var au := String(kid["aunt"])
				all()[id].erase("child")
				all()[id]["elder_kin"] = true
				all()[id]["title"] = ("Teyzen" if fem else "Dayın") if au == "anne" else (("Halan" if fem else "Amcan") if au == "baba" else "Akraban")
				all()[id]["family"] = []
			log_event(all()[id], "Akademiden mezun oldu! Alın koruyucusunu sana gösterdi")
			names.append("%s (senin %s)" % [kid["name"], "kızın" if fem else "oğlun"])
	names.append_array(LazyFx.g("Lineage").graduate_all(now, CHILD_GROW))   # torunların: gerçek tanıdık kaydı olur
	for id in all():
		var f: Dictionary = all()[id]
		for m in f.get("family", []):
			if String(m["rel"]) in ["Oğlu", "Kızı"] and m.get("alive", true) and not m.get("grad", false) \
					and now - float(m.get("born", now - CHILD_GROW)) >= CHILD_GROW and randf() < 0.5:
				m["grad"] = true
				var g = _new_grad(vid, m["rel"] == "Kızı", String(f.get("clan", "")), String(m["name"]))
				g["parent"] = "%s'in %s" % [f["name"], "kızı" if m["rel"] == "Kızı" else "oğlu"]
				g["parent_id"] = id
				gl.append(g)
				cohort.append(g)
				names.append("%s (%s)" % [g["name"], g["parent"]])
				log_event(f, "%s akademiden mezun oldu" % m["name"])
	for k in randi_range(2, 4):
		var g = _new_grad(vid, randf() < 0.5, "", "")
		gl.append(g)
		cohort.append(g)
		names.append(g["name"])
	var teach = pr().get("teacher", false) and int(pr().get("lessons", 0)) > 0
	for g in cohort:
		g["student"] = teach
	if Orgs.is_rogue():
		return   # köy hayatı sürer ama kaçağa köyün mezuniyet duyurusu/öğretmen teklifi gelmez
	Hud.banner("AKADEMİ MEZUNİYETİ", "%d yeni genin alın koruyucusunu taktı. Bir saat boyunca akademi avlusundalar." % names.size(), Color(0.7, 0.9, 1.0))
	Hud.msg("Mezunlar: " + ", ".join(names.slice(0, 6)), Color(0.75, 0.9, 1.0), 8.0)
	if teach:
		pr()["lessons"] = 0
		Progress.add_ryo(250 * cohort.size())
		Missions._rep(vid, 5)
		Hud.msg("Ders verdiğin öğrenciler mezun oldu (+%d Ryō, +5 itibar). Seni hocaları olarak tanıyorlar." % (250 * cohort.size()), Color(0.7, 0.9, 1.0), 6.0)
	# Jōnin: isteğe bağlı genin takımı hocalığı
	if int(pr().get("rank", 0)) >= 3 and not pr().get("sensei", false) and cohort.size() >= 3:
		var team = cohort.slice(0, 3)
		Hud.dialog(Progress.home_info()["kage"], "Bu dönemin mezunlarından üçü bir jōnin hocaya ihtiyaç duyuyor: %s. Takımı sen alır mısın? (İsteğe bağlı; görevlerine seninle çıkarlar, büyüdükçe rütbe atlarlar.)" % ", ".join(team.map(func(g): return g["name"])), [
			{"label": "Takımı al (Jōnin hocası ol)", "cb": func(): _take_team(team)},
			{"label": "Şimdi değil", "cb": func(): pass}])


## Jōnin hocalığı: 3 genin öğrencin olur (dost listesine girer, takım sınırı 3)
static func _take_team(team: Array) -> void:
	pr()["sensei"] = true
	var nm = []
	for g in team:
		var sid = _make_friend(String(g["name"]), String(g["clan"]), look_of(g), 45, "Öğrencin")
		all()[sid]["student"] = true
		all()[sid]["family"] = _family(String(g["clan"]), bool(g["female"]), 0)
		log_event(all()[sid], "Senin genin takımına verildi")
		grads().erase(g)
		nm.append(g["name"])
	Hud.banner("JŌNİN HOCASI", "Genin takımın: %s. Takım sınırın 3 kişiye çıktı." % ", ".join(nm), Color(0.7, 0.9, 1.0))


## Kage'den istediğin zaman öğretmenlik görevi (isteğe bağlı): Chūnin -> akademi, Jōnin -> genin takımı
static func _kage_teach_opts() -> Array:
	var rk = int(pr().get("rank", 0))
	if rk < 2:
		return []
	var kt = Progress.home_info()["kage"]
	var opts = []
	if not pr().get("teacher", false):
		opts.append({"label": "Akademide öğretmenlik görevi istiyorum", "cb": func():
			pr()["teacher"] = true
			var ac = Exams.find_point(["academy"])
			Game.profile["waypoint"] = [ac.x, ac.y, ac.z, "Akademi (ders ver)"]
			Game.profile["track"] = "waypoint"
			Hud.dialog(kt, "Akademi senin gibi birine muhtaç. Sınıfa git, hocayla konuşup ders ver. Ders verdiğin dönem mezun olunca öğrencilerin olurlar.", [])})
	else:
		opts.append({"label": "Akademi öğretmenliğini bırakmak istiyorum", "cb": func():
			pr()["teacher"] = false
			Hud.dialog(kt, "Anlaşıldı. Sahada sana daha çok ihtiyaç var zaten.", [])})
	if rk >= 3:
		if not pr().get("sensei", false):
			opts.append({"label": "Bir genin takımı istiyorum (Jōnin hocası)", "cb": func():
				var team = grads().filter(func(g): return true).slice(0, 3)
				while team.size() < 3:
					team.append(_new_grad(Progress.home(), randf() < 0.5, "", ""))
				Hud.dialog(kt, "Akademinin son mezunlarından üçü hâlâ hocasız. Onlar artık senin sorumluluğunda.", [])
				_take_team(team)})
		else:
			opts.append({"label": "Genin takımımı bırakmak istiyorum", "cb": func():
				pr()["sensei"] = false
				for id in party_ids():
					if party_ids().size() > PARTY_MAX:
						all()[id]["party"] = false
				Hud.dialog(kt, "Öğrencilerin seni unutmayacak. Yine de görüşmeye devam edersiniz.", [])})
	return opts


static func _make_friend(nm: String, clan: String, lk: Dictionary, bond: int, title: String) -> String:
	var id = "f%d" % (int(pr().get("friend_seq", 0)) + 1)
	pr()["friend_seq"] = int(pr().get("friend_seq", 0)) + 1
	var l2 = lk.duplicate()
	l2.erase("age")
	all()[id] = {"name": nm, "role": "nurse", "ninja": true, "look": _ser(l2), "bond": bond, "village": Progress.home(), "party": false,
		"last_talk": 0.0, "element": ELS.pick_random(), "clan": clan, "eye": [0, 0], "rank": 0, "family": [], "status": "", "log": [], "news": "",
		"title": title}
	return id


func _spawn_grad(g: Dictionary, at: Vector3) -> Villager:
	var vg: Villager
	if String(g["clan"]) != "":
		var r = ClanResident.new()
		r.clan = String(g["clan"])
		r.vid = String(g["village"])
		r.given = String(g["name"])
		vg = r
	else:
		vg = Villager.new()
	vg.role = "nurse"
	vg.look_extra = look_of(g)
	vg.display_override = String(g["name"])
	vg.set_meta("grad_id", g["gid"])
	get_parent().add_child(vg)
	var q = Missions.open_ground(at, 4.0)
	vg.global_position = q
	vg.home = q
	vg.goal = q
	vg.wander_r = 4.0
	if vg.has_method("set_name_tag"):
		vg.set_name_tag("%s\n%s" % [g["name"], "Öğrencin • Yeni Genin" if g.get("student", false) else ("Yeni Genin" if g["parent"] == "" else g["parent"])], Color(0.7, 0.9, 1.0))
	return vg


static func _meet_grad(v: Node) -> void:
	var gid = String(v.get_meta("grad_id"))
	var g = {}
	for x in grads():
		if x["gid"] == gid:
			g = x
	if g.is_empty():
		return
	v.remove_meta("grad_id")
	_meet(v, String(g["name"]))
	var id = String(v.get_meta("friend_id", ""))
	if id == "":
		return
	var f: Dictionary = all()[id]
	f["rank"] = 0
	f["title"] = "Yeni mezun"
	if String(g["clan"]) != "":
		f["title"] = "%s klanı" % ClanWorld.clan_name(String(g["clan"]))
	if String(g.get("parent_id", "")) != "" and all().has(g["parent_id"]):
		var pf: Dictionary = all()[g["parent_id"]]
		f["family"] = [{"rel": "Annesi" if String(pf["look"].get("gender", "m")) == "f" else "Babası", "name": pf["name"], "alive": String(pf.get("status", "")) != "öldü"}]
		f["bond"] = maxi(int(f["bond"]), int(int(pf["bond"]) / 3))   # anne/babasıyla aran ona da yansır
	if g.get("student", false):
		f["student"] = true
		f["title"] = "Öğrencin"
		f["bond"] = maxi(int(f["bond"]), 30)
	grads().erase(g)
	tag(v)


## Akademi öğretmenliği (Chūnin+, isteğe bağlı): ders ver -> Ryō, itibar; ders verdiğin dönem mezun olunca öğrencilerin olur
static func _teacher_opts() -> Array:
	if int(pr().get("rank", 0)) < 2:
		return []
	var opts = []
	if not pr().get("teacher", false):
		opts.append({"label": "Akademide öğretmenlik yapmak istiyorum", "cb": func():
			pr()["teacher"] = true
			Hud.dialog("Akademi", "Bir chūnin'in ders vermesi çocuklara çok iyi gelir! Ders verdikçe sınıfın seni tanır; mezun olduklarında senin öğrencilerin olurlar.", [])
			Hud.banner("AKADEMİ ÖĞRETMENİ", "İstediğin zaman ders verebilir ya da bırakabilirsin.", Color(0.7, 0.9, 1.0))})
		return opts
	var left = 900.0 - (Time.get_unix_time_from_system() - float(pr().get("last_lesson", 0.0)))
	if left <= 0.0:
		for ls in [["Taijutsu dersi ver", "Çocuklarla temel duruşları ve yumruk serilerini çalıştın."], ["Ninjutsu dersi ver", "Mühür dizilerini ve Bunshin'i anlattın; biri ilk kez başardı!"], ["Strateji dersi ver", "Shōgi tahtasında pusu kurmayı ve geri çekilmeyi gösterdin."]]:
			var txt = String(ls[1])
			opts.append({"label": ls[0], "cb": func():
				pr()["last_lesson"] = Time.get_unix_time_from_system()
				pr()["lessons"] = int(pr().get("lessons", 0)) + 1
				var pay = 150 + int(pr().get("rank", 2)) * 100
				Progress.add_ryo(pay)
				Progress.add_xp(40 + int(pr().get("level", 1)) * 3)
				Missions._rep(Progress.home(), 2)
				Hud.dialog("Sınıf", txt + " Bu dönemin öğrencileri mezun olunca seni hocaları olarak anacak.", [])
				Hud.msg("Ders verildi: +%d Ryō, +2 itibar" % pay, Color(0.7, 0.9, 1.0))})
	else:
		opts.append({"label": "Ders ver (sonraki ders %d dk sonra)" % ceili(left / 60.0), "cb": func(): Hud.msg("Çocuklar teneffüste. Biraz sonra gel.", Color(0.8, 0.85, 1.0))})
	opts.append({"label": "Öğretmenliği bırak", "cb": func():
		pr()["teacher"] = false
		Hud.msg("Akademi öğretmenliğini bıraktın.", Color(0.8, 0.85, 1.0))})
	return opts


static func on_kill() -> void:
	var p = Game.profile
	p["fr_kills"] = int(p.get("fr_kills", 0)) + 1
	if int(p["fr_kills"]) % 5 == 0:
		for id in party_ids():
			add_bond(id, 1, true)


func _process(dt: float) -> void:
	if Game.paused:
		return
	if _active():
		_grad_tick(dt)
		_act_tick(dt)
	if _active() and not pr().is_empty():
		LazyFx.g("Kin").ensure()
		LazyFx.g("Kin").tick(dt)
		LazyFx.g("KinDrama").tick(dt)
		if not Missions.quiet():
			LazyFx.g("RogueKin").tick(dt)
	if _active() and not all().is_empty():
		_baby_tick()
		HomeLife.tick(dt)
		Wedding.tick(dt)
		LazyFx.g("SchoolVisit").tick()
		_world_tick(dt)
		LazyFx.g("MealInvite").tick(dt)   # acıkınca kardeş / yakın dost yemeğe çağırır
		if not Missions.quiet():
			life_t -= dt
			_circle_tick(dt)
		if life_t <= 0.0:
			life_t = randf_range(240.0, 480.0)
			_life_event()
			LazyFx.g("Lineage").step()   # çocukların / torunların: yetişkin olunca evlenir, çocukları olur
	t -= dt
	if t > 0.0:
		return
	t = 0.4
	var ids = party_ids() if _party_ok() else []
	# takımdan çıkanları kaldır, yenileri ekle
	for m in members.duplicate():
		if not m["id"] in ids:
			_despawn(m)
			members.erase(m)
	for id in ids:
		if members.filter(func(m): return m["id"] == id).is_empty():
			members.append({"id": id, "node": null, "down": 0.0})
	if members.is_empty():
		return
	bond_t += 0.4
	if bond_t >= 90.0:
		bond_t = 0.0
		for m in members:
			if m["node"] != null:
				add_bond(m["id"], 1, true)
	var pp = Game.player.global_position
	var i = 0
	for m in members:
		var n = m["node"]
		if n != null and is_instance_valid(n) and not n.is_dead():
			var off = Vector3(cos(i * 2.4 + 0.6), 0, sin(i * 2.4 + 0.6)) * 4.0
			n.home = pp + off
			if n.global_position.distance_to(pp) > 60.0:
				var q = pp + off
				q.y = Game.jutsu_floor_at(q).y   # mağarada oda zemini (arazi 1500 m aşağıda)
				FX.smoke_puff(n.global_position + Vector3.UP, 0.6, 8)
				n.global_position = q
				n.target = null
				FX.smoke_puff(q + Vector3.UP, 0.6, 8)
			elif n.target == null:
				n.wander_to = pp + off
		elif n != null and (not is_instance_valid(n) or n.is_dead()):
			m["node"] = null
			m["down"] = RETURN_T
			var f: Dictionary = all()[m["id"]]
			if randf() < DEATH_P:
				_die_in_battle(m["id"], n)
			else:
				injure(m["id"], "savaşta ağır yaralandı")
		elif float(m["down"]) > 0.0:
			m["down"] = float(m["down"]) - 0.4
		else:
			m["node"] = _spawn(m["id"])
		i += 1


## Çevren kendiliğinden genişler: köyünde yakınından geçen gerçek ninjalardan sana yakın olan (klandaşın, aynı rütbe, yaşıtın)
## bir süre sonra kendini tanıtır ve tanıdığın olur — "Kendini tanıt" demesen de hayatına yeni insanlar girer.
## Çevre büyüdükçe yavaşlar (40 tanıdıkta durur). Görevde / sınavda işlemez.
var _circle_t := 120.0
func _circle_tick(dt: float) -> void:
	_circle_t -= dt
	if _circle_t > 0.0:
		return
	_circle_t = randf_range(150.0, 300.0)
	var n_known = all().size()
	if Orgs.is_rogue() or randf() > 1.0 - n_known / 40.0 or Hud.dialog_open():
		return
	var pp = Game.player.global_position
	if LazyFx.g("Crime")._village_at(pp) != Progress.home():
		return
	var me = pr()
	var best: Node = null
	var best_w = 0.0
	for v in get_tree().get_nodes_in_group("talkers"):
		if not is_instance_valid(v) or not v.has_meta("world_person") or String(v.get_meta("friend_id", "")) != "" or v.global_position.distance_to(pp) > 22.0:
			continue
		if Time.get_ticks_msec() - int(v.get_meta("bumped_t", -999999)) < 120000:
			continue   # az önce çarptığın kişi seninle tanışmaya gelmez
		var wp = WorldPeople.get_p(String(v.get_meta("world_person")))
		if wp.is_empty() or WorldPeople.is_rogue(wp) or String(wp["village"]) != Progress.home() or WorldDay.friend_of(String(wp["id"])) != "":
			continue
		var w = 1.0
		if String(wp["clan"]) != "" and String(wp["clan"]) == String(me.get("clan", "")):
			w += 3.0   # klandaşın seni tanır
		if clampi(int(wp["rank"]), 0, 2) == clampi(int(me.get("rank", 1)) - 1, 0, 2):
			w += 2.0   # aynı rütbe: aynı görev masası, aynı antrenman sahası
		if absf(Aging.person_years(wp) - Aging.player_years()) < 6.0:
			w += 1.5   # yaşıtın
		w *= randf_range(0.6, 1.4)
		if w > best_w:
			best_w = w
			best = v
	if best != null:
		_approach(best)


## Tanışma olayı (2026-12-06 Discord): kişi yanına yürür, ne yaptığına göre konuşur (antrenmandaysan "iyi teknik, bir gün birlikte
## çalışalım"), sen kabul edersen tanıdığın olur. Yetişemezse / sen uzaklaşırsan vazgeçer.
var _appr: Node = null
func _approach(v: Node) -> void:
	if _appr != null and is_instance_valid(_appr):
		return
	_appr = v
	var training: bool = Time.get_ticks_msec() - int(Game.get_meta("train_t", -999999)) < 90000
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(v) and Game.player != null and Time.get_ticks_msec() - t0 < 20000:
		var pp: Vector3 = Game.player.global_position
		var d: float = (v as Node3D).global_position.distance_to(pp)
		if d > 40.0 or Hud.dialog_open() or not Missions.active().is_empty():
			break
		if d < 2.6:
			# kim konuşuyor (2026-12-06 tanisma_olayi.png: bankta oturan ihtiyar "birlikte antrenman yapalım mı" diyordu): ad kişinin
			# kendi adı; "antrenman" sözü yalnız kendisi de sahada antrenman yapan ninjadan, yaşlı / oturan kişi kendi ağzıyla konuşur
			var wp2: Dictionary = WorldPeople.get_p(String(v.get_meta("world_person", "")))
			var given := String(wp2.get("name", "")) if not wp2.is_empty() else (String(v.get("display")) if v.get("display") != null else "")
			var act := String(v.get_meta("world_act", ""))
			var elder: bool = not wp2.is_empty() and Aging.person_years(wp2) >= 55.0 or String(v.get("role")) == "sitter" and act != "antrenman"
			var lines: Array
			var tail: String
			if training and act == "antrenman" and not elder:
				lines = ["İyi teknik! Her gün buradasın, çok çalışıyorsun.", "Sabahtan beri izliyorum, vuruşların sertleşmiş.", "Bu sahada senin kadar ter döken azdır."]
				tail = "Bir gün birlikte antrenman yapalım mı?"
			elif elder:
				lines = ["Gençleri izlemek bu yaşta en büyük keyfim. Seni de sık görüyorum.", "Benim zamanımda da senin gibi hırslı çocuklar vardı.", "Bu bankta oturup köyü izlerim; seni hep koşarken görüyorum."] if training else ["Bu bankta oturup köyü izlerim; seni sık görüyorum.", "Gençlerin adını öğrenmeyi severim, yaşlı kafa unutsa da.", "Köyde adın geçiyor evlat, merak ettim."]
				tail = "Bir ihtiyarla tanışır mısın?"
			else:
				lines = ["Antrenmanlarını gördüm, emek veriyorsun.", "Seni bu sokaklarda sık görüyorum."] if training else ["Seni bu sokaklarda sık görüyorum.", "Hep aynı yoldan geçiyoruz, değil mi?", "Köyde adın geçiyor, merak ettim."]
				tail = "Tanışalım mı?"
			Hud.dialog(given if given != "" else "Ninja", "%s %s" % [Lang.t(String(lines.pick_random())), Lang.t(tail)], [
				{"label": "Olur, tanışalım", "cb": func(): if is_instance_valid(v): WorldDay.meet(v, true)},
				{"label": "Şimdi değil", "cb": func(): if is_instance_valid(v): v.say(Lang.t("Peki, başka zaman."), 3.0)}])
			break
		v.approach = Game.player
		await get_tree().create_timer(0.3).timeout
	_appr = null
	while is_instance_valid(v) and Hud.dialog_open():
		await get_tree().create_timer(0.3).timeout
	if is_instance_valid(v):
		v.approach = null


## Takımdaki dostun yanında [F]
func _unhandled_input(ev: InputEvent) -> void:
	if not ev.is_action_pressed("interact") or Game.player == null or Game.paused:
		return
	for m in members:
		var n = m.get("node")
		if n != null and is_instance_valid(n) and not n.is_dead() and n.global_position.distance_to(Game.player.global_position) < 3.0:
			get_viewport().set_input_as_handled()
			var fid = String(m["id"])
			var opts = _friend_opts(fid, null)
			opts.append({"label": "İhanet et (saldır!)", "cb": func():
				var c = LazyFx.g("Crime").inst()
				if c:
					members.erase(m)
					c.betray(n, fid)})
			Hud.dialog(String(all()[fid]["name"]), greeting(fid), opts)
			return
