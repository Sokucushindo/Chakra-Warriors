extends Node
## RPG ilerleme (autoload "Progress"): XP/seviye, rütbe, hikâye zinciri, hocalar, etkileşimler, öğrenme.

## Oyuncunun köyüne göre: Kage unvanı, hocalar, alın koruyucu/yelek rengi, önerilen element
## Karakter yaratmada seçilemeyen soylar (Ōtsutsuki: tanrısal soy, oyuncu olamaz)
const UNPLAYABLE_CLANS := ["otsutsuki"]
const HOME_VILLAGES := {
	"konoha": {"kage": "Hokage", "s1": "Hoshino-sensei", "s2": "Kurogane-sensei", "band": Color(0.15, 0.22, 0.55), "vest": Color(0.38, 0.48, 0.28), "element": "katon", "lookout": "Hokage Kayası", "dir": "köyün kuzeybatısı"},
	"suna": {"kage": "Kazekage", "s1": "Takeru-sensei", "s2": "Saji-sensei", "band": Color(0.42, 0.33, 0.22), "vest": Color(0.72, 0.62, 0.45), "element": "fuuton", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"kiri": {"kage": "Mizukage", "s1": "Nagisa-sensei", "s2": "Shiozaki-sensei", "band": Color(0.2, 0.26, 0.38), "vest": Color(0.42, 0.5, 0.45), "element": "suiton", "lookout": "Sis Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"kumo": {"kage": "Raikage", "s1": "Raizo-sensei", "s2": "Kumoji-sensei", "band": Color(0.12, 0.12, 0.14), "vest": Color(0.85, 0.85, 0.82), "element": "raiton", "lookout": "Bulut Kayası", "dir": "köyün içindeki Akademi yerleşkesi"},
	"ame": {"kage": "Ame no Osa", "s1": "Kirisame-sensei", "s2": "Tsuyu-sensei", "band": Color(0.28, 0.3, 0.34), "vest": Color(0.32, 0.34, 0.38), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"tani": {"kage": "Tani no Osa", "s1": "Kawase-sensei", "s2": "Iwatani-sensei", "band": Color(0.36, 0.26, 0.18), "vest": Color(0.6, 0.48, 0.3), "element": "doton", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"shimo": {"kage": "Shimo no Osa", "s1": "Shimotsuki-sensei", "s2": "Hyōga-sensei", "band": Color(0.26, 0.32, 0.4), "vest": Color(0.42, 0.48, 0.56), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"yu": {"kage": "Yu no Osa", "s1": "Yuge-sensei", "s2": "Atsumi-sensei", "band": Color(0.22, 0.26, 0.34), "vest": Color(0.56, 0.3, 0.24), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"oto": {"kage": "Oto no Osa", "s1": "Kagura-sensei", "s2": "Hibiki-sensei", "band": Color(0.2, 0.18, 0.24), "vest": Color(0.6, 0.58, 0.64), "element": "fuuton", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"taki": {"kage": "Taki no Osa", "s1": "Kiyose-sensei", "s2": "Minase-sensei", "band": Color(0.24, 0.3, 0.3), "vest": Color(0.46, 0.48, 0.42), "element": "suiton", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"kusa": {"kage": "Kusa no Osa", "s1": "Kayano-sensei", "s2": "Kusamaru-sensei", "band": Color(0.3, 0.38, 0.26), "vest": Color(0.44, 0.48, 0.36), "element": "katon", "lookout": "Gözetleme Kulesi", "dir": "köyün içindeki Akademi yerleşkesi"},
	"iwa": {"kage": "Tsuchikage", "s1": "Ganseki-sensei", "s2": "Tsuchiya-sensei", "band": Color(0.45, 0.18, 0.15), "vest": Color(0.55, 0.25, 0.2), "element": "doton", "lookout": "Taş Kule", "dir": "köyün içindeki Akademi yerleşkesi"},
}

## Akademi başlangıcı (0..3) metinleri; sonrası serbest oyun (Journal). Köye göre {kage}, {vn}, {s1}... doldurulur.
const STORY_T := [
	"Ninja Akademisi'ne git ve hocan {s1} ile konuş. (Akademi, {dir})",
	"Akademi avlusundaki kuklalara 25 darbe vur, sonra hocana dön.",
	"Hocandan Henge no Jutsu'yu öğren ve bir kez kullan [slot 1].",
	"Mezuniyet Sınavı: hocanla konuş (yazılı + sınav odasında Bunshin/Henge + bahçede Kawarimi ve atış), ardından jōnin hocan {s2} ile takım sınavı.",
	# 4: serbest oyun — sabit ana hikâye yok; metin Journal.objective_text() ile oyuncunun kendi hedeflerinden kurulur
	"Yolun açık.",
]
var STORY: Array = []


func _ready() -> void:
	refresh_story()


## Küçük köy: lideri Kage değil, köyün kendi meclisinin lideri (Kusa no Osa, Ame no Osa...). Büyük beş köy dışındaki başlangıç köyleri.
const GREAT_FIVE := ["konoha", "suna", "kiri", "kumo", "iwa"]
static func minor_leader(vid: String) -> bool:
	return vid != "" and not vid in GREAT_FIVE and not LazyFx.g("VillageRise").is_city(vid)


func home() -> String:
	var h = String(Game.profile.get("village", "konoha")) if not Game.profile.is_empty() else "konoha"
	return h if HOME_VILLAGES.has(h) else "konoha"


func home_info() -> Dictionary:
	return HOME_VILLAGES[home()]


func kage_title(vid: String) -> String:
	if LazyFx.g("VillageRise").is_city(vid):
		return String(LazyFx.g("VillageRise").CITY_TITLE.get(vid, "Kage"))   # gizli köy ilan edilmiş küçük köy
	return HOME_VILLAGES.get(vid, {}).get("kage", "Köy Lideri")


## Hikâye metinlerini oyuncunun köyüne göre yeniden kurar (yeni oyun / kayıt yükleme)
func refresh_story() -> void:
	var info = home_info()
	var vn = String(Game.village(home()).get("name", "Konoha")) if Game.world_info.has("villages") else "Konoha"
	STORY.clear()
	for t in STORY_T:
		STORY.append(LazyFx.g("Lang").t(String(t)).replace("{kage}", info["kage"]).replace("{vn}", vn).replace("{s1}", info["s1"]).replace("{s2}", LazyFx.g("GeninSquad").sensei_name() if not p().is_empty() else info["s2"])
			.replace("{lookout}", info["lookout"]).replace("{dir}", LazyFx.g("Lang").t(String(info["dir"]))))


## Yeni oyunda doğma noktası: akademinin önü (Konoha'da eski nokta)
func home_spawn() -> Vector3:
	var vid = home()
	var v = Game.village(vid)
	if vid == "konoha":   # eski sabit nokta yeni yerleşimde bir evin içine düşüyordu: en yakın açık zemin
		return Missions.open_ground(Game.from_map(Vector2(v["x"] - 120, v["y"] + 120)), 20.0)
	var c = Vector2(v["x"], v["y"])
	var best = {}
	var bd = 1e12
	for it in Interact.items:
		if it["kind"] == "academy":
			var d = Game.to_map(it["pos"]).distance_to(c)
			if d < bd:
				bd = d; best = it
	if not best.is_empty():
		return best["pos"] + Vector3(0, 0.5, 10)
	return Game.from_map(c + Vector2(0, -float(v["r"]) * 0.4))


func p() -> Dictionary:
	return Game.profile


func story() -> int:
	return int(p().get("story", 0))


func set_story(i: int) -> void:
	# hikâye adımı tamamlama ödülü (erken adımlar seviye atlatır)
	i = mini(i, LazyFx.g("Journal").FREE)
	var prev = int(p().get("story", 0))
	if i > prev:
		add_xp(80 + 60 * i)
	p()["story"] = i
	if i == LazyFx.g("Journal").FREE and prev < LazyFx.g("Journal").FREE:
		# mezuniyet: bundan sonrası oyuncunun kendi hikâyesi
		LazyFx.g("Journal").add("Akademiden mezun oldun ve alın koruyucunu taktın. Bundan sonrasını sen yazacaksın.", "milestone")
		Hud.banner("YOLUN AÇIK", "Sabit bir hikâye yok — Tab > Görevler > Yolun", Color(1, 0.85, 0.45))
	Hud.objective_changed()
	Sfx.play("levelup", null, 1.3, 0.5)
	Game.save_game()


## Rütbe için sayılan görevler: D ve üstü (Genin'ken yapılan C-rank'ler de sayılır)
func genin_missions() -> int:
	var md: Dictionary = p().get("missions_done", {})
	var n = 0
	for r in ["D", "C", "B", "A", "S"]:
		n += int(md.get(r, 0))
	return n


## Hikâye hedef metni + ilerleme sayacı (HUD ve Görevler sekmesi kullanır)
func objective_text() -> String:
	if p().get("orphan_start", false) and LazyFx.g("OrphanPath").active():
		return LazyFx.g("OrphanPath").objective()   # Ame yetimi: akademi yerine yetim yolu
	var s = story()
	if s >= LazyFx.g("Journal").FREE:
		return LazyFx.g("Journal").objective_text()
	var t: String = STORY[mini(s, STORY.size() - 1)] if not STORY.is_empty() else ""
	var pr = p()
	if s == 3 and pr.get("flags", {}).get("academy_passed", false):
		t = "Mezun oldun! Takım sınavı: Antrenman Alanı'na git ve jōnin hocan %s ile konuş (oku takip et)." % LazyFx.g("GeninSquad").sensei_name()
	elif s == 3:
		t = "Mezuniyet Sınavı: Akademi'de hocan %s ile konuş (Güç %d/5)." % [home_info()["s1"], int(pr.get("level", 1))]
	return t


func new_profile(opts: Dictionary) -> Dictionary:
	var pr = {
		"slot": opts.get("slot", 1), "name": opts.get("name", "İsimsiz"), "gender": opts.get("gender", "m"),
		"clan": opts.get("clan", "none"), "soy": opts.get("soy", ""), "sand_line": opts.get("sand_line", "suna") if opts.get("clan", "none") == "sabaku" else "", "elements": [opts.get("element", "katon")], "element_known": false,
		"look": opts.get("look", {}), "level": 1, "xp": 0, "rank": 0, "ryo": 150, "sp": 0, "skills": [],
		"learned": [], "slots": ["", "", "", "", "", "", "", "", ""], "inventory": {"kunai": 1, "shuriken": 1, "salve": 2, "pill": 1},
		"throw_sel": "kunai", "summon": "kurbağa", "story": 0, "seed": randi(), "journal": [], "goals": [], "flags": {}, "missions_done": {"D": 0, "C": 0, "B": 0, "A": 0, "S": 0},
		"active_mission": {}, "visited": ["konoha", "suna", "kiri", "kumo", "iwa"], "stats": {"kills": 0}, "time": 0.32,
		"village": opts.get("village", "konoha"), "rep": {}, "bingo": {"list": [], "next": 1, "refresh": 900.0},
	}
	pr["look"]["village"] = pr["village"]
	if pr["clan"] == "hoshigaki" and not ClanWorld.HOSHIGAKI_SKINS.has(pr["look"].get("skin")):
		pr["look"]["skin"] = ClanWorld.HOSHIGAKI_SKINS[0]   # Hoshigaki teni mavi/gri (yaratıcıda değiştirilmediyse de)
	# akademi öğrencisi: alın koruyucu yok
	pr["look"]["band"] = null
	return pr


# ------------------------------------------------------------------ XP / seviye
## Seviye sistemi kaldırıldı (yaptıkça gelişme: Mastery). Eski XP ödülleri artık bir şey vermez.
func add_xp(_amount: int) -> void:
	return


## Ustalıklardan türeyen güç değiştiğinde: eskiden seviye atlayınca olanlar (klan teknikleri, canavar teknikleri, hikâye)
func on_power_changed() -> void:
	TailedBeasts.teach_beast_arts()
	if Game.player:
		Game.player.apply_profile_stats()
	_check_story_levels()
	clan_unlocks()


## Klan teknikleri: seviye şartı karşılanınca otomatik öğrenilir
## Seviye/klan/göz/doğa ile kendiliğinden açılan jutsular: klan hiden'leri, uyanmış kekkei genkai,
## takılı dōjutsu gözü teknikleri, sennin modu teknikleri. Seviye atlayınca ve ekipman değişince çağrılır.
func clan_unlocks(announce := true) -> void:
	var pr = p()
	if pr.is_empty():
		return
	_check_kg_awaken(announce)
	_prune_ms(pr)
	var lv = int(pr["level"])
	for jid in Data.jutsu.keys():
		if jid.begins_with("_") or jid in pr["learned"]:
			continue
		var j: Dictionary = Data.jutsu[jid]
		var lp = String(j.get("learn", ""))
		var ok = false
		var cln := String(pr.get("clan", ""))
		if not ClanWorld.sand_ok(cln, String(pr.get("sand_line", "")), jid):
			continue   # Kazekage ailesi: başka soyun tekniği (altın kum / demir kum / kum karışmaz)
		if cln == "sabaku" and ClanWorld.sand_line_of(jid) != "":
			ok = true   # kendi soyunun tekniği: klan tekniği gibi Güç ile (özel görev etiketi olanlar dahil)
		elif lp == "clan" or lp == "clan:" + String(pr.get("clan", "")):
			ok = lp != "clan" or j.get("clan", "") == pr.get("clan", "")
		elif lp.begins_with("kg:"):
			ok = has_nature(lp.substr(3))
		elif lp.begins_with("eye:"):
			ok = has_eye(lp.substr(4)) and Eyes.ms_allowed(pr, jid)
		elif lp == "sage:any":
			ok = "sage" in pr.get("skills", [])
		# göz teknikleri gözle gelir: rütbe şartı aranmaz (Rinnegan takılıyken teknikleri hiç açılmıyordu)
		if ok and lv >= int(j.get("level", 1)) and (lp.begins_with("eye:") or LazyFx.g("Gear").eff_rank(pr) >= int(j.get("rank", 0))) and element_block(jid) == "":
			learn(jid, announce)
	# aile öğretisi: gizli tekniği olmayan klanlar, ünlü üyesinin kanon tekniklerini evde öğrenir (Güç şartı; rütbe aranmaz)
	var fam: Array = Data.clans.get(String(pr.get("clan", "")), {}).get("family_arts", [])
	for jid in fam:
		if jid in pr["learned"] or not Data.jutsu.has(jid):
			continue
		if lv >= int(Data.jutsu[jid].get("level", 1)) and element_block(jid) == "":
			learn(jid, false)
			if announce:
				Hud.msg("Ailen sana %s tekniğini öğretti." % String(Data.jutsu[jid].get("name", jid)), Color(0.85, 0.9, 0.7), 5.0)
				LazyFx.g("Journal").add("Ailemden %s tekniğini öğrendim." % String(Data.jutsu[jid].get("name", jid)), "milestone")


# ------------------------------------------------------------------ doğalar (element + kekkei genkai) ve öğrenme şartları
const EYE_KINDS := {"sharingan": [1, 4, 5], "mangekyo": [4, 5], "ems": [5], "rinnegan": [6], "rinne_sharingan": [], "byakugan": [2],
	"tenseigan": [7], "jogan": [8], "ketsuryugan": [3], "kokugan": []}


## Temel chakra doğası ya da uyanmış kekkei genkai (mokuton, hyoton, yoton, ... shikotsumyaku)
func has_nature(n: String) -> bool:
	var pr = p()
	if pr.is_empty():
		return false
	if n in pr.get("elements", []) or n in pr.get("natures", []):
		return true
	return false


## Element şartı: tekniğin istediği her doğaya sahip olmalısın (Su ile başlayan Ateş jutsusu öğrenemez).
## Klan teknikleri de dahil: klanın elementini sonradan ikinci doğa olarak alınca kendiliğinden açılır.
## İstisna: Efsane Yolu ustalarının kendi stilleri, göz ve sennin teknikleri. "" = sorun yok
func element_block(jid: String) -> String:
	var j: Dictionary = Data.jutsu.get(jid, {})
	var lp = String(j.get("learn", ""))
	# göz teknikleri göz gücüyle çalışır (Amaterasu, Enton); ama Şimşek'i göze bağlayanlar Raiton ister
	if lp.begins_with("path:") or lp.begins_with("sage") or lp.begins_with("beast:") or lp.begins_with("weapon:") or (lp.begins_with("eye:") and not jid in ["raiden", "kamui_raikiri", "indora_no_ya"]):
		return ""
	# kana bağlı teknik: nakil hücreyle değil, yalnız o soyun kanıyla (Hashirama seviyesi Mokuton)
	var bl = String(j.get("blood", ""))
	if bl != "" and String(p().get("clan", "")) != bl:
		return "%s yalnız %s kanı taşıyanlara açılır." % [String(j.get("name", jid)).split(" (")[0], String(Data.clans.get(bl, {}).get("name", bl))]
	# Kazekage ailesi: başka soyun tekniği ("Jiton gerekli" diyordu; asıl sebep soy farkı — Gaara'nın kumu Jiton taşımaz)
	var cln0 := String(p().get("clan", ""))
	if cln0 == "sabaku" and not ClanWorld.sand_ok(cln0, String(p().get("sand_line", "")), jid):
		var Lg = LazyFx.g("Lang")
		return Lg.t("%s %s soyunun tekniği; senin soyun %s. (Kazekage ailesinin soyu karakter oluştururken seçilir.)") % [String(j.get("name", jid)).split(" (")[0], Lg.t(String(ClanWorld.SAND_LINE_NAMES.get(ClanWorld.sand_line_of(jid), ""))), Lg.t(String(ClanWorld.SAND_LINE_NAMES.get(String(p().get("sand_line", "suna")) if String(p().get("sand_line", "")) != "" else "suna", "")))]
	var els: Array = j.get("elements", [])
	if els.is_empty() and String(j.get("element", "")) != "":
		els = [String(j["element"])]
	for el in els:
		if not has_nature(el):
			return "%s için %s doğası gerekli." % [String(j.get("name", jid)).split(" (")[0], LazyFx.g("Elements").NAMES.get(el, el)]
	return ""


## Kekkei genkai görevi bitti (Missions hook)
func kg_quest_done(m: Dictionary, ok: bool) -> void:
	LazyFx.g("KgPaths").quest_done(m, ok)


## Kekkei genkai uyanışı (klan soyu, nadir olay ya da görev ödülü)
func awaken_nature(n: String, announce := true) -> void:
	var pr = p()
	if pr.is_empty() or has_nature(n):
		return
	if not pr.has("natures"):
		pr["natures"] = []
	pr["natures"].append(n)
	if announce:
		Hud.banner("KEKKEI GENKAI UYANDI", LazyFx.g("Elements").NAMES.get(n, n.capitalize()), Color(0.9, 0.75, 0.3))
		Sfx.play("levelup", null, 0.6)
	clan_unlocks(announce)


func _check_kg_awaken(announce: bool) -> void:
	var pr = p()
	var cl: Dictionary = Data.clans.get(pr.get("clan", "none"), {})
	var src: Array = []
	for n in cl.get("kg_natures", []):
		if String(pr.get("clan", "")) == "sabaku" and String(pr.get("sand_line", "suna")) in ["", "suna"] and n == "jiton":
			continue   # Gaara soyu: kum Shukaku'dan / kendi chakrasından, Mıknatıs Salınımı değil
		src.append([n, int(cl.get("kg_level", 1))])
	# klansız kan soyu (Darui'nin Ranton'u, Pakura'nın Shakuton'u gibi klan adı olmayan kekkei genkai)
	var soy: Dictionary = LazyFx.g("KgPaths").SOY.get(String(pr.get("soy", "")), {})
	if not soy.is_empty():
		src.append([String(soy["nature"]), int(soy["level"])])
	for sn in src:
		var n: String = sn[0]
		# kanon: Mokuton = Doton + Suiton'un birleşimi; Senju'da bile ancak iki doğayı da taşıyanda uyanır (Hashirama)
		if n == "mokuton" and not (has_nature("doton") and has_nature("suiton")):
			if announce and int(pr["level"]) >= int(sn[1]) and not pr.get("flags", {}).get("mokuton_hint", false):
				pr["flags"]["mokuton_hint"] = true
				Hud.msg("Senju kanında Ağaç uyuyor: Doton ve Suiton doğalarını birlikte taşırsan Mokuton uyanır.", Color(0.6, 0.85, 0.45), 6.0)
			continue
		if int(pr["level"]) >= int(sn[1]) and not has_nature(n):
			if not pr.has("natures"):
				pr["natures"] = []
			pr["natures"].append(n)
			if announce:
				Hud.banner("KEKKEI GENKAI UYANDI", LazyFx.g("Elements").NAMES.get(n, n.capitalize()), Color(0.9, 0.75, 0.3))


func has_eye(kind: String) -> bool:
	if kind == "rinne_sharingan":   # kaldırıldı (Ōtsutsuki içeriği oyunda yok)
		return false
	var want: Array = EYE_KINDS.get(kind, [])
	for slot in ["sag_goz", "sol_goz"]:
		var g = LazyFx.g("Gear").equipped(p(), slot)
		if not g.is_empty() and int(LazyFx.g("Gear").item(g["id"]).get("eye", {}).get("kind", 0)) in want:
			return true
	return false


## Bir jutsuyu şu an öğrenebilir mi? "" = evet, değilse sebep
## Göz kimliğinin oyuncuya görünen adı (jutsu şartlarında)
func eye_name(id: String) -> String:
	return String({"sharingan": "Sharingan", "mangekyo": "Mangekyō Sharingan", "ems": "Ebedi Mangekyō Sharingan", "rinnegan": "Rinnegan",
		"byakugan": "Byakugan", "tenseigan": "Tenseigan", "jogan": "Jōgan"}.get(id, id.capitalize()))


func can_learn(jid: String) -> String:
	var pr = p()
	var j: Dictionary = Data.jutsu.get(jid, {})
	if j.is_empty():
		return "Bilinmeyen jutsu"
	if jid in pr["learned"]:
		return "Zaten biliyorsun"
	var creq = LegendPaths.canon_req(jid)   # kanon şartı (jinchūriki vb.) — hocalar da öğretemez
	if creq != "":
		return creq.left(1).to_upper() + creq.substr(1)
	if Eyes.ms_tracked(jid) and not Eyes.ms_allowed(pr, jid):
		for st in Eyes.MS_STYLES:
			if jid in Eyes.MS_STYLES[st]["eyes"]:
				return "Göz tekniği (%s, sağ/sol göz yuvası)" % Eyes.MS_STYLES[st]["name"]
			if jid in Eyes.MS_STYLES[st]["jutsu"]:
				return "%s Mangekyō'su gerekir" % Eyes.MS_STYLES[st]["name"]
	# başka klanın hiden tekniği: seviyeden önce (Sharingan "Ustalık" eksikliğini aşar, klanı aşamaz)
	var jc = String(j.get("clan", ""))
	if jc != "" and jc != String(pr.get("clan", "")) and (String(j.get("learn", "")) == "clan" or String(j.get("category", "")) == "hiden"):
		return "Klan tekniği (%s)" % String(Data.clans.get(jc, {}).get("name", jc.capitalize()))
	if int(pr["level"]) < int(j.get("level", 1)):
		return "Güç %d gerekli" % int(j.get("level", 1))
	if LazyFx.g("Gear").eff_rank(pr) < int(j.get("rank", 0)):
		return "%s rütbesi gerekli" % Data.RANKS[int(j.get("rank", 0))]
	for el in j.get("elements", []):
		if not has_nature(el):
			return "%s doğası gerekli" % LazyFx.g("Elements").NAMES.get(el, el)
	var lp = String(j.get("learn", ""))
	if lp.begins_with("kg:") and not has_nature(lp.substr(3)):
		return "Kekkei genkai gerekli: %s" % Menus._el_name(lp.substr(3))
	if lp.begins_with("eye:") and not has_eye(lp.substr(4)):
		return "%s gözü gerekir" % eye_name(lp.substr(4))
	if lp.begins_with("clan:") and lp.substr(5) != pr.get("clan", ""):
		return "Klan tekniği"
	if lp == "sage:any" and not "sage" in pr.get("skills", []):
		return "Sennin modu gerekli"
	if lp.begins_with("weapon:"):
		return "%s ele geçirilince öğrenilir" % String(LazyFx.g("Gear").item(lp.substr(7)).get("name", lp.substr(7)))
	if lp.begins_with("beast:"):
		return "%s jinchūriki'si olmalısın" % String(LazyFx.g("BeastModels").INFO.get(lp.substr(6), {}).get("name", lp.substr(6))).split(" —")[0]
	if lp.begins_with("contract:"):
		return "%s gerekli" % String(LazyFx.g("Contracts").DEFS.get(lp.substr(9), {}).get("name", "Çağırma sözleşmesi"))
	if lp == "kinjutsu":
		return "Yasak teknik: Yeraltı Simsarı'ndan parşömenin izini al, saklandığı yerden çıkar"
	if lp == "shrine:uzumaki":
		return "Uzushio harabesindeki Uzumaki maske tapınağı (Uzumaki klanı ya da Kage)"
	if lp == "shrine:hozuki":
		return "Hōzuki-jō'nun yer altı laboratuvarında saklı (Tenrō klanı ya da Kusa'nın Osa'sı)"
	if lp.begins_with("quest:"):
		return "Özel görevle öğrenilir"
	if lp.begins_with("locked:"):
		return "Şu an öğrenilemez"
	if lp.begins_with("path:"):
		return "Efsane Yolu: %s ustası öğretir" % LegendPaths.PATHS.get(lp.substr(5), {}).get("name", "bir yolun")
	return ""


## can_learn sebebinin oyuncuya görünen hâli: sebep Türkçe üretilir (başka sistemler bu metne bakar), çeviri gösterirken kalıptan
## yapılır ("Güç 40 gerekli" -> "Güç %d gerekli" kalıbı -> İngilizce). Kalıp tanınmazsa olduğu gibi.
const REASON_PAT := [["Güç ", " gerekli", "Güç %d gerekli", true], ["", " rütbesi gerekli", "%s rütbesi gerekli", false], ["", " doğası gerekli", "%s doğası gerekli", false],
	["Kekkei genkai gerekli: ", "", "Kekkei genkai gerekli: %s", false], ["", " gözü gerekir", "%s gözü gerekir", false], ["Klan tekniği (", ")", "Klan tekniği (%s)", false],
	["", " Mangekyō'su gerekir", "%s Mangekyō'su gerekir", false], ["", " ele geçirilince öğrenilir", "%s ele geçirilince öğrenilir", false],
	["", " jinchūriki'si olmalısın", "%s jinchūriki'si olmalısın", false], ["Efsane Yolu: ", " ustası öğretir", "Efsane Yolu: %s ustası öğretir", false],
	["Göz tekniği (", ", sağ/sol göz yuvası)", "Göz tekniği (%s, sağ/sol göz yuvası)", false], ["", " gerekli", "%s gerekli", false]]
func reason_text(why: String) -> String:
	var L = LazyFx.g("Lang")
	var t: String = L.t(why)
	if t != why or not L.is_en():
		return t
	for pt in REASON_PAT:
		var a := String(pt[0])
		var b := String(pt[1])
		if why.begins_with(a) and why.ends_with(b) and why.length() > a.length() + b.length():
			var mid := why.substr(a.length(), why.length() - a.length() - b.length())
			return L.t(String(pt[2])) % (int(mid) if bool(pt[3]) else L.t(mid))
	return why


## Eğitmen seçenekleri: kinds = ["konoha", "jonin", "taijutsu", ...] -> Hud.dialog seçenekleri
func trainer_options(kinds: Array, max_n := 8, own := "") -> Array:
	var pr = p()
	var list = []
	for jid in Data.jutsu.keys():
		if jid.begins_with("_"):
			continue
		var j: Dictionary = Data.jutsu[jid]
		var lp = String(j.get("learn", ""))
		if not lp.begins_with("trainer:") or not lp.substr(8) in kinds or jid in pr["learned"]:
			continue
		if can_learn(jid) != "":
			continue
		list.append(jid)
	# köyün kendi teknikleri önce (ör. Kusagakure'nin Katon: Onidōrō'su: 8'lik listede temel tekniklerin arkasında kalıyordu)
	var ownk := "trainer:" + own
	list.sort_custom(func(a, b):
		var oa: bool = own != "" and String(Data.jutsu[a].get("learn", "")) == ownk
		var ob: bool = own != "" and String(Data.jutsu[b].get("learn", "")) == ownk
		if oa != ob:
			return oa
		return int(Data.jutsu[a].get("level", 1)) < int(Data.jutsu[b].get("level", 1)))
	var opts = []
	for jid in list.slice(0, max_n):
		var j: Dictionary = Data.jutsu[jid]
		var price = [150, 300, 600, 1200, 2200, 4000][clampi(int(j.get("tier", 2)), 0, 5)]
		if jid == "shousen":
			price = 200   # ilk tıbbi teknik: hastanenin kendi fiyatı (kademe fiyatı seviye 4'te 2200 Ryō ediyordu)
		opts.append({"label": "%s [%s] — %d Ryō" % [j["name"], j.get("canon_rank", "?"), price], "tip": j.get("desc", ""),
			"cb": func(): _buy_learn(jid, price)})
	return opts


## Köy eğitmeni: köyün element uzmanlığı + genel dallar (rütbeye göre)
func village_trainer_options(vid: String) -> Array:
	var kinds = [vid, "taijutsu", "genjutsu", "academy"]
	if int(p().get("rank", 0)) >= 2:
		kinds.append_array(["jonin", "fuin"])
	return trainer_options(kinds, 8, vid)


## Parşömenlerde yalnız temel beş element jutsusu satılır; klan, kekkei genkai, yol ve karakter imza teknikleri
## (kâğıt klonu, kurbağa yağı, kuzgun klonu, kum kolu, kılıç stilleri...) parşömenle değil kendi yollarıyla öğrenilir
const SCROLL_BASIC := ["katon", "suiton", "fuuton", "doton", "raiton"]
const SCROLL_BANNED := ["kusanagi_no_tsurugi_chidorigatana", "kumo_ryu_kaengiri", "nadeshiko_ryu_koha_reppuken", "mujin_meisai", "nezumi_kedama"]


static func scroll_sellable(jid: String) -> bool:
	var j: Dictionary = Data.jutsu.get(jid, {})
	var els: Array = j.get("elements", [])
	if j.is_empty() or els.is_empty() or jid in SCROLL_BANNED or String(j.get("clan", "")) != "":
		return false
	for el in els:
		if not el in SCROLL_BASIC:
			return false
	return true


## Parşömeni olmayan genel element teknikleri (yalnız köy eğitmeni öğretiyordu; dükkânda hiç çıkmıyordu: Katon'da 44 teknikten
## yalnız 4'ünün parşömeni vardı). Göz / sennin / bijū / sözleşme / yol / yasak teknikler buraya girmez, kendi yollarıyla öğrenilir.
const SCROLL_TRAINERS := ["konoha", "kiri", "suna", "iwa", "kumo"]
const SCROLL_EXTRA := ["suiton_taihodan", "suiton_mizu_arare"]   # köy dışı eğitmen tekniği ama parşömencide de satılır (Onidōrō 2026-12-02 Tenrō klan tekniği oldu: satılmaz)
func _ensure_scroll_items() -> void:
	var have = {}
	for iid in Data.items:
		if Data.items[iid] is Dictionary and not Data.items[iid].has("_auto") and Data.items[iid].get("kind", "") == "scroll":
			have[String(Data.items[iid].get("jutsu", ""))] = true
	for jid in Data.jutsu.keys():
		if jid.begins_with("_") or have.has(jid) or Data.items.has("scroll_" + jid) and not Data.items["scroll_" + jid].has("_auto"):
			continue
		var j: Dictionary = Data.jutsu[jid]
		var lp = String(j.get("learn", ""))
		if (lp == "scroll" or lp.begins_with("trainer:") and lp.substr(8) in SCROLL_TRAINERS or jid in SCROLL_EXTRA) and scroll_sellable(jid):
			Data.items["scroll_" + jid] = {"name": LazyFx.g("Lang").t("Parşömen: %s" % String(j["name"])), "kind": "scroll", "jutsu": jid, "_auto": true,
				"price": [200, 200, 400, 800, 1600, 3000][clampi(int(j.get("tier", 2)), 0, 5)], "desc": String(j.get("desc", ""))}


## Dükkânda gösterilecek jutsu parşömenleri: oyuncunun doğasına uygun, seviyesine yakın
func scroll_shop_items(max_n := 10, extra_lv := 0) -> Array:
	_ensure_scroll_items()
	var pr = p()
	var out = []
	for iid in Data.items.keys():
		var it: Dictionary = Data.items[iid]
		if it.get("kind", "") != "scroll":
			continue
		var jid = String(it.get("jutsu", ""))
		var j: Dictionary = Data.jutsu.get(jid, {})
		if not scroll_sellable(jid) or jid in pr["learned"] or int(j.get("level", 1)) > int(pr["level"]) + 4 + extra_lv:
			continue
		# eğitmen tekniği: eğitmenin uyguladığı rütbe ve kanon şartı parşömende de geçerli
		if String(j.get("learn", "")).begins_with("trainer:") and (LazyFx.g("Gear").eff_rank(pr) < int(j.get("rank", 0)) or LegendPaths.canon_req(jid) != ""):
			continue
		var natured = true
		for el in j.get("elements", []):
			if not has_nature(el):
				natured = false
		if natured:
			out.append(iid)
	out.sort_custom(func(a, b): return int(Data.jutsu[Data.items[a]["jutsu"]].get("level", 1)) > int(Data.jutsu[Data.items[b]["jutsu"]].get("level", 1)))
	return out.slice(0, max_n)


func add_ryo(amount: int) -> void:
	if amount > 0:
		amount = int(amount * (1.0 + LazyFx.g("Stats").skill(p(), "ryo")))
	p()["ryo"] = int(p()["ryo"]) + amount
	if amount > 0:
		Hud.float_text("+%d Ryō" % amount, Color(1, 0.85, 0.4))
		Sfx.play("coin")
	elif amount < 0:
		Hud.float_text("%d Ryō" % amount, Color(1, 0.45, 0.4))   # her harcama/kayıp görünür (para "kendi kendine" azalıyor sanılıyordu)


## Mangekyō tarzı dışında kalan (ya da göz yuvasında zaten olan) öğrenilmiş teknikleri kaldır: önceden her Mangekyō
## tekniği açılıyordu. Göz değişince yeni tarzın teknikleri clan_unlocks ile açılır.
func _prune_ms(pr: Dictionary) -> void:
	var rm = []
	for jid in pr.get("learned", []):
		if Eyes.ms_tracked(jid) and not Eyes.ms_allowed(pr, jid):
			rm.append(jid)
	for jid in rm:
		pr["learned"].erase(jid)
		var slots: Array = pr["slots"]
		for i in slots.size():
			if slots[i] == jid:
				slots[i] = ""


func learn(jid: String, announce := true) -> bool:
	var pr = p()
	if jid in pr["learned"]:
		return false
	var eb = element_block(jid)
	if eb != "":
		if announce:
			Hud.msg(eb, Color(1, 0.6, 0.4))
		return false
	pr["learned"].append(jid)
	var slots: Array = pr["slots"]
	var is_mode: bool = LazyFx.g("Modes").is_mode_jutsu(jid)
	for i in slots.size():
		if is_mode:
			if String(pr.get("mode_sel", "")) == "":
				pr["mode_sel"] = jid
			break   # mod yuvaya takılmaz: Tab > Modlar, B ile açılır
		if slots[i] == "" or slots[i] == null:
			slots[i] = jid
			break
	if announce and is_mode:
		Hud.banner("YENİ MOD", "%s  —  Tab > Modlar, [B] ile aç" % Data.jutsu[jid]["name"], Color(1.0, 0.8, 0.4))
		Sfx.play("levelup", null, 0.8)
	elif announce:
		Hud.banner("YENİ JUTSU", Data.jutsu[jid]["name"], Color(0.5, 0.85, 1.0))
		Sfx.play("levelup", null, 0.8)
	Game.save_game()
	return true


## Eski kayıt: rütbe alındığı halde rütbe kıyafeti hiç verilmemiş (set yuvasına geçişten önce terfi edenler) — bir kez verilir
## Klanın başlangıç silahı (eski kayıtlara bir kez): Shiranui = Senbon İğneleri (silah yuvası; yeni oyunda Gear.ensure verir)
func clan_starter_kit(pr: Dictionary) -> void:
	if pr.is_empty():
		return
	if not pr.has("flags"):
		pr["flags"] = {}
	# Hatake yadigârı (eski kayıtlara bir kez): Hakkō Chakura Tō
	if not pr["flags"].get("hatake_kit", false):
		pr["flags"]["hatake_kit"] = true
		if String(pr.get("clan", "")) == "hatake" and not "hakko_chakura_to" in LazyFx.g("Gear").owned_ids(pr):
			LazyFx.g("Gear").grant(pr, "hakko_chakura_to", "sag" if LazyFx.g("Gear").equipped(pr, "sag").is_empty() else "")
			LazyFx.g("Gear").apply_look(pr)
			Hud.msg("Aile yadigârı: Hakkō Chakura Tō (babandan kalan tantō)  [Tab > Ekipman]", Color(0.85, 0.9, 1.0), 6.0)
	if not pr["flags"].get("senju_kolye", false):   # Senju yadigârı (kanon: Hashirama'dan torunlarına); parayla satılmaz
		pr["flags"]["senju_kolye"] = true
		if str(pr.get("clan", "")) == "senju" and not "shodai_kubikazari" in LazyFx.g("Gear").owned_ids(pr):
			LazyFx.g("Gear").grant(pr, "shodai_kubikazari")
			Hud.msg("Aile yadigârı: İlk Hokage'nin kolyesi  [Tab > Ekipman]", Color(0.7, 0.95, 0.9), 6.0)
	if String(pr.get("clan", "")) == "shiranui" and not pr.get("flags", {}).get("shiranui_kasa", false):
		# eski kayıtlardaki Shiranui'ye de senbon şemsiyesi (Amagasa) verilir: senbonla ikisinden birini seçer
		if not pr.has("flags"):
			pr["flags"] = {}
		pr["flags"]["shiranui_kasa"] = true
		if not "amagasa" in LazyFx.g("Gear").owned_ids(pr):
			LazyFx.g("Gear").grant(pr, "amagasa")
			Hud.msg("Aile silahı: Amagasa (senbon şemsiyesi) çantanda — senbon ya da şemsiye, istediğini kuşan  [Tab > Ekipman]", Color(0.7, 0.95, 0.9), 7.0)
	if pr.get("flags", {}).get("clan_kit", false):
		return
	if not pr.has("flags"):
		pr["flags"] = {}
	pr["flags"]["clan_kit"] = true
	if String(pr.get("clan", "")) == "shiranui" and not "senbon" in LazyFx.g("Gear").owned_ids(pr):
		LazyFx.g("Gear").grant(pr, "senbon", "sag" if LazyFx.g("Gear").equipped(pr, "sag").is_empty() else "")
		LazyFx.g("Gear").apply_look(pr)


func ensure_rank_outfit() -> void:
	var pr = p()
	if pr.is_empty() or not pr.has("flags"):
		return
	var rk = int(pr.get("rank", 0))
	# eski kayıt: küçük köy ninjasına verilmiş Konoha chūnin / jōnin takımı -> köyün kendi üniforması (giyiliyse onunla değişir)
	if rk >= 2 and home() != "konoha" and not pr["flags"].has("rank_outfit_minor_fix"):
		pr["flags"]["rank_outfit_minor_fix"] = true
		var G = LazyFx.g("Gear")
		var own: String = _uniform_or("set_chunin")
		if G.item("set_%s_chunin" % home()).is_empty() and ("set_chunin" in G.owned_ids(pr) or "set_jonin" in G.owned_ids(pr)):
			var cur: String = String(G.equipped(pr, "set").get("id", ""))
			var jon: bool = rk >= 3 and not G.item("set_%s_jonin" % home()).is_empty()
			if not own in G.owned_ids(pr) or cur in ["set_chunin", "set_jonin"]:
				G.grant(pr, ("set_%s_jonin" % home()) if jon else own, "set" if cur in ["set_chunin", "set_jonin"] else "")
				if Game.player and is_instance_valid(Game.player):
					Game.player.rebuild_model()
	# eski kayıt: Konoha tasarımlı genel ANBU takımı verilmiş başka köy ANBU'su -> köyünün kendi ANBU takımı (giyiliyse değişir)
	if rk >= 4 and not pr["flags"].has("anbu_village_fix"):
		pr["flags"]["anbu_village_fix"] = true
		var G2 = LazyFx.g("Gear")
		var aset: String = G2.anbu_set_of(home())
		if aset != "set_anbu" and "set_anbu" in G2.owned_ids(pr) and not aset in G2.owned_ids(pr):
			var wearing: bool = String(G2.equipped(pr, "set").get("id", "")) == "set_anbu"
			G2.grant(pr, aset, "set" if wearing else "")
			if wearing and Game.player and is_instance_valid(Game.player):
				Game.player.rebuild_model()
	if rk < 2 or rk > 4 or pr["flags"].has("rank_outfit_%d" % rk):
		return
	match rk:
		2:
			_rank_set("set_%s_chunin" % home(), _uniform_or("set_chunin"))
		3:
			_rank_set("set_%s_jonin" % home(), _uniform_or("set_jonin"))
		4:
			_rank_set(LazyFx.g("Gear").anbu_set_of(home()), "set_anbu")


## Köye özel rütbe seti yoksa: Konoha genel seti alır, küçük köy kendi üniformasını (Kusa ninjasına Konoha chūnin takımı veriliyordu),
## köysüz kişi yalın ninja takımını
func _uniform_or(konoha_set: String) -> String:
	var h: String = home()
	if h == "konoha":
		return konoha_set
	return String(Outfits.MINOR_UNIFORM.get(h, "set_shinobi"))


## Rütbe kıyafeti: köye özel set yoksa genel set; set yuvasına kuşanır ve karakter hemen yeniden giydirilir
func _rank_set(id: String, fallback: String) -> void:
	var pr = p()
	if LazyFx.g("Gear").item(id).is_empty():
		id = fallback
	LazyFx.g("Gear").grant(pr, id, "set")
	pr["flags"]["rank_outfit_%d" % int(pr["rank"])] = true
	Hud.msg("Yeni kıyafet: %s  [Tab > Ekipman]" % LazyFx.g("Gear").item(id).get("name", id), Color(0.6, 0.9, 1.0))
	if Game.player and is_instance_valid(Game.player):
		Game.player.rebuild_model()


func promote(rank: int) -> void:
	var pr = p()
	pr["rank"] = rank
	var look: Dictionary = pr["look"]
	LazyFx.g("Gear").ensure(pr)
	var hi = home_info()
	match rank:
		1:
			LazyFx.g("Gear").grant(pr, "alin_koruyucu", "kafa", hi["band"])
			Hud.msg("Yeni ekipman: Alın Koruyucu  [Tab > Ekipman]", Color(0.6, 0.9, 1.0))
		2:
			LazyFx.g("GeninSquad").disband()
			# kıyafetler set yuvasında (eski "zirh" yuvası kalktı: yelek verilip görünmüyordu) — köyün Chūnin seti giydirilir
			_rank_set("set_%s_chunin" % home(), _uniform_or("set_chunin"))
		3:
			_rank_set("set_%s_jonin" % home(), _uniform_or("set_jonin"))
			PupilSquad.form.call_deferred(true)   # jōnin hoca: köy sana üç genin verir
		4:
			_rank_set(LazyFx.g("Gear").anbu_set_of(home()), "set_anbu")
		5:
			Hud.msg("Kage adaylığın resmen ilan edildi.", Color(1, 0.85, 0.5))
		6:
			pass  # Kage.inaugurate cübbe ve şapkayı verir
	# chūnin olan herkes Kage Bunshin bilir (2026-12-10 Discord oyuncusu: "chūnin'de ver, kanonda o seviyede çoğu kişi yapabiliyor";
	# eski Yasak Parşömen görevi kalkınca tekniği öğrenmenin yolu kalmamıştı)
	if rank >= 2 and not "bunshin" in pr["learned"]:
		if learn("bunshin", false):
			Hud.msg(LazyFx.g("Lang").t("Chūnin olarak Kage Bunshin no Jutsu'yu öğrendin."), Color(0.6, 0.9, 1.0))
	LazyFx.g("Gear").apply_look(pr)
	Hud.banner(Data.RANKS[rank].to_upper(), "Rütbe atladın!", Color(1, 0.6, 0.25))
	Sfx.play("levelup", null, 0.7)
	if Game.player:
		Game.player.rebuild_model()
	Game.save_game()


# ------------------------------------------------------------------ olay kancaları
func on_enemy_killed(e: Node) -> void:
	add_xp(kill_xp(e))
	if not e.has_meta("loot"):
		add_ryo(int(e.ryo))   # cesedi aranabilen düşmanın parası cesette (F: üstünü ara)
	p()["stats"]["kills"] = int(p()["stats"].get("kills", 0)) + 1
	Missions.on_kill(e)
	Orgs.on_enemy_killed(e)
	LazyFx.g("Friends").on_kill()
	LazyFx.g("Journal").on_enemy_killed(e)
	TailedBeasts.on_kill(e)


## Öldürme XP'si: düşmanın seviyesiyle büyür ama oyuncunun seviyesine göre sınırlıdır.
## (eskiden boss/Bingo XP'si hem seviye×30 hem de seviye çarpanıyla iki kez büyüyordu: tek kaçak = birkaç seviye)
func kill_xp(e: Node) -> int:
	var plv = int(p().get("level", 1))
	var elv = int(e.get("level")) if e.get("level") != null else 1
	var eff = mini(elv, plv + 4)   # çok üst seviye düşman da oyuncudan en fazla 4 seviye üstüymüş gibi sayılır
	var diff = clampf(1.0 + (elv - plv) * 0.05, 0.25, 1.4)   # zayıf düşmanlar az, güçlüler biraz fazla
	var xp = float(e.xp) * (1.0 + eff / 10.0) * diff
	var big = e.has_meta("bingo_id") or e.has_meta("boss_q") or e is Boss
	var cap = Data.xp_for_level(plv) * (0.6 if big else 0.18)   # tek öldürme: sıradan ≤ seviyenin %18'i, boss ≤ %60'ı
	return int(minf(xp, cap))


## Rinnegan uyanışı: iki gözde Ebedi Mangekyō ve Sv.70 → bir kez "Altı Yolun Mirası" görevi önerilir
var _rinne_t := 10.0


func _check_rinnegan_path(dt: float) -> void:
	_rinne_t -= dt
	if _rinne_t > 0.0:
		return
	_rinne_t = 8.0
	var pr = p()
	var f: Dictionary = pr.get("flags", {})
	if true:   # kanon dışı kısayol kapatıldı: Rinnegan yalnız Ebedi Mangekyō + Senju hücresi + Güç 100 (Eyes, zamanla uyanır)
		return
	if f.get("rinne_offer", false) or int(pr.get("level", 1)) < 70 or not Missions.active().is_empty():
		return
	for slot in ["sag_goz", "sol_goz"]:
		if String(LazyFx.g("Gear").equipped(pr, slot).get("id", "")) != "goz_ems":
			return
	f["rinne_offer"] = true
	var tomb = Missions._spot("ame", 1800, 3200)
	var t2 = [tomb[0] + 40.0, tomb[1] + 20.0]
	Hud.dialog("Gözlerindeki Ses", "Ebedi Mangekyō'nun derinliklerinde bir halka belirdi... Altı Yol'un Bilgesi'nin mirası seni çağırıyor. Mezarını bul, bekçilerini yen ve altı mühür taşını uyandır: gözlerin bir sonraki aşamaya geçecek.", [
		{"label": "Mezarı ara (S-rank görev)", "cb": func():
			Missions.accept({"title": "Altı Yolun Mirası", "rank": "S", "village": home(), "hook": "Progress.rinnegan_done", "giver": "Gözlerindeki Ses",
				"brief": "Altı Yol'un Bilgesi'nin unutulmuş mezarını bul. Mirasını koruyan bekçileri yen, altı yolun mühür taşlarını uyandır.",
				"steps": [
					{"kind": "goto", "at": tomb, "r": 30.0, "name": "Altı Yol Mezarı", "text": "Yağmur Ülkesi'nin ötesindeki unutulmuş mezarı bul."},
					{"kind": "kill", "at": tomb, "enemy": "rogue", "n": 4, "camp": true,
						"boss": {"name": "Mezar Bekçisi Ōgen", "hp": 9000.0, "level": 80, "power": 3.6, "style": "fuin"}, "text": "Mirası koruyan bekçileri yen."},
					{"kind": "points", "at": t2, "n": 6, "spread": 18, "label": "[F] Yolun mühür taşını uyandır", "fx": "seal", "text": "Altı yolun mühür taşlarını uyandır (6)."},
				]})},
		{"label": "Şimdi değil", "cb": func(): f["rinne_offer"] = false}])


func rinnegan_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		p()["flags"]["rinne_offer"] = false
		return
	var pr = p()
	for slot in ["sag_goz", "sol_goz"]:
		var g = LazyFx.g("Gear").equipped(pr, slot)
		if not g.is_empty():
			pr["gear"].erase(g)
		LazyFx.g("Gear").grant(pr, "goz_rinnegan", slot, null, null, {"lvl": 3, "origin": "uyanis"})
	LazyFx.g("Gear").apply_look(pr)
	if Game.player:
		Game.player.rebuild_model()
		FX.aura(Game.player, Color(0.7, 0.6, 1.0), 2.0, Vector3(0, 0.9, 0), 3.0)
		FX.ring(Game.player.global_position + Vector3.UP, Color(0.8, 0.75, 1.0), 14.0, 0.8)
	Hud.banner("RINNEGAN UYANDI", "Altı Yol'un gözleri artık senin. Rinnegan teknikleri açıldı [Tab > Jutsu]", Color(0.75, 0.65, 1.0))
	Sfx.play("genjutsu", null, 0.6)
	Game.save_game()


func on_hit_landed(t: Node) -> void:
	Exams.on_hit(t)


func on_dummy_hit(_d: Node, _dmg: float) -> void:
	var pr = p()
	if _d.has_meta("drill"):
		LegendPaths.node().on_drill_hit(_d)   # yol antrenmanı vuruşu
	# antrenman kuklası: vuruş ustalığı 2 kat (normal isabet 0.02 + kukla 0.02; ~25 vuruşta 1 puan) (yumrukla taijutsu, silahla kenjutsu)
	var armed = String(LazyFx.g("Gear").weapon(pr).get("style", "fist")) != "fist" and bool(pr.get("weapon_drawn", false))
	LazyFx.g("Mastery").gain(pr, "kenjutsu" if armed else "taijutsu", 0.02)   # kukla: normal isabetin (0.02) üstüne -> toplam 2 kat
	if story() == 1:
		pr["flags"]["dummy_hits"] = int(pr["flags"].get("dummy_hits", 0)) + 1
		Hud.objective_progress("Kukla darbeleri: %d/25" % pr["flags"]["dummy_hits"])
	if pr["flags"].get("grad_exam", false):
		pass


func on_dummy_broken(_d: Node) -> void:
	var pr = p()
	# antrenman: düşük seviyede kukla devirmek biraz XP verir (Sv.10'dan sonra vermez)
	if int(pr.get("level", 1)) < 10:
		add_xp(25)
	if story() == 3:
		pr["flags"]["grad_broken"] = int(pr["flags"].get("grad_broken", 0)) + 1
		Hud.objective_progress("Devrilen kukla: %d/3" % pr["flags"]["grad_broken"])
	Missions.on_dummy_broken()
	Exams.on_dummy_broken(_d)


func on_technique_used(id: String) -> void:
	Exams.on_technique(id)
	ChuninExam.on_technique(id)
	if story() == 2 and id == "henge":
		p()["flags"]["henge_used"] = true
		Hud.objective_progress("Henge kullanıldı! Hocana dön.")


func on_player_died() -> void:
	if Game.player and is_instance_valid(Game.player):
		Game.player._death_sent = true   # aynı düşüş için ikinci kez işlenmesin (Player._physics_process yedek tetiği)
	if Cheats.on("god") and Game.player:   # hile: ölümsüzlük (can düşüren her yol buraya gelir)
		Game.player.hp = Game.player.max_hp
		return
	if Game.has_meta("arena"):   # arena deneme sürümü: ölüm yok, raunt biter
		Game.get_meta("arena").player_down()
		return
	# jinchūriki oyuncu Akatsuki avcılarına yenildi (2026-12-02 kullanıcı): ölmeden önce mağaraya sürüklenir, canavarı Gedō Mazō'ya
	# sökülür (çıkarma sahnesi: AkaExtract), sonra ölümün kendi akışı (bu fonksiyon yeniden; canavar gitmiş olur)
	var aka_ex: Array = LazyFx.g("AkaExtract").ready_id()
	if not aka_ex.is_empty():
		DeathScene.start(func(): LazyFx.g("AkaExtract").begin(String(aka_ex[0]), aka_ex[1], func():
				if Game.player:
					Game.player.hp = 0.0
				Progress.on_player_died()),
			func(): Hud.banner(LazyFx.g("Lang").t("KIZIL BULUTLAR"), LazyFx.g("Lang").t("Bilincin kayarken kızıl bulutlu pelerinler seni sürüklüyor..."), Color(0.85, 0.15, 0.18)))
		return
	# yakalanma kararı en başta: aşağıda av-ninjaları "ölü sanıp" siliniyor, sonra seni yenen kimse kalmıyordu
	var cap_vid: String = LazyFx.g("Capture").should_capture()
	LazyFx.g("PathJutsu").ura_shisho_trigger(Game.player)   # Danzō'nun ölüm mührü: çevredekileri de götürür
	LazyFx.g("Journal").on_player_defeated()   # seni yenen kişi rakibin olur; bir gün geri döner
	# sınavda ölen elenir: sınav o an biter (Chūnin her aşaması, takım sınavı)
	if not int(ChuninExam.stage) in [0, 9]:   # 9 = ev sahibi köye yolculuk (henüz sınav yok)
		ChuninExam._fail("Sınavda ağır yaralandın; gözetmenler seni alandan çıkardı. Sınav senin için bitti — bir sonraki dönem yeniden katılabilirsin.")
	elif Exams.cur == "bell":
		Exams._clear_nodes()
		Exams._bell_result(false, "dead")
	# ölüm = yenilgi (eskiden olay sürüyordu: dirilip aynı düşmana 4-5 kez dönülüyordu)
	if not Missions.active().is_empty():
		Missions.fail("Ağır yaralandın ve bayıldın. Görev senin için bitti.")
	Kage.lose_raid()
	LazyFx.g("WorldAssault").player_defeated()
	Orgs.on_player_defeated()
	var rogue = Orgs.is_rogue()
	var pr = p()
	var lost = int(int(pr["ryo"]) * 0.1)
	if lost > 0:
		add_ryo(-lost)
	if Interiors.inst and Interiors.inst.inside != "":
		Interiors.inst.abort()   # içeride (mağara/in) öldün: oda kapanır, kapıya atılmazsın; düşman inde seni bekler
	# Ironman: ölüm kalıcı. Yolu devralacak çocuğun varsa oyun onunla sürer; yoksa kayıt silinir, oyun biter.
	if bool(pr.get("ironman", false)):
		var old_name = String(pr.get("name", ""))
		if not Legacy.heir_pool().is_empty():
			Legacy.choose_heir(LazyFx.g("Lang").t("%s savaşta düştü.") % old_name, func(heir_id: String):
				var pass_on = func():
					var pos2 = _hospital_pos()
					_calm_after_death(pos2)
					Legacy.fallen(heir_id)
					Game.player.respawn(pos2)
					Hud.banner("YENİ NESİL", "%s — %s'in yolu sende yaşıyor" % [String(p()["name"]), old_name.split(" ")[-1]], Color(1.0, 0.85, 0.45))
				DeathScene.start(pass_on, func(): Hud.banner("ÖLDÜN", "%s savaşta düştü. Alın koruyucusu çocuğuna kalıyor..." % old_name, Color(0.9, 0.3, 0.3))))
		else:
			var slot_i = int(pr.get("slot", 1))
			var over = func():
				var mn = Game.get_tree().current_scene
				Game.profile = {}   # ana menüye dönüş kaydetmesin
				Game.delete_slot(slot_i)
				if mn != null and mn.has_method("to_main_menu"):
					mn.to_main_menu()
				Game.delete_slot(slot_i)
			DeathScene.start(over, func(): Hud.banner("OYUN BİTTİ", "%s öldü. Yolunu devralacak kimse yok; hikâyesi burada sona erdi." % old_name, Color(0.9, 0.3, 0.3)))
		return
	# kaçak, yasanın adamına yenildiyse ihtimalle yakalanır: zincir, müsadere, hapishaneye taşıma (Capture)
	if cap_vid != "":
		DeathScene.start(func(): LazyFx.g("Capture").begin(cap_vid), func(): Hud.banner(LazyFx.g("Lang").t("YENİLDİN"), LazyFx.g("Lang").t("Karanlığın içinde zincir sesleri duyuyorsun..."), Color(0.9, 0.3, 0.3)))
		return
	# ölüm ara sahnesi (sendeleme -> diz çökme -> yığılma -> karanlık); yeniden doğuş karanlıkta olur
	var wake = func():
		# kaçak köy hastanesinde doğamaz: sığınağında uyanır
		var pos = Missions.open_ground(Orgs.hideout_spawn(), 6.0) if Orgs.is_rogue() else _hospital_pos()
		_calm_after_death(pos)   # sen baygınken olur: uyandığında kimse başında değildir
		Game.player.respawn(pos)
		if lost > 0:   # uyanınca fark edersin
			Hud.msg("Bayılınca kesendeki paranın %%10'u kayboldu (%d Ryō)." % lost, Color(1, 0.6, 0.5), 8.0)
	# yazı ara sahnede ekran kararırken çıkar
	var title = func(): Hud.banner("YENİLDİN", "Sığınağında, ateşin başında uyanıyorsun..." if rogue else "Hastanede uyanıyorsun...", Color(0.9, 0.3, 0.3))
	DeathScene.start(wake, title)


## Ölüm bütün modları kapatır (2026-12-08 kullanıcı: "mod açıkken ölünce modla doğuyorsun hastanede"): pelerin / tam dönüşüm,
## canavar Chakra / Bağ / Baryon, teknikten açılan modlar (buff'ları düşünce kendi izleyicileri görünüşü siler), göz, kapılar, uçuş.
func _modes_off_after_death() -> void:
	var pl = Game.player
	if pl == null or not is_instance_valid(pl):
		return
	if pl.flight_source() != "":
		pl.stop_flight()
	LazyFx.g("BijuModes").stop()
	if pl.combat and pl.combat.modes:
		pl.combat.modes.close_all("")
		if pl.combat.modes.cloak != null:
			pl.combat.modes.cloak.set_meta("link", false)
	for b in LazyFx.g("Modes").BUFF_OF.values():
		Buffs.remove(String(b))


## Baygınken saatler geçer: seni kovalayanlar peşini bırakır, uyanacağın yerin başındaki düşmanlar çekip gider.
## Geçici gelenler dağılır, kalıcı olanlar evine (evi buradaysa uzağa) döner; aynı düşmanın içinde tekrar tekrar doğulmaz.
func _calm_after_death(pos: Vector3) -> void:
	_modes_off_after_death()
	if Game.world:
		Game.world.env.time_of_day = fposmod(Game.world.env.time_of_day + 0.25, 1.0)
	for f in get_tree().get_nodes_in_group("fighters"):
		if not f is Enemy or not is_instance_valid(f) or f.is_dead() or not Combat.hostile(Game.player, f):
			continue
		var d0: float = f.global_position.distance_to(pos)
		var hunting: bool = f.target == Game.player
		if not hunting and d0 >= 170.0:
			continue
		f.lose_target(240.0)
		f.state = "idle"
		if d0 >= 170.0:
			continue   # uzakta kaldı: yalnız peşini bırakır
		var h: Vector3 = f.home
		if not bool(f.arch.get("respawn", true)):
			f.queue_free()   # kalıcı değil: sen baygınken dağılıp gitti
			continue
		if h.distance_to(pos) < 170.0:
			var a = randf() * TAU
			h = Missions.open_ground(pos + Vector3(cos(a), 0.0, sin(a)) * randf_range(210.0, 260.0), 40.0)
			f.home = h
		f.velocity = Vector3.ZERO
		f.global_position = h + Vector3.UP * 0.2
	# yoldan geçen köy takımları da gider, bir süre yenisi gelmez
	var at = get_tree().current_scene.find_child("AmbientTeams", true, false)
	if at != null:
		at.clear_near(pos, 220.0)
	WorldDay.clear_near(pos, 220.0)


func _process(_dt: float) -> void:
	if Game.player == null or Game.profile.is_empty():
		return
	LazyFx.g("Journal").tick(_dt)
	LazyFx.g("ClanMech").tick(_dt)
	_weights_tick()
	_check_rinnegan_path(_dt)
	# ziyaret edilen köyler (hızlı seyahat); büyük beş köy baştan açık (eski kayıtlar dahil)
	for big in ["konoha", "suna", "kiri", "kumo", "iwa"]:
		if not big in p()["visited"]:
			p()["visited"].append(big)
	var m = Game.to_map(Game.player.global_position)
	for v in Game.world_info["villages"]:
		if not v["id"] in p()["visited"] and m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
			p()["visited"].append(v["id"])
			Hud.banner(v["name"], "Keşfedildi — haritadan hızlı seyahat açıldı", Color(0.8, 0.95, 1.0))
			LazyFx.g("Journal").add("%s'ye ilk kez ayak bastın." % v["name"], "travel")
			add_xp(60)


## Evdeki notta oyuncunun kendi seçtiği hedefler (kanon karakterin hayali değil)
func _note_line() -> String:
	var gs = LazyFx.g("Journal").goals()
	if gs.is_empty():
		return "Yolumu kendim çizeceğim."
	return "Hedeflerim: " + ", ".join(gs.map(func(g): return String(LazyFx.g("Journal").GOALS[g]["name"])))


func _check_story_levels() -> void:
	var lv = int(p()["level"])
	var rk = int(p()["rank"])
	if story() >= LazyFx.g("Journal").FREE and rk == 1 and lv == 30:
		Hud.msg("Chūnin Sınavı'na başvurabilirsin (Stadyum ya da %s Kulesi) — istersen." % home_info()["kage"], Color(1, 0.8, 0.4))
	if rk == 2 and lv >= 90 and int(p()["missions_done"].get("A", 0)) >= 4 and int(p()["missions_done"].get("B", 0)) >= 6:
		Hud.msg("Jōnin terfi değerlendirmesine başvurabilirsin (%s Kulesi)." % home_info()["kage"], Color(1, 0.8, 0.4))


# ------------------------------------------------------------------ etkileşimler [F]
func interact(it: Dictionary) -> void:
	var kind: String = it["kind"]
	var pr = p()
	match kind:
		"beast_seal", "beast_talk", "mind_exit", "jubi_revive":
			TailedBeasts.interact(it)
		"kamui_exit":
			preload("res://scripts/world/kamui_space.gd").node().leave_player()
		"aka_gate":
			WorldAkatsuki.gate(it)
		"hideout":
			WorldAkatsuki.old_hideout()
		"aka_panel":
			LazyFx.g("AkatsukiPanel").open()
		"confiscated_bag":
			LazyFx.g("Capture").take_bag()
		"evidence_store":
			LazyFx.g("Capture").take_evidence(it)
		"prison_sleep":
			LazyFx.g("Capture").sleep()
		"prison_guard":
			LazyFx.g("Capture").guard_talk()
		"prison_escape":
			LazyFx.g("Capture").escape_try()
		"prison_yard":
			LazyFx.g("Capture").yard_go()
		"hozuki_gate":
			_hozuki_gate()
		"hozuki_bookcase":
			_hozuki_bookcase(it)
		"hozuki_box":
			_hozuki_box()
		"gedo_summon":
			AkatsukiCave.summon(Interiors.inst)
		"aka_tag":
			AkatsukiCave.tear(it)
		"aka_leader":
			# üye mağarada: F panoyu açar (2026-11-30 kullanıcı: "Lidere seslen F diyor, basınca panel açılsın"); liderle konuşma panoda
			if WorldAkatsuki.player_in() and Interiors.inst != null and Interiors.inst.inside == "akatsuki_cave":
				LazyFx.g("AkatsukiPanel").open("lider" if WorldAkatsuki.player_leads() else "genel")
			else:
				WorldAkatsuki.leader_dialog()
		"petition":
			LazyFx.g("ClanIssues").audience(it)
		"clan_report":
			LazyFx.g("ClanPolitics").advisor_report(String(it.get("vid", home())))
		"anbu_report":
			LazyFx.g("ClanPolitics").anbu_talk(String(it.get("vid", home())))
		"council_door":
			LazyFx.g("ClanCouncil").enter_room(String(it.get("vid", home())))
		"org_table":
			LazyFx.g("OrgPanel").open()   # örgüt panosu (Akatsuki panosuyla aynı düzen; rehineler de burada)
		"event_talk":
			LazyFx.g("KageOffice").event_talk(int(it.get("eid", 0)))
		"squad_talk":
			LazyFx.g("KageOffice").squad_talk(int(it.get("i", -1)))
		"invest_site":
			LazyFx.g("KageInvest").site_talk(it)
		"orphan_shelter":
			LazyFx.g("OrphanPath").shelter_talk()
		"orphan_steal":
			LazyFx.g("OrphanPath").steal()
		"orphan_loot":
			LazyFx.g("OrphanPath").loot(it)
		"porg_build":
			LazyFx.g("PlayerOrg").build_here()
		"fushin":
			LazyFx.g("KageInvest").talk()
		"dept_talk":
			LazyFx.g("KageOffice").dept_talk(String(it.get("id", "")))
		"office_back":
			Interiors.inst.switch_room(String(Interiors.inst.door.get("room", "kage")), String(it.get("vid", home())))
		"envoy":
			LazyFx.g("KageSummit").envoy_menu()
		"kage_audience":
			LazyFx.g("KageSummit").audience(String(it.get("vid", "")))
		"summit_door":
			LazyFx.g("KageSummit").enter_room(String(it.get("vid", home())))
		"summit_seat":
			LazyFx.g("KageSummit").open_meeting(Interiors.inst.room)
		"council_seat":
			LazyFx.g("ClanCouncil").open_meeting(String(it.get("vid", home())), Interiors.inst.room)
		"academy":
			_academy()
		"mission_board":
			_mission_board(it)
		"graveyard":
			LazyFx.g("Graveyard").talk(it)
		"ramen":
			_ramen(it)
		"rogue_stew":
			_rogue_stew(it)
		"street_food":
			_street_food(it)
		"enter":
			if Interiors.inst:
				Interiors.inst.enter(it)
		"gamble":
			LazyFx.g("Gamble").sit(it)
		"exit":
			if Interiors.inst:
				Interiors.inst.exit()
		"cradle":
			HomeLife.on_cradle()
		"bed":
			if HomeLife.on_bed():
				return
			_sleep(0, "Futonuna uzanıp gözlerini kapattın... Sabah oldu. (Oyun kaydedildi)")
		"inn_sleep", "inn":
			Hud.dialog(it.get("title", "Han Sahibi"), LazyFx.g("Talk").keeper("inn"), [
				{"label": "Akşam yemeği ye (30 Ryō) — can + chakra", "cb": func(): _eat(30, "Pirinç, miso çorbası ve ızgara balık... Karnın doydu!", "Han Sahibi")},
				{"label": "Oda tut ve uyu (40 Ryō) — sabaha kadar, kaydet", "cb": func(): _sleep(40, "Han odasında rahat bir gece geçirdin. Sabah oldu! (Oyun kaydedildi)")},
			])
		"uzumaki_shrine":
			_uzumaki_shrine()
		"naka_tatami", "naka_up", "naka_tablet":
			LazyFx.g("UchihaLife").interact(kind)
		"shrine":
			if Eyes.clear_hatred():
				Hud.banner("HUZUR", "Dua ederken içindeki nefret çözüldü. Kaybını taşıyabilirsin artık.", Color(0.8, 0.85, 1.0))
			Buffs.add("shrine", 300.0, {"armor": 0.9, "melee": 1.05})
			Game.player.chakra = Game.player.max_chakra
			Game.save_game()
			Hud.dialog("Tapınak", "Ellerini birleştirip dua ettin. İçin huzurla doldu: 5 dakika boyunca güç +%5. Chakran yenilendi. (Oyun kaydedildi)", [])   # "Yeteneklerini sıfırla" kalktı (2026-12-14 Discord): yetenek ağacı yok, para alıp hiçbir şey yapmıyordu
		"trainer":
			var vid: String = it.get("village", home())
			var topts = trainer_options(it["kinds"]) if it.has("kinds") else village_trainer_options(vid)
			var ttxt = "Hangi tekniği öğrenmek istersin? Ryō karşılığında öğretirim." if not topts.is_empty() else "Şu an sana öğretebileceğim yeni bir teknik yok. Biraz daha güçlen, sonra gel."
			Hud.dialog(it.get("title", "Eğitmen"), ttxt, topts)
		"tailor":
			Hud.gear_shop("Terzi", LazyFx.g("Gear").shop_stock("c", String(it.get("village", home()))))
		"kg_site":
			LazyFx.g("KgPaths").interact_site(it)
		"path_mentor":
			LegendPaths.interact(it)
		"home_note":
			var lv = int(pr["level"])
			Hud.dialog("Notlar", "Kendi el yazınla: \"%s\"\nGüç %d • %s • %d Ryō\nGörevler: D%d C%d B%d A%d S%d" % [_note_line(), lv, Orgs.rank_title(), int(pr["ryo"]),
				pr["missions_done"]["D"], pr["missions_done"]["C"], pr["missions_done"]["B"], pr["missions_done"]["A"], pr["missions_done"]["S"]] + HomeLife.note_text() + LazyFx.g("KidLife").note_text(), [])
		"bbq":
			_eat(80, "Yakiniku! Can ve chakra doldu, 60sn boyunca +%20 güç.", "Garson")
			Buffs.add("bbq", 60.0, {"melee": 1.2})
		"hospital":
			Game.player.hp = Game.player.max_hp
			var opts = []
			if int(pr["level"]) >= 4 and not "shousen" in pr["learned"]:
				opts.append({"label": "Tıbbi ninjutsu öğren (200 Ryō)", "cb": func(): _buy_learn("shousen", 200)})
			opts.append_array(LazyFx.g("Limbs").hospital_options(String(it.get("vid", home()))))   # uzuv: kırık sarılır, protez / yenileme
			opts.append_array(trainer_options(["hospital"], 5))
			# kanon: köy hastanesi başkasının dōjutsusunu takmaz (klan gözü klanın malıdır; nakiller sahada ya da gizlice yapılır)
			var jar = not EyeSurgery.options("black").is_empty()
			Hud.dialog("Hastane", "Yaraların sarıldı. Tamamen iyileştin." + ("

Tıbbi ninja kavanozuna bakıp başını salladı: \"Başkasının gözünü burada takmayız — klan gözü klanın malıdır. Bunu bir daha göstermesen iyi olur.\"" if jar else ""), opts)
		"training":
			_training_ground()
		"swing":
			Game.player.sit(it["pos"])
		"lookout":
			Game.save_game()
			Hud.dialog(home_info()["lookout"], "Köy ayaklarının altında. Köyünü koruma iraden güçleniyor... (Oyun kaydedildi)", [])
		"rogue_broker":
			Orgs.broker_dialog()
		"rogue_hut":
			LazyFx.g("RogueHut").use()
		"rogue_board":
			if Missions.active().is_empty():
				Hud.show_mission_board(LazyFx.g("RogueJobs").BOARD)
			else:
				Hud.msg("Önce elindeki işi bitir.", Color(1, 0.85, 0.6))
		"rogue_tailor", "rogue_weapons", "rogue_scrolls", "rogue_summoner", "rogue_surgeon":
			Orgs.rogue_shop(kind)
		"plaque":   # yazıt / levha: köyün lore'unu anlatan yer (Taki Kahraman Suyu köşkü...)
			Hud.dialog(String(it.get("title", "")), String(it.get("text", "")), [])
		"memorial":
			Hud.dialog("Anıt Taşı", "Köy için canını veren shinobilerin isimleri burada yazılı. Bir an saygıyla eğiliyorsun.", [])
		"gate":
			var gopts = []
			if Orgs.is_rogue():
				Orgs.pardon_prompt()
			else:
				if _in_home(it) and int(pr["rank"]) >= 1 and int(pr["rank"]) < 6:
					gopts.append({"label": "Köyü terk et (kaçak ninja ol)", "cb": Orgs.defect_prompt})
				Hud.dialog("Kapı Nöbetçisi", LazyFx.g("Talk").keeper("gate"), gopts)
		"shop_weapons":
			Hud.dialog("Silah Dükkânı", LazyFx.g("Talk").keeper("weapon"), [
				{"label": "Ninja aletleri", "cb": func(): Hud.shop("Silah Dükkânı", ["kunai", "shuriken", "mushu_dokugiri", "kosho_mimikazari", "hiko_tsubasa", "yuki_ita", "toge_dama", "kemuri_fuda", "chusha_bari", "senbon", "tag", "makibishi", "smoke", "kemuri_senkodan", "okarina", "agiz_kozu", "aobiko", "inochi_kare", "hikaridama", "togarashi_dama", "doku", "gedokuyaku", "kibaku_dama", "hyodama", "raizutsu", "suzu", "boenkyo", "bakusaidama", "kibaku_fuda", "kosen", "sode_kunai", "nuno_maki", "fuin_fuda", "kekkai_fuda"])},
				{"label": "Silahlar — stok yarım saatte bir değişir", "cb": func(): Hud.gear_shop("Silahçı", LazyFx.g("Gear").shop_stock("w", String(it.get("village", home()))))},
				{"label": "Kıyafet setleri", "cb": func(): Hud.gear_shop("Terzi", LazyFx.g("Gear").shop_stock("c", String(it.get("village", home()))))},
			])
		"shop_weapons_old":
			Hud.shop("Silah Dükkânı", ["kunai", "shuriken", "tag", "smoke", "scroll_katon_housenka", "scroll_suiton_suijinheki", "scroll_fuuton_daitoppa", "scroll_doton_doryuheki"])
		"shop_items":
			Hud.shop("Eczane", ["salve", "zoketsugan", "smoke"])
		"shop_scrolls":
			var sc = scroll_shop_items(999)   # liste kayar: doğana uygun tüm parşömenler
			if sc.is_empty():
				Hud.dialog("Parşömenci", "Şu an doğana uygun yeni bir element parşömenim yok. Gücün arttıkça ya da yeni bir doğa uyandırdıkça tekrar gel.", [])
			else:
				Hud.shop("Parşömenci — Element Jutsuları", sc)
		"chunin_exam":
			ChuninExam.apply()
		"fod_tower":
			ChuninExam.enter_tower()
		"quest", "bounty_board":
			pass  # Missions.on_interact ele alır
		"teahouse":
			_eat(20, "Sıcak yeşil çay ve dango... Dinlendin, can ve chakra doldu.", "Çay Evi Sahibi")
		"onsen":
			Game.player.hp = Game.player.max_hp
			Game.player.chakra = Game.player.max_chakra
			Hud.dialog("Kaplıca", "Sıcak su tüm yorgunluğunu aldı. Tamamen iyileştin.", [])
		"sage":
			_sage_falls()
		"contract_realm":
			LazyFx.g("Contracts").realm_interact(it)
		"contract_keeper":
			LazyFx.g("Contracts").keeper_interact(it)
		"valley":
			_valley_meditate()
		"anbu":
			Exams.anbu_offer()
		_:
			Hud.dialog(it.get("label", "").replace("[F] ", ""), "Burada şimdilik yapacak bir şey yok.", [])
	Missions.on_interact(it)


func _in_home(it: Dictionary) -> bool:
	var v = Game.village(home())
	return Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * 1.6


func _hospital_pos() -> Vector3:
	var v = Game.village(home())
	# hastane kapısının önü (hastane iç mekânlı: eski "hospital" etkileşimi yok, rastgele noktaya düşülüyordu)
	if home() == "konoha":
		# Konoha önbellekten (pişirilmiş) yüklenince kurulum kodu çalışmaz: kapı konumu köy merkezinden hesaplanır
		# (build_konoha: hastane yerel x 545, n 230; kapının önü n - 33)
		var q = Game.from_map(Vector2(float(v["x"]) + 545.0, float(v["y"]) + 230.0 - 33.0))
		q.y = Game.ground_height(q.x, q.z) + 0.5
		return q
	if LazyFx.g("BuildVillageStory").STYLE.has(home()):
		var hp: Vector2 = LazyFx.g("BuildVillageStory")._sites(v)["hospital"]
		var q = Game.from_map(hp) + Vector3(0, 0, 11.0)   # kapı yerel -z'de (dünya +z), 11 m önü
		q.y = Game.ground_height(q.x, q.z) + 0.5
		return q
	var c = Vector2(v["x"], v["y"])
	var best = {}
	var bd = float(v["r"]) * 1.6
	for it in Interact.items:
		if it["kind"] == "hospital":
			var d = Game.to_map(it["pos"]).distance_to(c)
			if d < bd:
				bd = d; best = it
	if not best.is_empty():
		return best["pos"] + Vector3(0, 0.5, 4)
	if home() == "konoha":
		return Game.from_map(Vector2(v["x"] + 140, v["y"] + 60))
	return home_spawn()


## Tezgâhtaki en yakın tabureye oturt (ramen)
func _sit_at(seats: Array, face := 0.0) -> void:
	var pl = Game.player
	if seats.is_empty() or pl == null:
		return
	# boş tabure: üstünde oturan müşteri varsa atla (iki kişi aynı tabureye oturuyordu)
	var free = seats.filter(func(q):
		for v in pl.get_tree().get_nodes_in_group("talkers"):
			if is_instance_valid(v) and Vector2(v.global_position.x - q.x, v.global_position.z - q.z).length() < 0.7:
				return false
		return true)
	if free.is_empty():
		free = seats
	var best: Vector3 = free[0]
	for q in free:
		if q.distance_to(pl.global_position) < best.distance_to(pl.global_position):
			best = q
	pl.global_position = best
	pl.velocity = Vector3.ZERO
	pl.reset_physics_interpolation()
	pl.facing = face
	pl.model.rotation.y = face
	pl.model.play("sit", 0.2)
	pl.input_locked = 3.5


## Uyu: sabaha atla, iyileş, kaydet (ekran kararır)
func _sleep(price: int, text: String) -> void:
	if price > 0 and int(p()["ryo"]) < price:
		Hud.dialog("Han Sahibi", "Bir gece %d Ryō, kusura bakma." % price, [])
		return
	if price > 0:
		add_ryo(-price)
	var pl = Game.player
	if Interiors.inst:
		await Interiors.inst._fade(1.0, 0.6)
	if Game.world:
		Game.world.env.time_of_day = 0.27
	pl.hp = pl.max_hp
	pl.chakra = pl.max_chakra
	Game.save_game()
	if Interiors.inst:
		await get_tree().create_timer(0.6).timeout
		await Interiors.inst._fade(0.0, 0.8)
	Hud.dialog("Uyku", text, [])


## Kaçak sığınağının kazanı (2026-12-14: kaçağın da yemek yeri olsun): boş banka oturup kâseyle içilir
func _rogue_stew(it: Dictionary) -> void:
	if int(p()["ryo"]) < 20:
		Hud.dialog("Kazan", "Kazanın başındaki kaçak omuz silker: \"Burada da bedava yok. 20 Ryō.\"", [])
		return
	if Game.player.get_node_or_null("EatAnim"):
		return
	add_ryo(-20)
	Game.player.set_meta("eat_text", "Çorba içiyorsun... (%d sn)")
	_sit_at(it.get("seats", []), float(it.get("seat_face", 0.0)))
	var ea = LazyFx.g("EatAnim").start(Game.player, LazyFx.g("BuildKonoha").RAMEN_STOOL_H)
	await ea.done
	var pl = Game.player
	if not is_instance_valid(pl):
		return
	pl.remove_meta("eat_text")
	pl.hp = minf(pl.max_hp, pl.hp + pl.max_hp * 0.5)
	pl.chakra = minf(pl.max_chakra, pl.chakra + pl.max_chakra * 0.5)
	Aging.feed(0.03)
	LazyFx.g("ClanMech").on_eat()
	Hud.msg("Duman kokulu, tuzlu bir çorba... ama karnın doydu.", Color(1, 0.85, 0.6))


## Ramen: taburede oturup gerçekten yer (EatAnim: Itadakimasu, çubuklarla lokmalar, suyunu içme); yemek bitince doyar
func _ramen(it: Dictionary) -> void:
	if int(p()["ryo"]) < 50:
		Hud.dialog("Ramen Ustası", "Kusura bakma, 50 Ryō lazım.", [])
		return
	if Game.player.get_node_or_null("EatAnim"):
		return
	add_ryo(-50)
	_sit_at(it.get("seats", []), float(it.get("seat_face", 0.0)))
	var ea = LazyFx.g("EatAnim").start(Game.player, LazyFx.g("BuildKonoha").RAMEN_STOOL_H)
	await ea.done
	Game.player.hp = Game.player.max_hp
	Game.player.chakra = Game.player.max_chakra
	Aging.feed(0.05)
	LazyFx.g("ClanMech").on_eat()
	Hud.dialog("Ramen Ustası", LazyFx.g("Talk").keeper("ramen"), [])


## Sokak tezgâhı (2026-12-05): köyün kendi yemeği; satın alınca ayakta gerçekten yenir (StreetEat), bitince can + chakra %35 dolar
func _street_food(it: Dictionary) -> void:
	var SF = load("res://scripts/core/street_food.gd")
	var id := String(it.get("food", "onigiri"))
	var inf: Array = SF.info(id)
	var price := int(inf[2])
	Hud.dialog("Tezgâhçı", "%s — %s" % [inf[0], String(inf[1])], [
		{"label": "Al ve ye (%d Ryō) — can + chakra" % price, "cb": func(): _street_eat(id, price)},
	])


func _street_eat(id: String, price: int) -> void:
	if int(p()["ryo"]) < price:
		Hud.dialog("Tezgâhçı", "Kusura bakma, %d Ryō lazım." % price, [])
		return
	if Game.player.get_node_or_null("EatAnim"):
		return
	add_ryo(-price)
	var ea = load("res://scripts/actors/street_eat.gd").start_food(Game.player, id)
	await ea.done
	var pl = Game.player
	if not is_instance_valid(pl):
		return
	pl.hp = minf(pl.max_hp, pl.hp + pl.max_hp * 0.35)
	pl.chakra = minf(pl.max_chakra, pl.chakra + pl.max_chakra * 0.35)
	Aging.feed(0.02)
	LazyFx.g("ClanMech").on_eat()


func _eat(price: int, text: String, who: String) -> void:
	if int(p()["ryo"]) < price:
		Hud.dialog(who, "Kusura bakma, %d Ryō lazım." % price, [])
		return
	add_ryo(-price)
	Game.player.hp = Game.player.max_hp
	Game.player.chakra = Game.player.max_chakra
	Game.player.model.play("eat", 0.1, 1.0, true)
	LazyFx.g("ClanMech").on_eat()
	Hud.dialog(who, text, [])


func _buy_learn(jid: String, price: int) -> void:
	if int(p()["ryo"]) < price:
		Hud.msg("Yeterli Ryō yok.", Color(1, 0.5, 0.4))
		return
	add_ryo(-price)
	learn(jid)


func _academy() -> void:
	var s = story()
	var pr = p()
	var sensei = home_info()["s1"]
	var vn = String(Game.village(home()).get("name", "Konoha"))
	match s:
		0:
			Hud.dialog(sensei, "Hoş geldin %s! Bir ninja olmak için önce temeli sağlam atmalısın. Avludaki kuklalara 25 darbe vur [Sol tık], kombolarını çalış. Kawarimi [Q] ile kaçmayı da unutma!" % pr["name"], [])
			set_story(1)
		1:
			if int(pr["flags"].get("dummy_hits", 0)) >= 25:
				Hud.dialog(sensei, "Güzel taijutsu! Şimdi sana Akademi'nin üç temel tekniğinden birini öğreteceğim: Henge. Mühürler: Köpek - Domuz - Koç.", [])
				learn("henge")
				set_story(2)
			else:
				Hud.dialog(sensei, "Daha %d darbe kaldı. Tembellik yok!" % (25 - int(pr["flags"].get("dummy_hits", 0))), [])
		2:
			if pr["flags"].get("henge_used", false):
				Hud.dialog(sensei, "Mükemmel dönüşüm! Mezuniyet sınavına hazırsın: yazılı sınav, üç akademi tekniği ve hedef parkuru. Hazır olduğunda benimle konuş.", [])
				pr["flags"]["grad_broken"] = 0
				set_story(3)
			else:
				Hud.dialog(sensei, "Henge'yi [1] tuşuyla kullan ve bana göster.", [])
		3:
			Exams.academy_talk()
		_:
			var opts = []
			if int(pr["level"]) >= 3 and not "shunshin" in pr["learned"]:
				opts.append({"label": "Shunshin öğren (150 Ryō)", "cb": func(): _buy_learn("shunshin", 150)})
			if int(pr["level"]) >= 5 and not "narakumi" in pr["learned"]:
				opts.append({"label": "Genjutsu dersi: Narakumi (250 Ryō)", "cb": func():
					if not "genjutsu" in pr["skills"]:
						pr["skills"].append("genjutsu")
					_buy_learn("narakumi", 250)})
			# akademi dersleri (2026-12-12 Discord: "Akademide öğrenilir" yazan teknikler hiçbir yerden alınamıyordu, ör. Sennen Goroshi):
			# mezuniyetten sonra hoca öğretir; ücretsiz, Güç / doğa şartı tutanlar, bir seferde en çok altısı
			var _ac := 0
			for ajid in Data.jutsu.keys():
				if _ac >= 6:
					break
				var aj = Data.jutsu[ajid]
				if not (aj is Dictionary) or String(aj.get("learn", "")) != "academy" or ajid in pr["learned"] or can_learn(ajid) != "":
					continue
				_ac += 1
				var aid := String(ajid)
				opts.append({"label": Lang.t("Akademi dersi: %s") % String(aj.get("name", aid)), "tip": String(aj.get("desc", "")), "cb": func(): learn(aid)})
			opts.append_array(LazyFx.g("Friends")._teacher_opts())   # Chūnin+: akademide öğretmenlik (başla / ders ver / bırak)
			var line = Lang.t("Seninle gurur duyuyorum %s. Yolun açık olsun — hangi yolu seçersen seç, temeli unutma.") % pr["name"]   # önce çevir sonra ad: ad eklenmiş cümle çeviride eşleşmiyordu (yarım Türkçe kalıyordu)
			if int(pr.get("rank", 0)) < 2:
				line += " " + Lang.t("Chūnin olduğunda gel; burada ders verebilirsin.")
			Hud.dialog(sensei, line, opts)


## Yetenek ağacını sıfırlama (tapınak / antrenman alanı): puanlar geri verilir
func respec_option() -> Dictionary:
	var cost = int(Data.skills.get("respec_cost", 500)) * maxi(1, int(p()["level"]) / 10)
	return {"label": "Yeteneklerini sıfırla (%d Ryō)" % cost, "cb": func():
		var pr = p()
		if int(pr["ryo"]) < cost:
			Hud.msg("Yeterli Ryō yok.", Color(1, 0.5, 0.4))
			return
		add_ryo(-cost)
		var back = LazyFx.g("Stats").respec(pr)
		if Game.player:
			Game.player.apply_profile_stats()
		Hud.msg("Yetenekler sıfırlandı: %d puan geri döndü." % back, Color(0.7, 1, 0.7))}


var _wt_last := Vector3.INF
var _wt_dist := 0.0
## Bacak ağırlıkları: hız %25 düşer; yerde koşulan her 25 m dayanıklılık (+ az hız) ustalığı verir
func _weights_tick() -> void:
	var gs: Dictionary = LazyFx.g("Gear").equipped(p(), "set")
	if gs.is_empty() or not LazyFx.g("Gear").item(String(gs["id"])).get("agirlik", false):   # ağırlıklı tozluklu set (Gōken Shōzoku)
		_wt_last = Vector3.INF
		return
	var pl = Game.player
	if bool(p().get("omori_off", false)):   # Omori çıkarıldı: yavaşlatma ve antrenman yok, beden hafif
		_wt_last = Vector3.INF
		Buffs.add("omori_serbest", 0.5, {"speed": preload("res://scripts/combat/omori.gd").FREE_SPEED, "_name": "Omori Çıktı", "_desc": "ağırlıklar yerde: çok hızlısın"})
		return
	Buffs.add("agirlik", 0.5, {"speed": 0.75, "_name": "Bacak Ağırlıkları", "_desc": "yavaşsın; koştukça dayanıklılık artar"})
	var pos = pl.global_position
	if _wt_last != Vector3.INF and pl.grounded and pl.input_locked <= 0.0:
		var d = Vector2(pos.x - _wt_last.x, pos.z - _wt_last.z).length()
		if d < 3.0:   # ışınlanma / hızlı seyahat sayılmaz
			_wt_dist += d
	_wt_last = pos
	if _wt_dist >= 25.0:
		_wt_dist -= 25.0
		LazyFx.g("Mastery").gain(p(), "dayaniklilik", 0.18)
		LazyFx.g("Mastery").gain(p(), "hiz", 0.045)   # 0.015 idi (kullanıcı: hız çok yavaş)


func _training_ground() -> void:
	var pr = p()
	var s = story()
	if s == 3 and pr["flags"].get("academy_passed", false):
		Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), "Demek mezun oldun. Ben takımımı kendi sınavımla seçerim. Hazır mısın?", [{"label": "Takım sınavına başla", "cb": Exams.bell_start}, {"label": "Biraz sonra", "cb": func(): pass}])
		return
	# chakra kâğıdı testi: mezun olmuş ama doğasını bilmeyen herkes isteğe bağlı yapabilir
	if s >= LazyFx.g("Journal").FREE and not pr.get("element_known", false):
		var el: String = pr["elements"][0]
		var names = {"katon": "kâğıt yanıp kül oldu: ATEŞ (Katon)", "suiton": "kâğıt ıslandı: SU (Suiton)", "fuuton": "kâğıt ikiye bölündü: RÜZGAR (Fuuton)",
			"doton": "kâğıt ufalandı: TOPRAK (Doton)", "raiton": "kâğıt buruştu: YILDIRIM (Raiton)"}
		pr["element_known"] = true
		Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), "Chakra kâğıdına chakranı akıt... %s! İlk element tekniğini öğretiyorum." % names[el], [])
		var starter = {"katon": "katon_goukakyuu", "suiton": "suiton_suikoudan", "fuuton": "fuuton_shinkuu", "doton": "doton_doryuusou", "raiton": "raiton_nagashi"}[el]
		learn(starter)
		LazyFx.g("Journal").add("Chakra kâğıdı doğanı gösterdi: %s." % el.capitalize(), "milestone")
		return
	var opts = []
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 25 and "raiton" in pr["elements"] and not "raiton_chidori" in pr["learned"]:
		opts.append({"label": "Chidori eğitimi (800 Ryō)", "cb": func(): _buy_learn("raiton_chidori", 800)})
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 30 and "katon" in pr["elements"] and not "katon_karyuu" in pr["learned"]:
		opts.append({"label": "Karyuu Endan eğitimi (1200 Ryō)", "cb": func(): _buy_learn("katon_karyuu", 1200)})
	opts.append_array(village_trainer_options(home()))
	Hud.dialog("Antrenman Alanı 3", "Kuklalarla kombolarını çalışabilirsin. Chakra şarjı [C], blok [Sağ tık], Kawarimi [Q].", opts)


## Sonun Vadisi meditasyonu: Güç 35'te bir kez, iki heykelin arasında ikinci chakra doğası uyanır (oyuncu 2026-12-12: "meditasyon hiçbir şey yapmıyor").
## Öncesinde ve sonrasında oturup dinlenmek chakrayı doldurur.
func _valley_meditate() -> void:
	var pr = p()
	var pl = Game.player
	if pl == null:
		return
	var ready: bool = int(pr["level"]) >= 35 and not bool(pr.get("flags", {}).get("valley_awake", false)) and (pr["elements"] as Array).size() < 5
	pl.input_locked = maxf(pl.input_locked, 4.2)
	if pl.model:
		pl.model.play("sit", 0.3)
	Sfx.play("chakra", pl.global_position, 0.7)
	await get_tree().create_timer(4.0).timeout
	if not is_instance_valid(pl):
		return
	pl.chakra = pl.max_chakra
	if pl.model:
		pl.model.play("idle", 0.3)
	if not ready:
		var txt := "İki dev heykelin arasında nehir köpürüyor. Burada bir zamanlar büyük bir savaş olmuş... Suyun sesinde chakran duruldu ve doldu."
		if int(pr["level"]) < 35:
			txt += " (Güç 35'te gizli bir uyanış seni bekliyor)"
		Hud.dialog("Sonun Vadisi", txt, [])
		return
	var opts = []
	for e in ["katon", "suiton", "fuuton", "doton", "raiton"]:
		if e in pr["elements"]:
			continue
		opts.append({"label": String(LazyFx.g("Elements").NAMES.get(e, e.capitalize())), "cb": func():
			if not pr.has("flags"):
				pr["flags"] = {}
			pr["flags"]["valley_awake"] = true
			pr["elements"].append(e)
			var starter = {"katon": "katon_goukakyuu", "suiton": "suiton_suikoudan", "fuuton": "fuuton_shinkuu", "doton": "doton_doryuusou", "raiton": "raiton_nagashi"}[e]
			learn(starter)
			clan_unlocks(true)
			if Game.player:
				Game.player.apply_profile_stats()
			Hud.banner("YENİ CHAKRA DOĞASI", String(LazyFx.g("Elements").NAMES.get(e, e.capitalize())), Color(0.9, 0.75, 0.3))
			Sfx.play("levelup", null, 0.6)
			Game.save_game()})
	Hud.dialog("Sonun Vadisi", "İki heykelin gölgesinde chakran ikiye ayrılıp yeniden birleşti: içinde ikinci bir doğa kıpırdıyor. Hangisini uyandıracaksın?", opts)


func _sage_falls() -> void:
	var pr = p()
	var opts = []
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 25 and not "rasengan" in pr["learned"]:
		opts.append({"label": "Rasengan eğitimi (3 aşama)", "cb": func(): RasenganTraining.start()})
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 22 and not "kuchiyose" in pr["learned"]:
		opts.append({"label": "Kurbağa sözleşmesini imzala", "cb": func(): LazyFx.g("Contracts").sign("kurbağa")})
	if LazyFx.g("Gear").eff_rank(pr) >= 2 and int(pr["level"]) >= 40 and not "sage" in pr["skills"]:
		opts.append({"label": "Sennin eğitimi (doğa enerjisi meditasyonu)", "cb": func():
			if Game.player and Game.player.combat and Game.player.combat.modes:
				Game.player.combat.modes.start_sage_training("kurbağa")})
	Hud.dialog("Yaşlı Kurbağa Bilge", "Doğanın enerjisini dinle genç... Sabırlı olanlar burada güç bulur." if opts.is_empty() else "Hazırsın. Ne öğrenmek istersin?", opts)


func _mission_board(it: Dictionary) -> void:
	var pr = p()
	var s = story()
	if Orgs.is_rogue() and _in_home(it):
		Hud.dialog(home_info()["kage"] + " Kulesi", "Kaçak bir ninjaya bu köyde görev yok. Muhafızlar seni izliyor...", [])
		return
	if _in_home(it):
		var rk = int(pr["rank"])
		if rk >= 6:
			Hud.dialog(home_info()["kage"] + " Kulesi", "Masan seni bekliyor, %s." % home_info()["kage"], [
				{"label": "Kage masasına otur", "cb": func(): LazyFx.g("KageOffice").desk_sit()},
				{"label": "Görev panosuna bak", "cb": func(): Missions.open_board(it)}])
			return
		var opts = []
		if rk == 2 and int(pr["level"]) >= 90:
			opts.append({"label": "Jōnin terfi değerlendirmesi", "cb": func(): Exams.jonin_offer()})
		if rk >= 2 and int(pr["level"]) >= 70 and String(pr.get("specialty", "")) == "":
			opts.append({"label": "Tokubetsu Jōnin uzmanlığı seç", "cb": func(): Exams.specialty_offer()})
		if rk in [3, 4] and int(pr["level"]) >= 180:
			opts.append({"label": "%s adaylığı" % home_info()["kage"], "cb": func(): Kage.offer_candidacy()})
		if s >= LazyFx.g("Journal").FREE and int(pr["level"]) >= 30 and rk == 1:
			opts.append({"label": "Chūnin Sınavına başvur", "cb": func(): ChuninExam.apply()})
		if it.get("kage_office", false):
			opts.append_array(LazyFx.g("Friends")._kage_teach_opts())   # isteğe bağlı öğretmenlik / genin takımı
		if not opts.is_empty():
			opts.push_front({"label": "Görevleri göster" if it.has("giver") else "Görev panosu", "cb": func(): Missions.open_board(it)})
			if it.has("giver"):
				Hud.dialog(it["giver"], _kage_greet(it, true), opts)
			else:
				Hud.dialog(home_info()["kage"] + " Kulesi", "Ne için geldin?", opts)
			return
	# Kage ofisinde görevleri Kage'nin kendisi verir
	if it.has("giver"):
		Hud.dialog(it["giver"], _kage_greet(it, _in_home(it)), [
			{"label": "Görevleri göster", "cb": func(): Missions.open_board(it)},
			{"label": "Şimdilik bir şey yok", "cb": func(): pass}])
		return
	Missions.open_board(it)


## Kage'nin karşılaması: rütbeye ve köy aidiyetine göre
func _kage_greet(it: Dictionary, home_v: bool) -> String:
	var nm = String(p().get("name", "ninja"))
	if not home_v and int(p().get("rank", 0)) >= 6:
		return "Bir Kage'yi ofisimde ağırlamak onurdur, %s-dono. Köylerimiz arasındaki işler için masam her zaman açık." % nm
	if not home_v:
		var vn = String(Game.village(String(it.get("vid", ""))).get("name", "köyümüz"))
		return "%s'ye hoş geldin, yabancı ninja. Köyümüzün itibarını kazanmak istiyorsan, sana uygun işler var. Ama unutma: burada misafirsin." % vn
	var rk = int(p().get("rank", 0))
	var lines = []
	match rk:
		0, 1:
			lines = ["Ah, %s! Genç bir genin için her görev bir derstir — kayıp kedi bile." % nm,
				"Hevesini görüyorum %s. D-rank işler sıkıcı gelebilir ama köy onlarla ayakta durur." % nm,
				"Takımınla uyumun nasıl? Görevler sizi birbirinize bağlayacak, %s." % nm]
		2:
			lines = ["Chūnin %s. Artık sadece emir uygulamıyorsun; takımını da düşünmek zorundasın." % nm,
				"Sınırlarda hareketlilik var %s. Sana güvenebileceğim işler hazırladım." % nm]
		3, 4:
			lines = ["%s, köyün en güvendiğim ninjalarındansın. Zor bir dönemden geçiyoruz." % nm,
				"Masamdaki raporların yarısı senin adını taşıyor %s. Sıradaki görev daha da ağır." % nm]
		_:
			lines = ["%s, hoş geldin. Köyün geleceği senin gibilerin omzunda." % nm]
	return lines.pick_random()


## Uzumaki maske tapınağı (kanon: Shiki Fūjin bir Uzumaki mühür tekniği; Shinigami maskesi klanın maske iblisi odasında
## saklanır). Yalnız Uzumaki klanı ya da bir Kage tekniği burada öğrenebilir; güç şartı jutsunun seviyesi.
## AME SAVAŞ YETİMİ (2026-12-02 kullanıcı: "yağmur köyü için yetim çocuk oynayabilme"; kanon: Nagato — savaşta öldürülen anne babası,
## Rinnegan, Yahiko ve Konan'la büyür, Jiraiya'dan ders, Hanzō pususu, Akatsuki): iki göz doğuştan Rinnegan; aile savaşta ölmüş;
## WorldAkatsuki'nin yetim takımında Rinnegan'lı çocuk oyuncunun kendisi (lider oğlan + kız oyuncunun yakın arkadaşı, takımında).
func orphan_setup() -> void:
	var pr = p()
	pr["orphan_start"] = true
	var G = LazyFx.g("Gear")
	G.ensure(pr)
	for slot in ["sag_goz", "sol_goz"]:
		G.grant(pr, "goz_rinnegan", slot, null, null, {"lvl": 1, "origin": "dogustan", "xp": 0.0})
	G.apply_look(pr)
	clan_unlocks(false)
	LazyFx.g("Kin").ensure()
	for rel in ["baba", "anne", "kardeş"]:
		var id: String = LazyFx.g("Kin").id_of(rel)
		if id != "" and Friends.all().has(id):
			var f: Dictionary = Friends.all()[id]
			f["status"] = "öldü"
			f["party"] = false
			f["news"] = "Savaşta, Ame'nin sokaklarında öldü"
	LazyFx.g("Journal").add("Annem ve babam savaşta öldü. Gözlerimde mor halkalar var; insanlar bakmaktan korkuyor.", "milestone")
	LazyFx.g("OrphanPath").start()   # akademi yok: yetim yolu (barınak, hayatta kalma, gezgin sennin)


## Hōzuki-jō kapısı: kaleyi Kusagakure yönetir (Narutopedia). Tenrō klanı (kalenin efendileri: Mui, Mujō) ya da Kusa'nın Osa'sı
## efendinin dairesine çıkar; başkası buraya ancak zincirle (mahkûm) girer.
func hozuki_master_ok() -> bool:
	if Orgs.is_rogue():
		return false
	return String(p().get("clan", "")) == "tenro" or (Kage.is_kage() and home() == "kusa")


func _hozuki_gate() -> void:
	var L = LazyFx.g("Lang")
	if not hozuki_master_ok():
		Hud.msg(L.t("Hōzuki-jō'nun demir kapısı kapalı. Buraya ancak zincirle girilir."), Color(0.85, 0.7, 0.6), 5.0)
		return
	Hud.dialog(L.t("Hōzuki-jō"), L.t("Nöbetçiler seni tanıyıp başlarını eğiyor. Kale Kusagakure'nindir; efendinin dairesi kulenin tepesinde."), [
		{"label": L.t("Efendinin dairesine çık"), "cb": func():
			var H = load("res://scripts/world/hozuki_castle.gd")
			var gp: Vector3 = H.gate_pos()
			Interiors.inst.enter({"kind": "enter", "room": "hozuki_keep", "vid": "kusa", "pos": gp, "out": gp})},
		{"label": L.t("Vazgeç"), "cb": func(): pass}])


## Kitaplığın arkasındaki gizli merdiven (Blood Prison: kutu, efendinin odasındaki kitaplığın arkasından inilen yer altı laboratuvarında)
func _hozuki_bookcase(it: Dictionary) -> void:
	var I = Interiors.inst
	if I == null:
		return
	if bool(it.get("down", true)):
		Hud.msg(LazyFx.g("Lang").t("Kitaplık yana kayıyor: arkasında taş bir merdiven aşağı iniyor..."), Color(0.85, 0.75, 0.6), 4.0)
		I._teleport(I.L(40.0 - 5.5, 0.1, 2.6), 0.0)
	else:
		I._teleport(I.L(5.2, 0.05, 11.0), 180.0)


func _hozuki_box() -> void:
	var pr = p()
	var L = LazyFx.g("Lang")
	var jd: Dictionary = Data.jutsu.get("gokuraku_no_hako", {})
	var ttl: String = L.t("Gokuraku no Hako")
	if "gokuraku_no_hako" in pr["learned"]:
		Hud.dialog(ttl, L.t("Kutu mühürlü kaidesinde duruyor. Zincirleri seni tanıyor; onu çağırdığında Satori'nin eli yine uzanacak."), [])
		return
	if int(pr["level"]) < int(jd.get("level", 90)):
		Hud.dialog(ttl, L.t("Kutunun mühürleri seni itiyor. Onu açmaya yetecek güç sende yok. (Güç %d gerekli)") % int(jd.get("level", 90)), [])
		return
	Hud.dialog(ttl, L.t("Yüce Mutluluk Kutusu. Altı Yolun Bilgesi'nin zamanından kalma; eski Kusagakure onunla güçlüydü, onunla yıkıldı. Açmak için bir jinchūriki'nin ya da devasa bir chakranın gücü gerekir. İçindeki şey (Satori) her şeyi yutar."), [
		{"label": L.t("Kutunun mührünü kendi chakrana bağla"), "cb": func():
			learn("gokuraku_no_hako")
			Hud.banner("GOKURAKU NO HAKO", L.t("Kutunun zincirleri chakrana bağlandı. Artık onu çağırabilirsin."), Color(0.85, 0.55, 0.4))
			LazyFx.g("Journal").add("Hōzuki-jō'nun altında Yüce Mutluluk Kutusu'nu kendi chakrama bağladım.", "milestone")},
		{"label": L.t("Dokunma"), "cb": func(): pass}])


func _uzumaki_shrine() -> void:
	var pr = p()
	var jd: Dictionary = Data.jutsu.get("shiki_fujin", {})
	if "shiki_fujin" in pr["learned"]:
		Hud.dialog("Uzumaki Maske Tapınağı", "Duvarlardaki iblis maskeleri sessiz. Shinigami maskesinin boş çivisi, onunla yaptığın anlaşmayı hatırlatıyor.", [])
		return
	var ok_blood = String(pr.get("clan", "")) == "uzumaki" or Kage.is_kage()
	if not ok_blood:
		Hud.dialog("Uzumaki Maske Tapınağı", "Kapı Uzumaki mühürleriyle kapalı. Sarmal arma, kanı ya da bir Kage'nin yetkisi olmayanlara açılmıyor.", [])
		return
	if int(pr["level"]) < int(jd.get("level", 28)):
		Hud.dialog("Uzumaki Maske Tapınağı", "Mühürler açıldı ama maskelerin önündeki chakra seni geri itiyor. (Güç %d gerekli)" % int(jd.get("level", 28)), [])
		return
	Hud.dialog("Uzumaki Maske Tapınağı", "Loş odada duvar boyu iblis maskeleri asılı. En ortadaki — boynuzlu, ağzında bıçak tutan — Ölüm Tanrısı'nın maskesi. Onu takan, Shinigami ile ruhu üzerine anlaşma yapar.", [
		{"label": "Shinigami maskesini tak", "cb": func():
			if Game.player:
				var pl = Game.player
				var sg = LazyFx.g("Shinigami").spawn(pl.get_tree().current_scene, pl.global_position - pl.face_dir() * 1.4, atan2(-pl.face_dir().x, -pl.face_dir().z))
				sg.fade(0.6, 0.8)
				pl.get_tree().create_timer(3.0).timeout.connect(func():
					if is_instance_valid(sg):
						sg.fade(0.0, 0.6)
						pl.get_tree().create_timer(0.7).timeout.connect(func(): if is_instance_valid(sg): sg.queue_free()))
			learn("shiki_fujin")
			Hud.banner("SHİKİ FŪJİN", "Ölüm Tanrısı arkanda belirdi. Bedeli biliyorsun: kullandığın gün ruhun da yutulacak.", Color(0.7, 0.6, 0.85))
			LazyFx.g("Journal").add("Uzumaki tapınağında Shinigami maskesini taktım: Shiki Fūjin.", "milestone")},
		{"label": "Dokunma", "cb": func(): pass}])
