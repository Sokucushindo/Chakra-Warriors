class_name Enemy
extends Fighter
const WeaponStance = preload("res://scripts/combat/weapon_stance.gd")   # silah duruşları (Hafif / Orta / Ağır)
## Düşman ninja yapay zekâsı.

## Aynı anda saldıran düşman sayısı HEDEF BAŞINA sayılır. Eskiden tek bir dünya sayacıydı: başka yerde dövüşen üç kişi
## (antrenman sahası, yol kavgası) sırayı doldurunca senin dibindeki düşman vurmadan etrafında dönüyordu.
static var _tok := {}
var _tok_key := 0
static var swings = 0         # toplam savuruş (dövüş temposu ölçümü)

var arch = {}
var home = Vector3.ZERO
var target: Node3D = null
var think_t = 0.0
var attack_cd = 1.0
var jcd := {}      # jutsu -> hazır olacağı an (sn)
var _jdmg := {}     # jutsu -> son kullanımda verdiği hasar (hasara göre bekleme)
var _jcast_t := {}


## Hasara göre bekleme (oyuncudakiyle aynı kural): jutsusu ne kadar vurduysa o kadar geç tekrar atar
func note_jutsu_dmg(jid: String, dmg: float) -> void:
	if not _jcast_t.has(jid):
		return
	var t0 = float(_jcast_t[jid])
	if Game.now() - t0 > 8.0:
		return
	_jdmg[jid] = float(_jdmg.get(jid, 0.0)) + dmg
	jcd[jid] = maxf(float(jcd.get(jid, 0.0)), t0 + Combat.dmg_cd(float(_jdmg[jid]), power))
var chg_cd := 0.0    # chakra toplama arası
var _chg_aura: Node3D = null
var _jhold := 0.0   # jutsu hazırken yumruğa girmeden beklediği süre
var jgap := 0.0    # iki jutsu arası en kısa ara
## Chakra (AI eşitliği): oyuncuyla aynı kural — her jutsu chakra harcar (oyuncunun jutsu_cost formülü, seviyeyle),
## saniyede 1.5 taban yenilenir; yetmezse jutsu yok, kunai/yakın dövüş. Eskiden düşmanın chakrası yoktu: 3-4 sn'de bir jutsu yağdırıyordu.
var chakra := 80.0
var max_chakra := 80.0
var stamina := 100.0      # taijutsu bedeli (oyuncuyla aynı: Stats.tai_stamina_cost, aynı dolum)
var _stam_rest := 9.0
var ranged_cd = 3.0
var sub_cd = 0.0
const SM = preload("res://scripts/combat/storm_moves.gd")   # arena kuralları: kombo dalları (oyuncuyla aynı hareketler)
var e_style := ""   # dalın tarzı (oyuncuyla aynı: tarzın kendi dal hareketleri)
var e_armed := false   # dal silahla oynanıyor
var _dg_n := 0
var e_branch := ""     # kombo dalı: "" düz, "up", "air", "down"
var e_bstep := 0
var _br_n := 0
var sub_inv := 0.0    # Kawarimi sonrası kısa dokunulmazlık (oyuncudaki 0.5 sn ile aynı)
var sub_bars := 4.0   # Kawarimi hakkı: oyuncuyla aynı (4 hak, 6 sn'de bir dolar)
var combo_left = 0
var has_token = false
var blind_t = 0.0
var guarding = false
var wstance := "orta"   # silah duruşu (WeaponStance; oyuncuyla aynı tablo): kişiliğine göre, rakip blok yaparsa Ağır, rakip zayıfsa Hafif
var _ws_t := 0.0
var guard_cd = 0.0     # blok bittikten sonra tekrar bloklayana kadar
var guard_hits = 0     # bu blokta tutulan darbe; 3'te savunma kırılır
var guard_bar := 4.0   # blok gücü (arena kuralları): tutulan darbeler eksiltir, bitince savunma kırılır; bloklamazken dolar


func _guard_max() -> float:
	return 3.0 + round(skill * 3.0)
var level = 1
var xp = 20
var ryo = 15
var display_name = ""
## Konuşulabilen savaşçı (Kage korumaları): Hud._near_talker "Konuş: <ad>" yazar, F ile on_talk çağrılır
var display: String:
	get:
		return String(display_name)


func talk() -> void:
	if has_meta("on_talk"):
		(get_meta("on_talk") as Callable).call(self)
var nameplate: Label3D
var hp_bar: MeshInstance3D   # başın üstünde can barı (savaşta / hasar alınca); tüm düşmanlarda
var _hp_lag := 1.0
var _bar_t := 0.0
var wander_to = Vector3.ZERO
## Dövüş ustalığı 0..1 (stat değil, davranış): kaçınma, blok/karşılık, kawarimi, kombo uzunluğu, sıra bekleme.
## arch["skill"] verilmezse güçten türetilir: haydut ~0.1, chūnin ~0.4, jōnin ~0.6, S-rank/boss ~0.9
var skill := 0.2
var dodge_cd := 0.0
var _dg_chain := 0       # art arda kaçış (oyuncuyla aynı kural)
var _dg_last := -9.0
var _dg_k := 1.0
var _dg_inv := 0.0       # kaçışın darbeyi boşa çıkaran penceresi (oyuncunun evade_inv'i ile aynı)
var hit_times: Array = []     # son darbelerin zamanı (kombodan sıyrılma)
var dodge_dir := Vector3.ZERO
var _saw_busy := false
var leap_cd := 2.0
var _climb_on := false        # yükseğe çıkış sıçrayışı (duvara tutunup tırmanır)
var _climb_land := Vector3.ZERO
var tool_cd := {}       # alet -> bir sonraki kullanım zamanı (sn): oyuncuyla aynı kural, sınırsız + alete özel 30 sn
var maki := 1           # makibishi: kaçarken bir kez ayağının dibine saçar       # ninja sıçrayışı (oyuncunun Ctrl'i gibi): kaçan hedefi kovalar   # oyuncunun saldırısı başına tek okuma zarı


static func archetype(kind: String, i := 0) -> Dictionary:
	var base = {"kind": kind, "hp": 70.0, "level": 2, "power": 1.0, "speed": 8.5, "element": "", "jutsu": [], "aggr": 0.5,
		"xp": 25, "ryo": 20, "name": "Haydut", "size": 1.0, "guard": 0.15, "sub": 0.0, "tools": true}
	var L = CharacterModel.default_look()
	match kind:
		"bandit":
			L.merge({"top": Color(0.55, 0.42, 0.3), "top2": Color(0.45, 0.35, 0.25), "pants": Color(0.35, 0.3, 0.25), "band": null,
				"hair_style": ["kısa", "dağınık", "kase"][i % 3], "hair": Color(0.15, 0.12, 0.1), "mask": "cloth" if i % 2 else null, "sleeves": false}, true)
		"rogue":
			L.merge({"top": Color(0.25, 0.25, 0.28), "top2": Color(0.18, 0.18, 0.2), "pants": Color(0.2, 0.2, 0.22), "band": Color(0.2, 0.2, 0.25),
				"band_style": "slashed", "village": rogue_origin(), "origin_auto": true, "hair_style": ["uzun", "dağınık"][i % 2]}, true)   # doğduğu köy dünyadan (eskiden i % 4: çağrıların çoğu i=0 -> her kaçak Kiri kıyafetliydi)
			base.merge({"hp": 120.0, "level": 8, "power": 1.4, "element": ["suiton", "doton", "raiton", "katon", "fuuton"].pick_random(), "aggr": 0.7,
				"xp": 70, "ryo": 60, "name": "Kaçak Ninja", "guard": 0.3, "sub": 0.15}, true)
			base["jutsu"] = {"suiton": ["suiton_suikoudan"], "doton": ["doton_doryuusou"], "raiton": ["raiton_nagashi"], "katon": ["katon_goukakyuu"], "fuuton": ["fuuton_daitoppa"]}[base["element"]]   # element rastgele (eskiden i % 4: çağrıların çoğu i=0 -> hep aynı)
		"oto":
			L.merge({"top": Color(0.45, 0.4, 0.5), "top2": Color(0.3, 0.25, 0.35), "pants": Color(0.3, 0.28, 0.32), "band": Color(0.3, 0.3, 0.35),
				"village": "oto", "vest": null, "hair_style": "uzun"}, true)
			var oel: String = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()   # 5 doğa eşit
			base.merge({"hp": 110.0, "level": 10, "power": 1.5, "element": oel, "jutsu": [], "name": "Ses Ninjası", "xp": 80, "ryo": 50, "guard": 0.25, "sub": 0.1}, true)
			base["jutsu"] = {"katon": ["katon_goukakyuu", "katon_housenka"], "fuuton": ["fuuton_shinkuu", "fuuton_daitoppa"], "suiton": ["suiton_suiryuudan", "suiton_suikoudan"], "doton": ["doton_doryuusou", "doton_doryuheki"], "raiton": ["raiton_chidori", "raiton_nagashi"]}[oel]
		"kumo", "kiri", "iwa", "suna", "konoha":
			var vc = {"konoha": [Color(0.32, 0.4, 0.26), Color(0.16, 0.2, 0.3)], "kumo": [Color(0.85, 0.85, 0.82), Color(0.3, 0.35, 0.4)], "kiri": [Color(0.4, 0.5, 0.45), Color(0.3, 0.38, 0.45)],
				"iwa": [Color(0.55, 0.25, 0.2), Color(0.4, 0.35, 0.3)], "suna": [Color(0.75, 0.65, 0.45), Color(0.5, 0.45, 0.35)]}[kind]
			L.merge({"vest": vc[0], "top": vc[1], "top2": vc[1], "pants": vc[1], "village": kind, "band": Color(0.25, 0.25, 0.3)}, true)
			var el: String = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()   # 5 doğa eşit (eskiden köye kilitli: Kumo hep raiton...)
			base.merge({"hp": 150.0, "level": 15, "power": 1.8, "element": el, "aggr": 0.65, "xp": 120, "ryo": 90, "guard": 0.35, "sub": 0.2,
				"name": {"kumo": "Kumo Chunin", "kiri": "Kiri Chunin", "iwa": "Iwa Chunin", "suna": "Suna Chunin", "konoha": "Konoha Chunin"}[kind]}, true)
			base["jutsu"] = {"katon": ["katon_goukakyuu", "katon_housenka"], "fuuton": ["fuuton_shinkuu", "fuuton_daitoppa"], "suiton": ["suiton_suiryuudan", "suiton_suikoudan"], "doton": ["doton_doryuusou", "doton_doryuheki"], "raiton": ["raiton_chidori", "raiton_nagashi"]}[el]
		"samurai":
			L.merge({"top": Color(0.3, 0.32, 0.36), "top2": Color(0.5, 0.52, 0.55), "pants": Color(0.25, 0.26, 0.3), "band": null, "vest": Color(0.55, 0.57, 0.6)}, true)
			base.merge({"hp": 180.0, "level": 18, "power": 2.0, "aggr": 0.8, "name": "Samuray", "xp": 140, "ryo": 100, "guard": 0.5, "tools": false}, true)
		"genin_rival":
			L.merge({"top": Color(0.3, 0.45, 0.35), "band": Color(0.15, 0.22, 0.55), "hair_style": ["diken", "atkuyruğu", "kase"][i % 3], "age": "teen"}, true)
			base.merge({"hp": 140.0, "level": 10, "power": 1.3, "element": ["katon", "fuuton", "suiton", "doton", "raiton"].pick_random(), "aggr": 0.75, "name": "Rakip Genin",
				"xp": 100, "ryo": 0, "guard": 0.35, "sub": 0.25}, true)
			base["jutsu"] = {"katon": ["katon_goukakyuu", "katon_housenka"], "fuuton": ["fuuton_daitoppa"], "suiton": ["suiton_suikoudan"], "doton": ["doton_doryuusou"], "raiton": ["raiton_nagashi"]}[base["element"]]
		"jinchuriki":
			# içinde kuyruklu canavar taşıyan kaçak ninja: pelerin aurası + canavarın kendi teknikleri (BijuuArts)
			var bid: String = ["shukaku", "matatabi", "isobu", "son_goku", "kokuo", "saiken", "chomei", "gyuki"][i % 8]
			L.merge({"top": Color(0.22, 0.2, 0.24), "top2": Color(0.15, 0.14, 0.17), "pants": Color(0.18, 0.18, 0.2), "band": Color(0.2, 0.2, 0.25),
				"band_style": "slashed", "village": rogue_origin(), "origin_auto": true, "hair_style": ["uzun", "dağınık", "diken"][i % 3]}, true)
			base.merge({"hp": 900.0, "level": 40, "power": 3.0, "element": LazyFx.g("BeastModels").INFO[bid]["element"], "aggr": 0.8, "xp": 900, "ryo": 400,
				"name": "Jinchūriki — %s" % String(LazyFx.g("BeastModels").INFO[bid]["name"]).split(" — ")[0], "guard": 0.4, "sub": 0.25, "beast": bid}, true)
	# kıyafet seti: her arketip kendi havuzundan (haydut, kaçak, köy chūnin/jōnin, samuray...) rastgele giyinir
	var oarch: String = {"bandit": "bandit", "rogue": "rogue", "oto": "chunin", "kumo": "chunin", "kiri": "chunin", "iwa": "chunin", "suna": "chunin",
		"samurai": "samurai", "genin_rival": "genin", "jinchuriki": "rogue"}.get(kind, "")
	if oarch == "chunin" and randf() < 0.3:
		oarch = "jonin"
	if oarch != "":
		# 2026-12-03 (kullanıcı: "herkese Konoha chūnin kıyafeti"): köyü belirtilmeyen Kumo / Kiri / Iwa / Suna / Oto düşmanı varsayılan
		# Konoha'ya düşüp Konoha chūnin setini giyiyordu; köy düşmanı kendi köyünün setini giyer
		var ovid := String(L.get("village", kind if kind in ["kumo", "kiri", "iwa", "suna", "oto", "konoha"] else "konoha"))
		L["village"] = ovid
		L.merge(LazyFx.g("Outfits").roll(oarch, ovid), true)
	L["npc"] = true
	L["npc_strict"] = true   # rastgele düşman: o yüz için hesaplanmamış saç tutamı yakın zamanda hesaplandıysa hazır bir saç seçilir (140+ ms donma olmasın)
	base["look"] = L
	# jutsu seviyeye ve tipe göre seçilir: haydut jutsu atmaz, düşük seviye kaçak ninja köpekbalığı fırlatmaz
	if kind in JUTSU_CAP:
		var auto = auto_jutsu(kind, String(base["element"]), int(base["level"]))
		if not auto.is_empty():
			base["jutsu"] = auto
		base["auto_jutsu"] = base["jutsu"].duplicate()
		base["auto_lv"] = int(base["level"])
	return base


## Kaçağın doğduğu köy: dünyadaki gerçek köylerden biri (çizik alın bandı ve yıpranmış eski yeleği o köyün)
static func rogue_origin() -> String:
	var vs: Array = []
	for v in Game.world_info.get("villages", []):
		var id := String(v.get("id", ""))
		if Outfits.VILLAGE.has(id) and not id in vs:
			vs.append(id)
	return String(vs.pick_random()) if not vs.is_empty() else "konoha"


## Görev düşmanı jutsusuz gelmez: haydut / paralı asker de bir doğa ve seviyesine uygun teknik taşır (görevde herkes ninja gibi dövüşür)
static func arm(a: Dictionary) -> void:
	if a.has("beast") or not (a.get("jutsu", []) as Array).is_empty():
		return
	var el = String(a.get("element", ""))
	if el == "":
		el = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()
		a["element"] = el
	var js = auto_jutsu("rogue", el, int(a.get("level", 2)))
	if js.is_empty():
		js = {"suiton": ["suiton_suikoudan"], "doton": ["doton_doryuusou"], "raiton": ["raiton_nagashi"], "katon": ["katon_goukakyuu"], "fuuton": ["fuuton_daitoppa"]}[el]
	a["jutsu"] = js
	a["auto_jutsu"] = js.duplicate()
	a["auto_lv"] = int(a.get("level", 2))


## DÜNYA SEVİYESİ — düşmanlar oyuncuya göre ölçeklenmez: güç bölgeden gelir. Köy içi/çevresi sakin (5-10), köylerden
## uzaklaştıkça artar (~180 m.de +1); her karşılaşmada sapma: çoğu bölge düzeyinde, bazıları belirgin güçlü, nadiren çok güçlü
## (zayıfken uzak diyarlarda gerçek tehlike; güçlenince eski bölgeler kolaylaşır). Üst sınır yok.
static func region_level(pos: Vector3) -> int:
	var m = Game.to_map(pos)
	var best = 1e9
	for v in Game.world_info.get("villages", []):
		var d = m.distance_to(Vector2(float(v["x"]), float(v["y"]))) - float(v.get("r", 500.0))
		best = minf(best, d)
	return int(8.0 + maxf(0.0, best) / 110.0)   # dünya ölçeği: Güç 60 civarı oyunun başı-ortası (köy jōnin'i dengi)


static func world_level(pos: Vector3) -> int:
	var base = region_level(pos)
	var r = randf()
	if r < 0.7:
		return maxi(2, base + randi_range(-4, 4))
	if r < 0.92:
		return base + randi_range(8, 18)
	if r < 0.96:
		return base + randi_range(22, 40)   # yolda karşına çıkan çok güçlü ninja
	return base + randi_range(50, 120)   # nadiren canavar gibi biri: güç üst sınırı yok


## n kişilik grubun yerine tek güçlü ninja: can/güç/seviye artar, gerçek bir dövüş tarzı kuşanır
static func toughen(a: Dictionary, n: int, rank := "C") -> void:
	var k = float(maxi(0, n - 1))
	a["hp"] = float(a.get("hp", 120.0)) * (1.0 + 0.4 * k)
	a["power"] = float(a.get("power", 1.0)) * (1.0 + 0.05 * k)
	a["level"] = int(a.get("level", 5)) + int(2 * k)
	a["guard"] = maxf(float(a.get("guard", 0.2)), 0.35)
	a["sub"] = maxf(float(a.get("sub", 0.1)), 0.2)
	a["xp"] = int(float(a.get("xp", 20)) * (1.0 + 0.8 * k))
	a["ryo"] = int(float(a.get("ryo", 10)) * (1.0 + 0.8 * k))
	if n >= 3 and String(a.get("kind", "")) != "bandit":
		LazyFx.g("BossStyles").dress(a, rank, randi(), "")


## Tip başına en yüksek jutsu rütbesi (E0 D1 C2 B3 A4 S5); seviye de ayrıca sınırlar
const JUTSU_CAP := {"rogue": 5, "oto": 4, "kumo": 5, "kiri": 5, "iwa": 5, "suna": 5, "konoha": 5, "genin_rival": 3}
## Köy ninjalarının bir kısmı köylerinin klanlarından birindendir: klan teknikleri, gözleri ve klan davranışıyla savaşır
const CLAN_KINDS := ["konoha", "suna", "kiri", "kumo", "iwa", "rogue", "oto", "genin_rival"]
const CLAN_P := 0.45
const RANK_I := {"E": 0, "D": 1, "C": 2, "B": 3, "A": 4, "S": 5}
## Ünlü ninjaların imza teknikleri sıradan düşmana verilmez (Efsane Yolları ve boss'lar kullanır)
const SIGNATURE := ["raiton_armor", "kuroi_kaminari", "joki_boi", "raiton_chidori", "raiton_nagashi", "chidori_nagashi", "chidori_senbon", "chidori_eiso",
	"kusanagi_no_tsurugi_chidorigatana", "raiton_hebi_ikazuchi", "katon_ryuen_hoka_no_jutsu", "raiton_raiju_tsuiga", "bashosen_hi_no_maki", "bashosen_kaze_no_maki",
	"kaze_no_yaiba", "byoen_hoka", "kumo_ryu_kaengiri", "mujin_meisai", "doton_kajugan_no_jutsu", "doton_chokajugan_no_jutsu", "fang_s_rush", "katon_goka_messhitsu",
	"futon_rasengan", "cho_biburato_raitonto", "nezumi_kedama", "ukojizai_no_jutsu", "raiton_kage_bunshin_no_jutsu", "raiton_shiden", "kakuzu_maske_katon",
	"raiton_jibashi", "nadeshiko_ryu_koha_reppuken", "raiton_sandageto", "katon_goka_senpu",
	"raiton_kuropansa", "daburu_kuropansa", "kokuton_kuro_pansa"]   # Darui'nin kara pantherleri (2026-12-10: her Raiton ninjasında çıkıyordu)


static func _lv_cap(lv: int) -> int:
	if lv < 6:
		return 1
	if lv < 12:
		return 2
	if lv < 25:
		return 3
	if lv < 45:
		return 4
	return 5


## Element havuzundan, klan/kekkei genkai/göz/yasak/imza jutsuları hariç, rütbesi izin verilen 2-3 jutsu
static func auto_jutsu(kind: String, el: String, lv: int) -> Array:
	if el == "":
		return []
	var cap = mini(int(JUTSU_CAP.get(kind, 2)), _lv_cap(lv))
	var by_rank = {}
	for id in Data.jutsu:
		var j = Data.jutsu[id]
		if not j is Dictionary or String(j.get("element", "")) != el or String(j.get("category", "")) != "ninjutsu":
			continue
		var lp = String(j.get("learn", "")).split(":")[0]
		if lp in ["clan", "kg", "eye", "kinjutsu", "quest", "sage", "path", "beast", "contract"] or String(j.get("need", "")) != "" or id in SIGNATURE or String(id).begins_with("bashosen"):   # bijū/sözleşme şartlı (Bijū Rasenshuriken, Gamayu Endan) sıradan havuza girmez
			continue
		var r = int(RANK_I.get(String(j.get("canon_rank", "")), -1))
		if r < 0 or r > cap:
			continue
		if not by_rank.has(r):
			by_rank[r] = []
		by_rank[r].append(id)
	var out = []
	# en üst izinli rütbeden 1, alttakilerden 1-2 (çeşit olsun)
	for r in range(cap, -1, -1):
		if not by_rank.has(r):
			continue
		var pool: Array = by_rank[r].duplicate()
		pool.shuffle()
		for id in pool.slice(0, 1 if out.is_empty() else 2):
			out.append(id)
		if out.size() >= 3:
			break
	return out.slice(0, 3)


var cast_release := 0.55   # bu jutsunun mühür + hazırlık süresi


## Mühür yarıda kesildi: el pozu ve koreografi biter, teknik çıkmaz (chakra gitmiştir; oyuncuyla aynı)
func _break_cast() -> void:
	model.overlay.set_pose("seal", 0.0)
	var ca = get_node_or_null("CastAnim")
	if ca:
		ca.finish()
	if has_meta("cast_id"):
		jcd[get_meta("cast_id")] = Game.now() + 2.0
	Combat.popup_text(global_position + Vector3.UP * (height + 0.5), "Mühür bozuldu!", Color(1, 0.6, 0.4))


## Oyuncunun PlayerCombat.jutsu_cost formülü, düşmanın kendi seviyesiyle
func jutsu_cost(id: String) -> float:
	if Game.has_meta("sandbox"):   # deneme alanında oyuncuya bedava: düşmana da (AI eşitliği)
		return 0.0
	var fk = float(LazyFx.g("Gear").weapon_of(self).get("fuuton_cost", 1.0)) if "fuuton" in Data.jutsu.get(id, {}).get("elements", []) else 1.0
	return float(Data.jutsu.get(id, {}).get("cost", 0)) * LazyFx.g("Stats").JUTSU_COST_K * fk


func setup(a: Dictionary) -> void:
	WorldPeople.fill_enemy(a)   # sıradan kaçak/köy ninjası kalıbı: dünyadan gerçek biri (kimlik, klan, göz, kendi jutsuları)
	if a.get("no_level", false):
		set_meta("no_level", true)
	arch = a
	var k = String(a.get("kind", ""))
	set_meta("faction", String(a.get("faction", k if k in ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "samurai", "bandit"] else ("rogue" if k in ["rogue", "jinchuriki", "oto"] else k))))
	look = a["look"]
	max_hp = a["hp"]; hp = max_hp
	power = a["power"]; element = a["element"]
	level = a["level"]; xp = a["xp"]; ryo = a["ryo"]
	max_chakra = 80.0 + _npc_chakra_mastery_cached() * 7.0   # oyuncuyla aynı formül: 80 + chakra ustalığı x7
	chakra = max_chakra
	# NPC "yetenek ağacı": oyuncunun seviyeyle aldığı yetenek puanlarının karşılığı (can + güç) düşman ninjalara da
	if k in CLAN_KINDS or k in ["samurai", "jinchuriki", "bandit"]:
		var lv = float(a["level"])
		# oyuncu yakın dövüşü %40 kısıldı: can da buna göre (öldürme süresi eskisi gibi kalsın)
		max_hp *= 0.75 + lv * 0.004
		hp = max_hp
		if not a.get("npc_curve", false):   # Stats.npc_ninja eğrisi zaten oyuncu çarpanının aynısı
			power *= 1.0 + lv * 0.003
	size = a.get("size", 1.0)
	display_name = a["name"]
	# zorluk = davranış: ustalık (blok, kawarimi, kaçış, karşı saldırı) SEVİYEDEN gelir, güçten değil — eskiden güçten
	# türüyordu: güç 3.7 olan ANBU/köy jōnin'i 0.98 ustalıkla neredeyse hiç vurulamıyordu (köy takımı "kesilemiyordu")
	var lv_skill = clampf(0.12 + int(a["level"]) * 0.006, 0.05, 0.85)   # Güç 60: 0.48, 90: 0.66, 120+: 0.84
	if String(a.get("kind", "")) == "bandit" and not a.has("skill"):
		lv_skill = clampf(0.05 + int(a["level"]) * 0.006, 0.05, 0.35)   # haydut: kaba kuvvet, az teknik
	skill = clampf(float(a.get("skill", lv_skill)), 0.05, 0.95)
	# görev seviyeyi değiştirdiyse ve jutsu elle verilmediyse yeni seviyeye göre yeniden seç
	if a.has("auto_jutsu") and a["jutsu"] == a["auto_jutsu"] and int(a["level"]) != int(a.get("auto_lv", 0)):
		var auto = auto_jutsu(String(a["kind"]), String(a["element"]), int(a["level"]))
		if not auto.is_empty():
			a["jutsu"] = auto
	_maybe_clan(a)
	# Senju hücresi (Madara yolu): ölünce F ile eti alınır — rastgele klan zarından SONRA (eskiden önce bakılıyordu:
	# sonradan Senju çıkan düşman gruba hiç girmiyordu, F seçeneği çıkmıyordu)
	if String(a.get("clan", "")) == "senju":
		add_to_group("senju_bearers")
	# Shiranui (Genma'nın ailesi) senbon iğneleriyle savaşır — oyuncunun başlangıç silahıyla aynı (AI eşitliği)
	if String(a.get("clan", "")) == "shiranui" and look is Dictionary and String(look.get("weapon_r", "") if look.get("weapon_r") != null else "") == "":
		look["weapon_r"] = "amagasa" if absi(hash(String(a.get("name", "")))) % 3 == 0 else "senbon"   # her üç Shiranui'den biri senbon şemsiyesini seçer (oyuncunun iki aile silahıyla aynı)
	# Uchiha gunbai taşıyorsa ailenin yelpazesi görünür (oyuncunun yadigârıyla aynı)
	if String(a.get("clan", "")) == "uchiha" and look is Dictionary and String(look.get("weapon_r", "") if look.get("weapon_r") != null else "") == "gunbai":
		look["weapon_skin_r"] = "uchiha_gunbai"


## Rastgele klan: köyün klanlarından biri (kaçaklar herhangi bir köyden); klan teknikleri jutsu listesinin başına
func _maybe_clan(a: Dictionary) -> void:
	var forced = String(a.get("clan_force", ""))   # dışarıdan seçilmiş kalıcı klan (sınav adayı kaydındaki klan)
	if forced == "" and (a.has("clan") or a.get("no_clan", false) or a.has("beast") or int(a.get("level", 1)) < 5):
		return
	var k = String(a.get("kind", ""))
	var c = forced
	if c == "":
		if not k in CLAN_KINDS or randf() > CLAN_P:
			return
		var vid = String(a.get("look", {}).get("village", k))
		var cands = []
		for cc in Data.clans:
			if cc == "none" or cc in Progress.UNPLAYABLE_CLANS:
				continue
			if k in ["rogue", "oto"] or (vid in Data.clans[cc].get("villages", []) and not WorldPeople.clan_extinct(String(cc), vid)):
				cands.append(cc)   # köyde yok olmuş klandan muhafız / jōnin çıkmaz
		if cands.is_empty():
			return
		c = String(cands.pick_random())
	a["clan"] = c
	a["clan_auto"] = true
	# kaçak klan ninjası: rastgele köylü kaçak kıyafeti değil, klanının köyünden kaçmış birinin kıyafeti (Akimichi -> Konoha'nın
	# çizik bandı + klan görünüşü); görev kendi görünüşünü verdiyse (işaret yok) dokunulmaz
	if k in ["rogue", "jinchuriki"] and look is Dictionary and look.get("origin_auto", false):
		var cv: Array = Data.clans.get(c, {}).get("villages", [])
		var home := String(look.get("village", ""))
		if not cv.is_empty() and not home in cv:
			home = String(cv.pick_random())
		if home != "":
			look.merge(ClanWorld.clan_look(c, "rogue", home, String(look.get("gender", "m")) == "f"), true)
			look["band_style"] = "slashed"
	if look is Dictionary:
		look.erase("origin_auto")
	var cj = ClanWorld.clan_jutsu(c, int(a["level"]), 2)   # klan teknikleri olduğu gibi (Uchiha katonsa katon kalır)
	var js: Array = (a.get("jutsu", []) as Array).duplicate()
	for j in cj:
		if not j in js:
			js.push_front(j)
	a["jutsu"] = js.slice(0, 5)
	var L: Dictionary = ClanWorld.LOOK.get(c, {})
	if L.has("hair"):
		look["hair"] = (L["hair"] as Array).pick_random()
	if L.has("hs"):
		look["hair_style"] = (L["hs"] as Array).pick_random()
	if not ClanWorld.clan_name(c) in display_name:
		display_name = "%s %s" % [ClanWorld.clan_name(c), display_name]


func _ready() -> void:
	super._ready()
	if model is CharacterModel:
		model.set_drawn(false, false)   # silah kınında başlar (oyuncu gibi); dövüşe girince çeker
	OMORI.npc_ready(self)
	home = global_position
	WorldPeople.on_enemy_ready(self)
	nameplate = Label3D.new()
	nameplate.text = display_name   # seviye yok (ustalık sistemi): isim etiketinde "Sv." yazmaz
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# uzaktaki isimler üst üste binmesin: dünya boyutunda, 30 m'den sonra solarak kaybolur
	nameplate.fixed_size = false
	nameplate.pixel_size = 0.0045
	nameplate.visibility_range_end = 30.0
	nameplate.visibility_range_end_margin = 6.0
	nameplate.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	nameplate.font_size = 36
	nameplate.outline_size = 8
	nameplate.modulate = Color(1, 0.6, 0.55)
	nameplate.position.y = height + 0.5
	nameplate.no_depth_test = false
	add_child(nameplate)
	hp_bar = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(0.9, 0.075)
	hp_bar.mesh = q
	var bm = ShaderMaterial.new()
	bm.shader = preload("res://shaders/hp_bar.gdshader")
	bm.render_priority = 2
	hp_bar.material_override = bm
	hp_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hp_bar.position.y = height + 0.32
	hp_bar.visible = false
	add_child(hp_bar)
	facing = randf() * TAU
	wander_to = home
	if arch.has("beast"):
		FX.aura(self, LazyFx.g("BeastModels").INFO[arch["beast"]]["chakra"], 1.2, Vector3(0, 0.9, 0), 0.0)   # sönmeyen canavar chakrası
	if skill > 0.35:
		Jutsu.jutsu_prep.connect(_on_someone_prep)
	if arch.get("clan_auto", false) and not has_node("ClanTrait"):
		ClanWorld.after_spawn_enemy(self, String(arch["clan"]), level)   # klan gözleri (Sharingan/Byakugan...) + klan davranışı


## Usta düşman, hedefi mühür dizerken okur ve salınım anında yana seker (zarsız). Tepki süresi ustalıktan:
## mühür ondan kısaysa (kombodan jutsuya geçiş 0.3 sn) yetişemez. Yakalanmışsa (Combat.caught: sersem, yerde,
## kendi saldırısında, arkadan) kaçamaz. Küçük teknikleri (rütbe C ve altı) yalnız usta (0.6+) okur.
func _on_someone_prep(caster: Node, id: String, release_in: float) -> void:
	if dead or caster != target or not is_instance_valid(caster) or caster.global_position.distance_to(global_position) > 30.0:
		return
	var jd: Dictionary = Data.jutsu.get(id, {})
	if String(jd.get("category", "")) in ["medical"] or String(jd.get("shape", "")) in ["transform", "stealth", "sensor", "utility", "heal", "revive", "clone", "counter"]:
		return
	if int(jd.get("tier", 2)) < 3 and skill < 0.6:
		return
	var react = lerpf(0.6, 0.15, skill)
	if release_in < react:
		return
	get_tree().create_timer(maxf(release_in - 0.05, react)).timeout.connect(_on_dodge_timer.bind(caster.get_instance_id()))


## düğüm yerine kimlik: atan zamanlayıcıdan önce silinirse yakalanmış düğüm hatası basmasın (alıcı silinirse bağ kendiliğinden kopar)
func _on_dodge_timer(caster_id: int) -> void:
	if dead or not is_instance_id_valid(caster_id):
		return
	var caster = instance_from_id(caster_id)
	if not is_instance_valid(caster):
		return
	if dodge_cd <= 0.0 and not Combat.caught(self, caster):
		_dodge(caster, true)


func _charge_begin() -> void:
	state = "charge"
	state_t = 0.0
	chg_cd = 6.0
	model.play("idle", 0.1)
	model.overlay.set_pose("seal", 1.0)
	if _chg_aura == null:
		_chg_aura = FX.chakra_aura(self, Color(0.3, 0.62, 1.0), float(arch.get("size", 1.0)))
	Sfx.play("wind", global_position, 0.8, 0.6)


func _charge_end() -> void:
	if _chg_aura != null and is_instance_valid(_chg_aura):
		FX.stop_aura(_chg_aura)   # aura gövde meshlerine giydirilen katman: yalnız düğümü silmek katmanı bırakıyordu (NPC mavi takılı kalıyordu)
	_chg_aura = null
	if model and model.get("overlay"):
		model.overlay.set_pose("seal", 0.0)


## Kaçınma atılışı: yana (ya da geriye) hızlı chakra adımı
func _dodge(from: Node3D, side := true) -> void:
	if state in ["hitstun", "knockdown", "cast", "attack"] or has_status("stun") or has_status("bind"):
		return
	dodge_cd = lerpf(2.6, 1.0, skill)
	# oyuncunun kaçışıyla aynı bedel (Player._try_evade): 3 chakra, art arda kaçış kısalır, chakrasız kısa
	var now = Game.now()
	_dg_chain = _dg_chain + 1 if now - _dg_last < 1.6 else 0
	_dg_last = now
	_dg_k = pow(0.72, _dg_chain)
	if chakra >= 3.0:
		chakra -= 3.0
		_dg_inv = 0.2 * _dg_k
	else:
		_dg_k *= 0.55
		_dg_inv = 0.0
	var away = global_position - from.global_position
	away.y = 0
	away = away.normalized() if away.length() > 0.01 else -face_dir()
	var lat = away.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	dodge_dir = (lat * 0.85 + away * 0.35).normalized() if side else (away + lat * 0.3).normalized()
	state = "dodge"
	state_t = 0.0
	model.play("run", 0.05, 1.6)
	FX.speed_lines(global_position + Vector3.UP, dodge_dir)


# ------------------------------------------------------------------ yere düşme (arena kuralları; oyuncuyla aynı: PlayerCombat._storm_down)
var down_hard := false
var down_bounced := false
var down_land := -1.0
var down_otg := 0
var down_n := 0          # kaçıncı düşüş (toparlanma sırası)
var tech_t := -1.0       # geri takla ilerleyişi


## Savrulur -> yere çarpar ve bir kez seker -> yerde kalır -> kalkar (kalkarken dokunulmaz).
## Usta ninja yere değerken geri taklayla ayağa iner: ustalık 0.75 üstü her düşüşte, 0.45 üstü iki düşüşte bir (zar yok);
## yere çakılma / serilmede kimse toparlanamaz.
func _storm_down() -> void:
	var dt = get_physics_process_delta_time()
	if tech_t >= 0.0:
		tech_t += dt
		var k = clampf(tech_t / 0.44, 0.0, 1.0)
		_flip_model(k)
		if (k >= 1.0 and grounded) or tech_t > 1.2:
			tech_t = -1.0
			_flip_model(1.0)
			model.overlay.tuck = 0.0
			state = "chase"
		return
	if down_land < 0.0:
		if grounded and state_t > 0.1:
			if not down_bounced:
				if not down_hard and _is_ninja() and skill >= 0.45 and (skill >= 0.75 or down_n % 2 == 0):
					tech_t = 0.0
					var d = Vector3(velocity.x, 0, velocity.z)
					d = d.normalized() if d.length() > 0.8 else -face_dir()
					velocity = d * 6.0 + Vector3.UP * 7.0
					grounded = false
					sub_inv = 0.55
					model.play("air", 0.05)
					FX.dust(global_position, 0.6)
					Sfx.play("whoosh", global_position, 1.3, 0.6)
					return
				down_bounced = true
				Combat.down_impact(self, down_hard)
				velocity.y = 6.0 if down_hard else 4.2
				velocity.x *= 0.6; velocity.z *= 0.6
				grounded = false
				state_t = 0.11
			else:
				down_land = state_t
				FX.dust(global_position, 0.6)
		return
	if state_t > down_land + 0.5 and model.current != "getup":
		model.play("getup", 0.1, 1.7, true)
		sub_inv = maxf(sub_inv, 0.9)   # kalkarken dokunulmaz
	if state_t > down_land + 1.25:
		state = "chase"


## Geri takla: gövde kalça etrafında bir tam tur döner, top gibi toplanır (oyuncunun kaçış taklasıyla aynı hareket)
func _flip_model(k: float) -> void:
	var sc: float = size * float(model.age_scale)
	var ang = TAU * (k * k * (3.0 - 2.0 * k)) if k < 1.0 else 0.0
	var b = Basis(Vector3.UP, facing) * Basis(Vector3.RIGHT, ang)
	var c = Vector3(0, 0.95 * sc, 0)
	model.transform = Transform3D(b.scaled(Vector3.ONE * sc), c - b * c)
	model.overlay.tuck = clampf(sin(PI * k) * 1.6, 0.0, 1.0)


func lose_target(t: float) -> void:
	blind_t = t
	target = null


static var _crowd_pf := 0
static var _crowd_n := 0
static var _crowd_acc := 0
var _ai_ph := randi() % 4
const CROWD_R0 := 999   # orta kademe kapalı (30 kişide ölçülebilir kazanç yok)
const CROWD_R1 := 999   # uzak seyreltme 60/100 kişide de ölçülebilir kazanç vermedi (2026-12-03) -> kapalı
const CROWD_FAR_STATES := ["attack", "recover", "leap", "guard"]   # uzaktaki NPC-NPC dövüşü seyrek adımda (oyuncu hedefi değilse)
var _leap_i := 0
var _fs_t := 0.0
func _physics_process(dt: float) -> void:
	# dövüş tarzı duruşu (oyuncuyla aynı kural): hedefi varken silahsız bekleyiş klanının / soyunun hazır duruşu
	_fs_t -= dt
	# uzaktaki (aşağıdaki "far" sınırı: 170 m, arayan ekip 400 m) NPC'nin duruşu görünmez ve dövüşmez: seçim (klan / teknik
	# verisine bakar) yaklaşınca ilk adımda yapılır (sayaç uzakta da azalır)
	if _fs_t <= 0.0 and model != null and not (Game.player != null and global_position.distance_squared_to(Game.player.global_position) > (160000.0 if has_meta("seeker") else 28900.0)):
		_fs_t = 0.4
		var kid0 = _keyed_id0() if not dead else ""
		var bare = (look.get("weapon_r") if look is Dictionary else null) in [null, ""]
		model.fstyle = kid0.substr(6) if kid0.begins_with("style_") else ("temel" if bare else "")
		if arch.has("beast") and int(get_meta("jin_lvl", 0)) == 5 and String(arch["beast"]) != "shukaku":
			model.fstyle = "jin_v2"   # oyuncuyla aynı: Sürüm 2 canavar duruşu
		if model.fstyle == "jin_kurama" and (buffs.has("kyubi_chakura") or buffs.has("barion") or has_meta("biju_mode") or bool(get_meta("jin_link", false))):
			model.fstyle = "jin_link"   # oyuncuyla aynı: kontrollü Kurama modu dik duruş
		model.fight_on = not dead and team == "enemy" and target != null and is_instance_valid(target)
		_ws_think(0.4)
	if Game.paused or dead:
		if dead:
			step_move(Vector3.ZERO, dt, false)
			if hp_bar and hp_bar.visible:
				hp_bar.visible = false   # ölünce can barı kalkar (güncelleme ölüde çalışmıyordu, bar asılı kalıyordu)
			if nameplate and nameplate.visible:
				nameplate.visible = false
		return
	if not has_meta("shoten_copy"):   # Shōten kopyası: aktarılan pay yenilenmez, bitince teknik çözülür
		chakra = minf(max_chakra, chakra + 1.5 * (1.0 + _npc_chakra_mastery_cached() * 0.02) * LazyFx.g("Stats").clan_chakra_regen(String(arch.get("clan", "")), bool(get_meta("senju_cells", false))) * dt)   # oyuncuyla aynı yenilenme (ustalık x0.02, klan çarpanı)
	if has_meta("eye_drain"):   # oyuncuyla aynı kanon (Kakashi): Uchiha olmayan bedende nakil Sharingan kapanmaz, chakrayı emer (göz başına 0.75/sn)
		chakra = maxf(0.0, chakra - float(get_meta("eye_drain")) * dt)
	_stam_rest += dt
	if not (guarding and _wguard()):   # silahla blok tutarken nefes dolmaz (oyuncuyla aynı)
		stamina = minf(100.0, stamina + (3.0 if _stam_rest < 2.0 else 7.0) * dt)
	var pl = Game.player
	var far = pl == null or global_position.distance_to(pl.global_position) > (400.0 if has_meta("seeker") else 170.0)   # seni arayan ekip uzaktan yürür
	if far:
		return
	# kalabalık savaş (2026-11-27): 14+ dövüşçü ve kare hızı 40'ın altındayken, kovalayan / bekleyen ve oyuncuyla yüz yüze
	# olmayan dövüşçünün kararı saniyede 30 kez işler (aradaki karede yalnız son hızıyla ilerler). Süreler iki katı adımla
	# sayıldığı için bekleme süreleri, hızlar ve hasar aynı kalır; saldırı / mühür / savrulma her zaman tam hızda.
	var pf := Engine.get_physics_frames()
	if pf != _crowd_pf:
		_crowd_pf = pf
		_crowd_n = _crowd_acc
		_crowd_acc = 0
	_crowd_acc += 1
	# kalabalık katmanı (2026-12-02, 100 kişilik savaş hedefi): kameraya en yakın 8 kişi tam, sonraki 8 iki adımda bir, kalanlar dört
	# adımda bir düşünür (kovalama / bekleme); aradaki adımlarda son hızıyla süzülür. Saldırı, mühür, savrulma hep tam hızda.
	var step := 1
	var rk: int = int(CharacterModel._lod_rank.get(model.get_instance_id(), 0)) if (model != null and _crowd_n >= 10) else 0
	if _crowd_n >= 10 and grounded and not (target == pl and global_position.distance_squared_to(pl.global_position) < 100.0) 			and (state == "chase" or state == "idle" or (rk >= CROWD_R1 and state in CROWD_FAR_STATES)):
		step = 4 if rk >= CROWD_R1 else (2 if rk >= CROWD_R0 else 1)
		if step == 1 and _crowd_n >= 14 and Engine.physics_ticks_per_second > 30 and Engine.get_frames_per_second() < 40.0:
			step = 2
	if step > 1:
		_ai_ph = (_ai_ph + 1) % step
		if _ai_ph != 0:
			if absf(velocity.x) + absf(velocity.z) > 0.01:
				global_position += Vector3(velocity.x, 0.0, velocity.z) * dt
			return
		dt *= float(step)
	else:
		_ai_ph = 0
	tick_status(dt)
	state_t += dt
	attack_cd -= dt
	ranged_cd -= dt
	sub_cd -= dt
	sub_bars = minf(4.0, sub_bars + dt / 6.0)
	sub_inv -= dt
	chg_cd -= dt
	guard_cd -= dt
	if not guarding:
		guard_bar = minf(_guard_max(), guard_bar + dt * 0.5)
	dodge_cd -= dt
	blind_t -= dt
	var npa := 1.0 if global_position.distance_squared_to(pl.global_position) < 900.0 else 0.0
	if nameplate.modulate.a != npa:
		nameplate.modulate.a = npa
	_update_hp_bar(dt, pl)
	if state != "charge" and _chg_aura != null:   # toplama kesildi (darbe, bağ...)
		_charge_end()
	if state != "cast" and state != "charge" and float(model.overlay.targets.get("seal", 0.0)) > 0.0:
		model.overlay.set_pose("seal", 0.0)   # mühür, durum dışarıdan değişince (darbe, görev, olay) açık kalıyordu: eller kavuşuk dövüşüyordu (baga.png)
	match state:
		"charge":
			# chakra toplama (AI eşitliği: oyuncunun [C] ile yaptığı): mühürde durur, oyuncuyla aynı hız formülü; darbe yerse ya da rakip dibine girerse keser
			step_move(Vector3.ZERO, dt, false)
			chakra = minf(max_chakra, chakra + 32.0 * (1.0 + _npc_chakra_mastery_cached() * 0.03) * dt)
			var near = target != null and is_instance_valid(target) and target.global_position.distance_to(global_position) < 2.6
			if state_t > 3.0 or chakra >= max_chakra * 0.7 or near or has_status("sealed"):
				_charge_end()
				state = "chase"
			return
		"hitstun":
			step_move(Vector3.ZERO, dt, false)
			if state_t > hitstun_len:   # arena: saldıranın kombosundaki sıradaki vuruşa kadar sürer (kombo ortasında toparlanıp bloklamasın)
				state = "chase"
			return
		"knockdown":
			step_move(Vector3.ZERO, dt, false)
			if Combat.storm:
				_storm_down()
				return
			if state_t > 0.9 and grounded and model.current != "getup":
				model.play("getup", 0.1, 1.5, true)
			if state_t > 1.8:
				state = "chase"
			return
	if has_status("stun") or has_status("bind"):
		step_move(Vector3.ZERO, dt, false)
		model.play("idle" if has_status("bind") else "hit", 0.2, 0.3)
		# Jūkenhō Ichigekishin (kanon, Neji): bağlanan Hyūga bütün tenketsulardan chakra fışkırtıp bağı kırar — oyuncuyla aynı kural
		var esc = "jukenho_ichigekishin"
		var nowe = Game.now()
		if has_status("bind") and not has_status("stun") and esc in arch.get("jutsu", []) and nowe >= float(jcd.get(esc, 0.0)) and randf() < dt * 2.0:
			jcd[esc] = nowe + Combat.jutsu_cd(Data.jutsu.get(esc, {}))
			Jutsu.execute(self, esc, target)
		return
	_think(dt)
	_update_drawn(dt)
	OMORI.npc_tick(self)
	if arch.has("style"):
		LazyFx.g("BossStyles").tick(self, dt)
	if LazyFx.g("EnemyArts").wants(self):
		LazyFx.g("EnemyArts").tick(self, dt)
	if LazyFx.g("KageArts").wants(self):
		LazyFx.g("KageArts").tick(self, dt)
	if arch.has("mist_sword"):
		LazyFx.g("Swordsmen").tick(self, dt)
	_footsteps(dt)
	if not key_step.is_empty() and state != "attack":
		key_step = {}
		key_i = 0
		model.overlay.stop_keys()   # vurulup saldırıdan çıktı: kombo pozu kalmasın
	if _wph == 1 and state != "wall":
		_wall_end()   # duvardayken vuruldu / sersemledi: model duvar eğiminde kalmasın
	match state:
		"idle":
			if not (has_meta("aw_st") and LazyFx.g("Awareness").idle_step(self, dt)):
				_patrol(dt)
		"chase":
			_chase(dt)
		"wall":
			_wall_state(dt)
		"pounce":
			_pounce_state(dt)
		"leap":
			# sıçrayış havada: hız korunur, yerçekimi; inince kovalamaya döner
			velocity.y -= 32.0 * dt
			if _climb_on and state_t > 6.0:
				_climb_on = false   # tırmanamadı (çıkıntı/ağaç tepesi): düşüp başka yol dener
			if _climb_on:
				# yükseğe çıkış: kenarın altındayken duvara yapışıp yukarı tırmanır (ninja duvarda koşar), kenarı aşınca üstüne geçer
				var hz = _climb_land - global_position
				hz.y = 0.0
				if global_position.y > _climb_land.y + 0.25:
					var hs = minf(hz.length() * 4.0, 12.0)
					velocity.x = hz.normalized().x * hs
					velocity.z = hz.normalized().z * hs
				else:
					if is_on_wall() and velocity.y < 4.0:
						velocity.y = 9.0 if _is_ninja() else 5.0
						model.play("run" if _is_ninja() else "walk", 0.1, 1.4)
					velocity.x = hz.normalized().x * 2.0
					velocity.z = hz.normalized().z * 2.0
			# sıçrayış yayı: tırmanmıyorsa iki karede bir çarpışma çözümü (aradaki karede düz ilerler)
			_leap_i += 1
			if _climb_on or (_leap_i & 1) == 0:
				move_and_slide()
			else:
				global_position += velocity * dt
			var g = Game.ground_height(global_position.x, global_position.z)
			if global_position.y < g:
				global_position.y = g
			if state_t > 0.25 and (global_position.y <= g + 0.05 or (is_on_floor() and velocity.y <= 0.0)):   # çatıya/kayaya/dala da konar
				FX.dust(global_position, 0.6)
				model.overlay.set_pose("leap", 0.0)
				grounded = true
				velocity = Vector3.ZERO
				_climb_on = false
				state = "chase"
		"attack":
			_attack(dt)
		"cast":
			step_move(_cast_wish(), dt, false)
			if state_t > cast_release:
				model.overlay.set_pose("seal", 0.0)
				# oyuncuyla aynı kural: tekniğin rütbe şartının altındaki ninja mühürü bozabilir
				var jd: Dictionary = Data.jutsu.get(get_meta("cast_id"), {})
				var need = float(jd.get("level", 1))
				var fail = clampf((need - float(level)) / maxf(1.0, need * 0.45), 0.0, 0.85) if need > 3.0 and String(jd.get("category", "")) != "taijutsu" else 0.0
				if fail > 0.0 and randf() < fail:
					FX.smoke_puff(global_position + Vector3.UP * 1.3 + face_dir() * 0.4, 0.35, 5)
					Combat.popup_text(global_position + Vector3.UP * (height + 0.5), "Mühür bozuldu!", Color(1, 0.6, 0.4))
				elif is_instance_valid(target):   # hedef mühür sırasında yok olduysa (klon, çağrı) teknik boşa gider
					Jutsu.execute(self, get_meta("cast_id"), target)
				model.play("cast_out", 0.05, 1.3, true)
				state = "recover"
				state_t = 0.0
		"recover", "throw":
			# geri çekilirken peşindekine makibishi saçar (bir kez)
			if maki > 0 and state == "recover" and target and is_instance_valid(target) and global_position.distance_to(target.global_position) < 5.0 and randf() < 0.02 and _is_ninja():
				maki -= 1
				Projectile.caltrops(self, global_position + (target.global_position - global_position).normalized() * 1.5, 7.0)
				Combat.popup_text(global_position + Vector3.UP * 2.2, "Makibishi!", Color(0.85, 0.85, 0.9))
			# toparlanırken boş durmaz: hedefin çevresinde yana adımlar (kolay hedef olmasın)
			var side = Vector3.ZERO
			if target and is_instance_valid(target) and state == "recover":
				var tv = target.global_position - global_position
				tv.y = 0
				side = tv.normalized().cross(Vector3.UP) * (1.0 if int(get_instance_id()) % 2 == 0 else -1.0) * 3.5
			step_move(side, dt, false)
			if state_t > 0.35:
				state = "chase"
				# taktik: komboyu bitiren usta ninja geri sıçrayıp mesafe açar ve jutsuya hazırlanır (dümdüz yüklenmesin)
				var jl0: Array = arch.get("jutsu", [])
				if target and is_instance_valid(target) and _is_ninja() and not jl0.is_empty() and dodge_cd <= 0.0 and randf() < skill * 0.6:
					_dodge(target, false)
					ranged_cd = minf(ranged_cd, 0.3)
		"dodge":
			step_move(dodge_dir * (16.0 + skill * 8.0) * maxf(_dg_k, 0.35), dt, false)
			if state_t > 0.22:
				state = "chase"
				attack_cd = minf(attack_cd, 0.15)   # kaçtıktan sonra hemen karşılık
		"guard":
			step_move(Vector3.ZERO, dt, false)
			if state_t > 0.6:
				guard_cd = lerpf(3.0, 1.6, skill)
				guarding = false
				model.overlay.set_pose("guard", 0.0)
				state = "chase"
		"flee":
			var away = global_position - target.global_position if target else Vector3.ZERO
			away.y = 0
			step_move(away.normalized() * arch["speed"], dt)
			model.play("run", 0.15)
			if has_meta("limb_flee") and LazyFx.g("Limbs").flee_tick(self):
				return   # uzvunu kaybeden ninja çekiliyor
			if state_t > 2.0:
				state = "chase"


func _think(dt: float) -> void:
	if not has_meta("lb_ck"):
		set_meta("lb_ck", true)
		LazyFx.g("Limbs").load_npc(self)   # kalıcı kişinin önceki dövüşte kaybettiği uzuv
	# jinchūriki: dövüşte can azaldıkça pelerin aşamaları ve tam dönüşüm (oyuncuyla aynı kurallar — EnemyJin)
	if arch.has("beast") and ((target != null and is_instance_valid(target)) or hp < max_hp * 0.999):
		LazyFx.g("EnemyJin").tick(self)
		if not visible:
			return
	think_t -= dt
	if think_t > 0.0:
		return
	think_t = 0.25
	if target != null and hp < max_hp * 0.55 and _is_ninja():   # oyuncuyla aynı haplar, aynı bedel
		load("res://scripts/combat/fx/zoketsugan_fx.gd").ai(self)
		load("res://scripts/combat/fx/seishingan_fx.gd").ai(self)
	var pl = Game.player
	# hedef gizlendi (Kakuremino, yer altı...): izini kaybeder (dibindeyse 2.5 m görür — Combat.hidden_from)
	if target != null and is_instance_valid(target) and Combat.hidden_from(self, target):
		target = null
		if state in ["chase", "recover", "guard"]:
			state = "idle"
		Combat.popup_text(global_position + Vector3.UP * (height + 0.8), "?", Color(0.85, 0.85, 0.6))
	if blind_t > 0.0 or (target != null and is_instance_valid(target) and not Combat.hostile(self, target)):
		target = null   # hedef artık dost (yardım kabul edildi, takım değişti): bırak
	elif target == null or not is_instance_valid(target) or target.is_dead():
		var prev = target
		target = null
		# kovalama sürerken hedef bırakılmaz (oyuncu sıçrayıp kaçınca görüşten çıktı diye unutulmuyordu)
		if prev != null and is_instance_valid(prev) and not prev.is_dead() and Combat.hostile(self, prev) and state in ["chase", "leap", "attack", "recover"] 				and global_position.distance_to(prev.global_position) < (110.0 if _is_ninja() else 60.0) and not (prev == pl and Buffs.has("henge")) and not Combat.hidden_from(self, prev):
			target = prev
		# görüş: ninja düşmanlar uzaktan fark eder (eskiden 26 m, yanına kadar gelmek gerekiyordu)
		# Henge yalnız oyuncuyu gizler (aşağıda oyuncu adayı atlanır); eskiden görüş 0'a iniyordu, NPC'ler birbirini de göremiyordu
		var best = 55.0 if not (arch.get("jutsu", []) as Array).is_empty() else 40.0
		var aw_d := INF
		var aw_r: float = best
		var my_pos: Vector3 = global_position
		for f in (get_tree().get_nodes_in_group("fighters") if target == null else []):
			if not is_instance_valid(f) or f == self:
				continue
			var d2: float = my_pos.distance_squared_to(f.global_position)
			# Oyuncu awareness/stealth yolundan geçer; onu mesafeye göre burada eleme.
			if f != pl and d2 >= best * best:
				continue
			if not Combat.hostile(self, f) or f.is_dead():
				continue
			if f.get("team") == "dummy":
				continue
			var d: float = sqrt(d2)
			if Combat.hidden_from(self, f):
				continue   # gizlenme tekniği: fark edilmez
			if f == pl and Buffs.has("henge"):
				continue
			if f == pl and LazyFx.g("Awareness").applies(self):
				aw_d = d   # oyuncu: kademeli fark etme (görüş, ses, kıyafet, Lay Low) — aşağıda
				continue
			if f == pl:
				d /= maxf(0.35, 1.0 - LazyFx.g("Stats").skill(Game.profile, "stealth"))  # gizlilik: daha yakından fark edilir
			if d < best:
				best = d
				target = f
		if target == null and pl != null and is_instance_valid(pl) and not pl.is_dead() and (aw_d < INF or has_meta("aw")) and LazyFx.g("Awareness").applies(self):
			if LazyFx.g("Awareness").tick(self, pl, aw_d, aw_r, 0.25):
				target = pl
		if target and state == "idle":
			state = "chase"
			Combat.popup_text(global_position + Vector3.UP * (height + 0.8), "!", Color(1, 0.3, 0.2))
	# hedef dışarıdan verildiyse (düello, taraf tutma, vurulma) boşta gezinmesin: saldırıya geçsin
	if target != null and is_instance_valid(target) and not target.is_dead() and state == "idle" and Combat.hostile(self, target):
		state = "chase"
	if target == null and state in ["chase"]:
		state = "idle"
	# hedef yakında saldırıya kalktıysa: usta düşman darbeyi okuyup kaçar
	# (zar her karede değil, oyuncunun her saldırı dizisinde bir kez atılır — yoksa usta düşmana hiç vurulamıyordu)
	var busy = target != null and target == pl and pl.combat != null and pl.combat.busy()
	if busy and not _saw_busy:
		_saw_busy = true
		# arena kuralları (zar yok): blok gücü varken bloklar; blok gücü tükenmişse (savunması kırılmış) usta ninja yana kaçar
		var do_dg: bool = (guard_bar < 1.0 and skill >= 0.4) if Combat.storm else randf() < skill * 0.3
		if state in ["chase", "recover", "idle"] and dodge_cd <= 0.0 and global_position.distance_to(pl.global_position) < 3.4 and do_dg:
			_dg_n += 1
			_dodge(pl, (_dg_n % 3 != 0) if Combat.storm else randf() < 0.6)
	elif not busy:
		_saw_busy = false
	# evinden uzaklaştı diye bırakmaz: hedef hâlâ yakınındaysa (60 m) peşinde kalır; yalnız hedef gerçekten kaçtıysa döner
	if global_position.distance_to(home) > (280.0 if _is_ninja() else 130.0) and state == "chase" and (target == null or not is_instance_valid(target) or global_position.distance_to(target.global_position) > 60.0):
		target = null
		state = "idle"
		wander_to = home


func _patrol(dt: float) -> void:
	var v = wander_to - global_position
	v.y = 0
	# seni takip eden (takım arkadaşı, Pein bedeni, çağrı): yerine varınca DURUR — eskiden herkes gibi evinin 15 m çevresinde
	# rastgele gezinti noktası seçiyordu, sen dururken de sürekli dolaşıyorlardı
	var follower: bool = has_meta("teammate") or has_meta("post")   # post: nöbet yerinde duran (Akatsuki mağara nöbetçisi)
	if follower and v.length() < 2.0:
		wander_to = home
		step_move(Vector3.ZERO, dt)
		model.play("idle", 0.2)
		return
	if v.length() < 2.0 or state_t > 8.0:
		state_t = 0.0
		wander_to = home if follower else home + Vector3(randf_range(-15, 15), 0, randf_range(-15, 15))
		if global_position.y - Game.ground_height(global_position.x, global_position.z) > 30.0:
			# dünyanın üstündeki kat (Kamui boyutunun kütleleri, iç mekân): gezinti noktası aynı zeminde değilse (kenardan
			# yarığa / alt kata düşerdi) evde kalır
			var fl = Game.jutsu_floor_at(Vector3(wander_to.x, global_position.y + 1.0, wander_to.z))
			if absf(fl.y - global_position.y) > 1.2:
				wander_to = home
		step_move(Vector3.ZERO, dt)
		model.play("idle", 0.2)
		return
	if _ledge_ahead(v):
		wander_to = global_position   # yol yarıktan geçiyor (Kamui kütlesi / iç kat): kenarda durur, sonra başka yön seçer
		step_move(Vector3.ZERO, dt)
		return
	if follower and v.length() > 9.0:   # geride kaldı: koşarak yetişir (yürüyerek yetişemeyip uzaklaşınca ışınlanıyordu)
		step_move(v.normalized() * 7.5, dt)
		model.play("run", 0.2)
		return
	if has_meta("seeker") and v.length() > 25.0:   # seni arayan ekip arama bölgesine koşar
		step_move(v.normalized() * 6.5, dt)
		model.play("run", 0.2)
		return
	step_move(v.normalized() * 3.0, dt)
	model.play("walk", 0.2)


## Güç farkı: hedeften çok güçlü ninja "saldırgan" olur (0 eşit/zayıf, 1 = 40+ Güç üstün). Kaçıp vurana (kite) nefes
## aldırmaz: daha yakından ve daha sık atılır, kaçanı hızlı kovalar, jutsu arası kısalır. Hedef oyuncu ya da NPC fark etmez.
## (2026-12-01 Discord: Güç 45 genin, Güç 90 düşmanı kaçıp vurarak öldürüyordu.) Genel formül değil: yalnız kovalama davranışı.
var _gap_v := 0.0
var _gap_t := 0.0
func _gap() -> float:
	var nowg := Game.now()
	if nowg < _gap_t:
		return _gap_v
	_gap_t = nowg + 1.0
	_gap_v = 0.0
	if target == null or not is_instance_valid(target) or not _is_ninja():
		return 0.0
	var tl := float(Mastery.power(Game.profile)) if target == Game.player else float(target.get("level") if target.get("level") != null else level)
	_gap_v = clampf((float(level) - tl - 10.0) / 30.0, 0.0, 1.0)
	return _gap_v


var _mincost: Array = []
var _mincost_t := 0.0
func _chase(dt: float) -> void:
	if target == null:
		state = "idle"
		return
	var v = target.global_position - global_position
	v.y = 0
	var d = v.length() - target.radius - radius
	facing = lerp_angle(facing, atan2(-v.x, -v.z), minf(1.0, dt * 8.0))
	# jinchūriki: canavarın kendi teknikleri
	if arch.has("beast") and d < 30.0 and ranged_cd <= 0.0 and randf() < 0.6:
		ranged_cd = randf_range(3.5, 6.0) / arch["aggr"]
		_beast_tech(d)
		return
	# hedef yüksekte (çatı, kaya, duvar üstü, dal): altında beklemez, sıçrayıp yanına konar (oyuncu tırmanınca gelemiyorlardı)
	leap_cd -= dt
	var up_dy = target.global_position.y - global_position.y
	# uzakçı (jutsu/alet hazır): aşağıdan atar; hazır değilse ya da yakıncıysa zıplayıp yanına çıkar
	var elevated = up_dy > 1.8
	var nowr = Game.now()
	# menzilli hazırlık yalnız hedef yüksekteyken gerekir (eskiden her karede alet listesiyle birlikte hesaplanıyordu)
	if elevated and d < 30.0 and leap_cd <= 0.0 and grounded and not arch.has("beast") and float(arch.get("size", 1.0)) < 2.0 			and not (ranged_cd <= 0.0 and ((nowr >= jgap and (arch.get("jutsu", []) as Array).any(func(id): return nowr >= float(jcd.get(id, 0.0)) and chakra >= jutsu_cost(id))) or (arch.get("tools", true) and _any_tool_ready()))):
		_climb_leap(minf(up_dy, 40.0))
		return
	# DİKEY DÖVÜŞ (oyuncuyla aynı, 2026-12-05): rakip duvardaysa yerden ona atılıp havadan vurur; yakında yüksek duvar / ağaç
	# gövdesi varsa ona koşup yapışır, tırmanır ve duvardan rakibe atılır (oyuncunun duvar vuruşuyla aynı hasar ve iniş çakması)
	_wall_cd -= dt
	if Combat.storm and _wall_cd <= 0.0 and grounded and _is_ninja() and skill >= 0.3 and d > 3.0 and d < 18.0 and not arch.has("beast") and float(arch.get("size", 1.0)) < 2.0:
		_wall_cd = randf_range(2.5, 5.0) / (0.6 + skill)
		if "wall_n" in target and target.wall_n != Vector3.ZERO:
			_wn = Vector3.ZERO
			_pounce_at()
			return
		if randf() < 0.2 + skill * 0.3:
			var wh := _find_wall()
			if not wh.is_empty():
				_wpt = wh["pt"]
				_wn = wh["n"]
				_wph = 0
				state = "wall"
				state_t = 0.0
				return
	# hedef uzaklaşıyorsa ninja sıçrayışıyla kovala (oyuncu Ctrl ile kaçınca hiç yetişemiyorlardı)
	var gap := _gap()
	if d > lerpf(16.0, 8.0, gap) and leap_cd <= 0.0 and _is_ninja() and global_position.y - Game.ground_height(global_position.x, global_position.z) < 0.5:
		_ninja_leap(v.normalized(), d)
		leap_cd /= 1.0 + gap * 1.5   # çok güçlü: sıçrayış arası kısalır, kaçanın peşini bırakmaz
		return
	# chakrası biten jutsucu: araya mesafe koyup chakra toplar (oyuncuyla aynı kural); dibindeyse önce geri sıçrar
	if chg_cd <= 0.0 and _is_ninja() and not has_status("sealed"):
		# en ucuz teknik bedeli 2 sn'de bir hesaplanır (eskiden her fizik karesinde tüm liste süzülüp bedeller yeniden çıkarılıyordu:
		# 30 kişilik savaşta kovalamacanın en pahalı satırı)
		var nowc = Game.now()
		if nowc >= _mincost_t:
			_mincost_t = nowc + 2.0
			_mincost = (arch.get("jutsu", []) as Array).filter(func(id): return Data.jutsu.has(id) and not LazyFx.g("Stats").is_taijutsu(Data.jutsu[id])).map(func(id): return jutsu_cost(id))
		var costs: Array = _mincost
		# kanon: chakrası azalan ninja dövüşün ortasında durup yoğurmaz, taijutsu / aletle sürdürür; toplamayı ancak rakip
		# uzaktayken (14 m+) ya da yakalanmışken (yerde, sersem, kendi tekniğinde) yapar. Ölçüm (2026-11-16): eskiden rakip
		# 4 m ötedeyken bile toplayıp dövüşün %16-23'ünü duruyordu.
		if not costs.is_empty() and chakra < float(costs.min()):
			if d > 14.0 or (d > 3.6 and Combat.caught(target, self)):
				_charge_begin()
				return
	# menzilli: jutsu ya da kunai
	# jutsu kullanan düşman: uzaktan ve sık atar, yakında da arada bir (eskiden 5-24 m, %30)
	var jl: Array = arch.get("jutsu", [])
	var far_ok = (d > 4.0 or elevated) and d < 100.0   # oyuncuyla aynı uzak menzil çarpanı (eskiden 42 m)   # yüksekteki hedefe dibinden de atar
	var near_ok = d <= 4.0 and not jl.is_empty() and randf() < (0.55 if (has_meta("kage_of") or has_meta("elite_boss")) else 1.0)   # jutsusu olan ninja dibinde de jutsu atar
	if (far_ok or near_ok) and ranged_cd <= 0.0 and randf() < 0.8:
		ranged_cd = randf_range(1.6, 3.2) / (float(arch["aggr"]) * (1.0 + skill) * (1.0 + gap * 0.6))   # usta ninja daha sık jutsu atar; çok güçlüsü nefes aldırmaz
		# her jutsu oyuncudakiyle aynı bekleme süresine tabi (aynı dalga jutsusu 15 sn'de 6 kez gelmez)
		var nowj = Game.now()
		# jutsu arası (jgap) dolmadıysa aday süzülmez: sonuç zaten kullanılmıyordu (alet yolu aynen açık). Az önce şartı tutmayan
		# adaylar (_jfail_ids) kısa süre yeniden süzülmez; yeni hazır olan teknik hemen değerlendirilir
		var jf := _jfail_on()
		var ready = jl.filter(func(id): return nowj >= float(jcd.get(id, 0.0)) and not (jf and _jfail_ids.has(id))) if nowj >= jgap else []
		var ready0: Array = ready.duplicate()
		ready = ready.filter(func(id): return String(Data.jutsu.get(id, {}).get("need", "")) != "juin2" or buffs.has("juin2"))   # oyuncuyla aynı şart
		ready = ready.filter(func(id): return LazyFx.g("PathJutsu").gate_ok(self, String(id)) and LazyFx.g("CanonRules").block(self, String(id)) == "")   # kapı, Hiraishin işareti, Kirin fırtınası   # Sekiz Kapı: oyuncuyla aynı kapı şartı
		ready = ready.filter(func(id):   # kuyruklu canavar teknikleri: yalnız jinchūriki düşman (oyuncuyla aynı kanon şartı)
			var nd = String(Data.jutsu.get(id, {}).get("need", ""))
			if nd == "jin:any" or nd == "beast":
				return arch.has("beast")
			if nd.begins_with("jin:"):
				return String(arch.get("beast", "")) == nd.substr(4)
			if nd.begins_with("weapon:"):   # silaha özgü teknik: oyuncuyla aynı — o silahı taşımalı
				return String(look.get("weapon_r", "") if look is Dictionary else "") == nd.substr(7)
			if nd.begins_with("own:"):   # sahip olunan araç (Altı Yol hazineleri): oyuncuyla aynı
				return nd.substr(4) in (arch.get("owns", []) as Array)
			return true)
		ready = ready.filter(func(id): return String(Data.jutsu.get(id, {}).get("need", "")) != "raiton_modo" or buffs.has("raiton_chakura_modo"))
		ready = ready.filter(func(id): return int(LazyFx.g("Modes").POWER_NEED.get(id, 0)) <= level)   # modların Güç şartı oyuncuyla aynı
		# İzanagi / Izanami (kanon: her kullanım bir Sharingan gözünü karartır): ışığı kalan Sharingan / Mangekyō gözü şart,
		# açık İzanagi varken yeniden açılmaz — eskiden göz kararsa da bekleme bitince tekrar tekrar açılıyordu (oyuncu gözünü harcar)
		# Mangekyō teknikleri yalnız Mangekyō'lu ve kendi tarzındakiler (oyuncudaki Eyes.ms_allowed ile aynı tablo): Kamui tarzı
		# NPC Amaterasu, Itachi tarzı Kamui atmıyordu artık (2026-11-27)
		var eyk = int((get_meta("eyes", {}) as Dictionary).get("kind", 0))
		ready = ready.filter(func(id): return not Eyes.ms_tracked(String(id)) or (eyk in [4, 5] and _ms_ok(String(id))))
		# 2026-11-27 (kullanıcı: "nadiren ve ölüme yaklaşmadıkça atılmasın"): yalnız can %25 altında, seçimlerin %15'inde aday
		ready = ready.filter(func(id): return not String(id) in ["izanagi", "izanami"] or (int((get_meta("eyes", {}) as Dictionary).get("kind", 0)) in [1, 4, 5] and not has_meta("izanagi_until") and hp < max_hp * 0.25 and randf() < 0.15))
		ready = ready.filter(func(id): return String(Data.jutsu.get(id, {}).get("need", "")) != "senju_dna" or String(arch.get("clan", "")) == "senju" or bool(get_meta("senju_cells", false)))   # Hashirama hücresi: oyuncuyla aynı şart
		ready = ready.filter(func(id): return (String(Data.jutsu.get(id, {}).get("need", "")) != "senninka" or buffs.has("jugo_senninka") or buffs.has("jugo_senninka2")) and (String(Data.jutsu.get(id, {}).get("need", "")) != "senninka2" or buffs.has("jugo_senninka2")))   # Jūgo: oyuncuyla aynı şart
		ready = ready.filter(func(id): return (String(Data.jutsu.get(id, {}).get("need", "")) != "sototoro" or buffs.has("sototoro") or buffs.has("santoro")) and (String(Data.jutsu.get(id, {}).get("need", "")) != "santoro" or buffs.has("santoro")))   # Inuzuka: kurt biçimi şartı   # Raikage nintaijutsusu: önce Raiton Chakra Modu
		ready = ready.filter(func(id): return String(Data.jutsu.get(id, {}).get("need", "")) != "islak_zemin" or (target != null and is_instance_valid(target) and LazyFx.g("ClanMech").prepared_ground(target.global_position)))   # Jubaku Eisō: oyuncuyla aynı hazırlık şartı
		if Game.now() < float(get_meta("fuin_until", 0.0)):   # Fūin Fuda: oyuncuyla aynı Kuchiyose kilidi
			ready = ready.filter(func(id): return String(Data.jutsu.get(id, {}).get("category", "")) != "summoning" and not String(id).begins_with("kuchiyose"))
		if has_status("sealed"):   # tenketsu kapalı: chakra yoğrulamaz, yalnız taijutsu (oyuncuyla aynı kural)
			ready = ready.filter(func(id): return String(Data.jutsu.get(id, {}).get("category", "")) == "taijutsu")
		ready = ready.filter(func(id): return (stamina >= LazyFx.g("Stats").tai_stamina_cost(Data.jutsu.get(id, {}))) if LazyFx.g("Stats").is_taijutsu(Data.jutsu.get(id, {})) else chakra >= jutsu_cost(id))   # chakrası/staminası yetmeyen teknik atılmaz
		if ready.any(func(q): return String(Data.jutsu.get(q, {}).get("shape", "")) == "clone") and not ShadowClone.live_of(self).is_empty():
			ready = ready.filter(func(q): return String(Data.jutsu.get(q, {}).get("shape", "")) != "clone")   # klonu varken yenisi yok (oyuncu gibi birikmez)
		if ready.is_empty() and not ready0.is_empty():
			_jfail_mark(ready0, nowj)   # hazır görünen ama şartı tutmayan adaylar: her adımda yeniden süzülmesin
		if not ready.is_empty() and nowj >= jgap and randf() < 0.85 and _crowd_cast_ok():
			var pick = _pick_jutsu(ready)
			if LazyFx.g("Stats").is_taijutsu(Data.jutsu.get(pick, {})):
				stamina -= LazyFx.g("Stats").tai_stamina_cost(Data.jutsu.get(pick, {}))
				_stam_rest = 0.0
			else:
				chakra -= jutsu_cost(pick)
			jcd[pick] = nowj + Combat.jutsu_cd(Data.jutsu.get(pick, {})) * randf_range(1.0, 1.25) * Combat.shuri_cd(pick, LazyFx.g("Stats").npc_avg_mastery(level))   # aynı Güçteki oyuncunun shurikenjutsu karşılığı
			_jdmg[pick] = 0.0
			_jcast_t[pick] = nowj
			_jhold = 0.0
			var ca = CastAnim.play(self, pick, -1.0)   # mühür + atma koreografisi: oyuncuyla aynı süre (mühür sayısı ve ustalık)
			cast_release = clampf(ca.release_t * (LazyFx.g("Limbs").seal_mul(self, (Data.jutsu.get(pick, {}).get("seals", []) as Array).size()) if has_meta("limbs") else 1.0), 0.45, 3.6)   # tek kolla mühür yavaş (oyuncuyla aynı)
			jgap = nowj + cast_release + randf_range(2.5, 4.0) / (1.0 + skill * 1.5 + gap)   # usta ninja mühürü hızlı dizer: Güç 30 1.7-2.8 sn, Güç 80 1.3-2.1 sn
			set_meta("cast_id", pick)
			state = "cast"
			_cast_loco = ""
			Jutsu.jutsu_prep.emit(self, pick, cast_release)
			state_t = 0.0
			model.play("idle", 0.05)
			model.overlay.set_pose("seal", 1.0)
			Sfx.play("seal", global_position)
			return
		elif arch.get("tools", true) and _any_tool_ready():
			# aletler sınırsız, ama her aletin kendi 30 sn bekleme süresi var (oyuncuyla aynı); bazı ninjalar senbon kullanır
			var tk: String = _ready_tools().pick_random()
			tool_cd[tk] = Game.now() + PlayerCombat.TOOL_CD
			state = "throw"
			state_t = 0.0
			model.play("throw", 0.05, 1.6, true)
			var s = global_position + Vector3.UP * 1.4
			if tk in ["kunai", "shuriken"]:
				Sfx.play("throw_" + tk, s)
			var nn = 3 if tk in ["shuriken", "senbon", "togarashi_dama", "toge_dama"] and randf() < 0.5 else 1
			var aim = (target.global_position + Vector3.UP - s).normalized()
			if tk == "smoke":   # kanon: kendini örter; ayağının önüne atıp sıyrılır
				aim = (global_position + Vector3.UP * 0.2 + (target.global_position - global_position).normalized() * 2.0 - s).normalized()
			for i in nn:
				Projectile.tool(self, s, aim.rotated(Vector3.UP, deg_to_rad((i - (nn - 1) * 0.5) * 7.0)), tk, target)
			if tk == "smoke":
				state = "flee"
				state_t = 0.0
			return
	var kid = _keyed_id()
	var stop_d = 9.0 if kid in KEYED.RANGED else (LazyFx.g("FightingStyles").stop_dist(kid) if kid.begins_with("style_") else 1.6)   # uzun menzil silahı / tarz (Aburame böcek, Hōzuki su): uzakta durup atar
	if kid == "style_temel" or (kid != "" and KEYED.has(kid) and not (KEYED.steps(kid) as Array).is_empty() and (KEYED.steps(kid)[0] as Dictionary).has("eff")):
		stop_d = minf(stop_d, 0.35)   # (d gövde boşluğu) temaslı yumruk kombosu: ilk yumruğun değeceği yere kadar yürür (oyuncuyla aynı kural)
	if d > stop_d:
		# yakın dövüş sırası yoksa etrafında dolaş
		var sp: float = arch["speed"]
		if gap > 0.0 and d > 5.0:
			sp *= 1.0 + gap * 0.35   # çok güçlü: kaçanı hızlı kovalar
		var dir = v.normalized()
		# orta mesafeden atılma (usta ve saldırgan düşmanlar)
		if stop_d < 3.0 and d > 3.5 and d < 11.0 + gap * 4.0 and attack_cd <= 0.0 and (has_token or _tok_count() < _max_tokens()) and randf() < dt * (1.0 + skill * 3.0 + gap * 4.0) * arch["aggr"]:   # uzakçı tarz atılmaz
			_lunge()
			return
		var side_s = 1.0 if int(get_instance_id()) % 2 == 0 else -1.0
		if not has_token and _tok_count() >= _max_tokens() and d < 7.0:
			dir = dir.rotated(Vector3.UP, PI * 0.5 * side_s) * 0.6
			sp *= 0.6
		elif _is_ninja() and not (arch.get("jutsu", []) as Array).is_empty() and d > 5.0 and d < 16.0 and ranged_cd > 0.4 and skill > 0.3:
			# jutsucu: orta mesafede hedefin etrafında döner (yan adım), jutsu hazır olunca atar — dümdüz koşmaz
			dir = dir.rotated(Vector3.UP, PI * 0.42 * side_s * (1.0 if sin(Time.get_ticks_msec() * 0.001 + get_instance_id()) > -0.3 else -1.0))
		elif _is_ninja() and d > 6.0:
			# yaklaşırken zikzak (isabet almamak için)
			dir = dir.rotated(Vector3.UP, sin(Time.get_ticks_msec() * 0.003 + get_instance_id()) * 0.5 * skill)
		if _ledge_ahead(dir) and target.global_position.y > global_position.y - 2.0:
			dir = Vector3.ZERO   # dünyanın üstündeki katta (Kamui kütlesi, iç mekân) kenardan yarığa yürümez; hedef aşağıda değilse durur
		step_move(dir * sp, dt, false)
		model.play("run" if sp > 6 else "walk", 0.15, 1.1)
		if model.rotation.y != facing:
			model.rotation.y = facing
	elif stop_d >= 4.0 and d < stop_d * 0.55 and state == "chase":
		# uzakçı tarz (Aburame, Kamizuru, Sabaku, Hōzuki...): rakip dibine girince geri çekilip menzilini açar (animede yakına girmezler)
		var back = -v.normalized()
		back.y = 0.0
		step_move(back * float(arch["speed"]) * 0.8, dt, false)
		model.play("run", 0.15, 1.1)
		if model.rotation.y != facing:
			model.rotation.y = facing
	else:
		step_move(Vector3.ZERO, dt, false)
		model.play("idle", 0.2)
		# jutsusu hazır ninja yumruğa girmez: chakrası ve bekleme süresi dolmuş tekniği varsa (ve sıradaki jutsuya 1.2 sn'den az kaldıysa)
		# kombo başlatmak yerine mühüre geçer. Şartı tutmayan teknik yüzünden takılmasın diye en çok 1.5 sn bekler.
		var j_wait = jgap - nowr
		# az önce şartı tutmadığı görülen adaylar (kısa süre, durum değişince sıfırlanır) beklemeye yol açmaz: yumruğa girer
		var jfw := _jfail_on() if j_wait < 1.2 else false
		if _is_ninja() and j_wait < 1.2 and _jhold < 1.5 and not has_status("sealed") and jl.any(func(id): return nowr >= float(jcd.get(id, 0.0)) and not (jfw and _jfail_ids.has(id)) and not LazyFx.g("Stats").is_taijutsu(Data.jutsu.get(id, {})) and chakra >= jutsu_cost(id)):
			_jhold += dt
			ranged_cd = minf(ranged_cd, maxf(j_wait, 0.0))
			return
		if attack_cd <= 0.0 and (has_token or _tok_count() < _max_tokens()):
			_jhold = 0.0
			if not has_token:
				has_token = true
				_tok_add(1)
			combo_left = randi_range(2, 3 + int(skill * 3.0))
			state = "attack"
			Eyes.warn_attack(self)   # açık Sharingan hamleyi önceden görür (kırmızı iz)
			state_t = 0.0
			_swing()


## Teknik seçimi: rütbe ağırlıklı (S/A teknikleri, ustalık arttıkça daha sık) — eskiden düz rastgeleydi: Kage/S-rank
## en güçlü klan tekniğini bilse de zayıfları aynı sıklıkla atıyordu. Bekleme süreleri yine geçerli (aynı teknik art arda gelmez).
## Kalabalık teknik bütçesi (2026-12-03, hedef 100 kişilik savaş): 16+ dövüşçüde NPC'ler arası dövüşte sahnenin tamamında saniyede
## ~2.5 NPC tekniği (efekt düğümleri kare hızını belirliyordu); bütçe yoksa NPC yakın dövüş / alete döner. Oyuncuyla dövüşen muaf.
static var _cast_tok := 3.0
static var _cast_ms := 0
const CROWD_CAST_RATE := 2.5
static var _no_budget := OS.get_environment("CW_NOBUDGET") != ""
func _crowd_cast_ok() -> bool:
	if _no_budget or _crowd_n < 16 or target == Game.player or (Game.player != null and global_position.distance_squared_to(Game.player.global_position) < 144.0):
		return true
	var now := Time.get_ticks_msec()
	_cast_tok = minf(3.0, _cast_tok + (now - _cast_ms) * 0.001 * CROWD_CAST_RATE)
	_cast_ms = now
	if _cast_tok >= 1.0:
		_cast_tok -= 1.0
		return true
	return false


## Başarısız seçim hafızası: bekleme süresi / chakrası tamam görünen ama şartı tutmayan (ör. jinchūriki olmayanın canavar
## tekniği) adaylar kısa süre yeniden süzülmez. Eskiden "hazır" ön denetimi menzil sayacını sıfırlayıp aynı listeyi her
## adımda baştan süzüyordu (90 adımda 68 boş tarama). Rastgele adaylar (İzanagi / Izanami) hafızaya girmez; hedef, canavar,
## güçlendirme, göz, mühür / Fūin, silah değişince hafıza düşer. Yeni hazır olan teknik hemen değerlendirilir.
const JFAIL_RETRY := 0.75
var _jfail_until := 0.0
var _jfail_sig := 0
var _jfail_ids := {}
func _jfail_key() -> int:
	return hash([target.get_instance_id() if target != null and is_instance_valid(target) else 0, arch.has("beast"), buffs.size(),
		int((get_meta("eyes", {}) as Dictionary).get("kind", 0)), has_status("sealed"), Game.now() < float(get_meta("fuin_until", 0.0)),
		String(look.get("weapon_r", "")) if look is Dictionary else "", level])


func _jfail_on() -> bool:
	return Game.now() < _jfail_until and _jfail_key() == _jfail_sig


func _jfail_mark(ids: Array, now: float) -> void:
	if not _jfail_on():
		_jfail_ids.clear()
	for id in ids:
		if String(id) in ["izanagi", "izanami"]:
			continue
		# chakrası / staminası yetmediği için düşen aday hafızaya girmez: dolunca hemen denenir (eşik değişimi)
		var jd = Data.jutsu.get(id, {})
		if (stamina >= LazyFx.g("Stats").tai_stamina_cost(jd)) if LazyFx.g("Stats").is_taijutsu(jd) else chakra >= jutsu_cost(id):
			_jfail_ids[id] = true
	_jfail_until = now + JFAIL_RETRY
	_jfail_sig = _jfail_key()


func _pick_jutsu(ready: Array) -> String:
	if has_meta("force_jutsu") and String(get_meta("force_jutsu")) in ready:   # senaryo: bu teknik şimdi (ör. yetimin Gedō Mazō'su)
		var fj := String(get_meta("force_jutsu"))
		remove_meta("force_jutsu")
		return fj
	var total = 0.0
	var ws = []
	for id in ready:
		var r = float(RANK_I.get(String(Data.jutsu.get(id, {}).get("canon_rank", "C")), 2))
		var w = pow(1.0 + r, 1.0 + skill * 2.0)   # usta: S tekniği (r=5) zayıfa göre çok daha olası
		ws.append(w)
		total += w
	var x = randf() * total
	for i in ready.size():
		x -= ws[i]
		if x <= 0.0:
			return String(ready[i])
	return String(ready.back())


func _is_ninja() -> bool:
	return not String(arch.get("kind", "")) in ["bandit", "samurai"] and not arch.has("beast") and float(arch.get("size", 1.0)) < 2.0


func _ninja_leap(dir: Vector3, d: float) -> void:
	leap_cd = randf_range(1.8, 3.2) / maxf(0.4, float(arch.get("aggr", 0.5)) + skill * 0.5)
	var k = clampf(d / 60.0, 0.3, 1.0)
	velocity = dir * lerpf(24.0, 44.0, k) + Vector3.UP * lerpf(10.0, 15.0, k)
	_climb_on = false
	state = "leap"
	state_t = 0.0
	model.play("jump", 0.05, 1.5, true)
	model.overlay.set_pose("leap", 1.0)
	FX.dust(global_position, 0.8)
	Sfx.play("whoosh", global_position, 0.9, 0.6)


## Yükseğe sıçrama: hedefin yanına (biraz önüne) konacak balistik atlayış. Ninja tek sıçrayışta çıkar; haydut/samuray
## daha alçak zıplar (çok yüksekse duvara/kayaya tutunup ikinci kez dener — her denemede biraz daha yükselir).
func _climb_leap(dy: float) -> void:
	var ninja = _is_ninja()
	leap_cd = randf_range(0.8, 1.6) if ninja else randf_range(1.6, 2.6)
	var land = target.global_position - (target.global_position - global_position).normalized() * (target.radius + radius + 0.6)
	land.y = target.global_position.y
	var reach = dy + 1.2 if ninja else minf(dy + 1.0, 6.0)
	var g := 32.0
	var vy = sqrt(2.0 * g * reach)
	var fall = maxf(0.0, reach - dy)
	var t = vy / g + sqrt(2.0 * fall / g)
	var hz = land - global_position
	hz.y = 0.0
	velocity = hz / maxf(0.35, t) + Vector3.UP * vy
	_climb_on = true
	_climb_land = land
	state = "leap"
	state_t = 0.0
	grounded = false
	facing = atan2(-hz.x, -hz.z) if hz.length() > 0.1 else facing
	model.rotation.y = facing
	model.play("jump", 0.05, 1.5, true)
	model.overlay.set_pose("leap", 1.0)
	FX.dust(global_position, 0.6)
	Sfx.play("whoosh", global_position, 0.8, 0.5)


## Aynı anda yakın dövüşe girebilen düşman sayısı (eskiden 2: kalabalık bile sırayla bekliyordu)
func _tok_count() -> int:
	return int(_tok.get(target.get_instance_id(), 0)) if target != null and is_instance_valid(target) else 0


func _tok_add(n: int) -> void:
	if n > 0:
		_tok_key = target.get_instance_id() if target != null and is_instance_valid(target) else 0
	var v = maxi(0, int(_tok.get(_tok_key, 0)) + n)
	if v == 0:
		_tok.erase(_tok_key)
	else:
		_tok[_tok_key] = v


func _max_tokens() -> int:
	return 3 if skill < 0.6 else 5


func _beast_tech(d: float) -> void:
	var bid: String = arch["beast"]
	var key = LazyFx.g("BijuuArts").pick_key(bid, d, 1.0)
	if key == "byoen_hoka":
		return   # kanon: Byōen Hōka yalnız Matatabi'ye tam dönüşmüşken (insan hâlindeki kaftanlı jinchūriki atamaz)
	if key == "" or target == null:
		return
	state = "recover"
	state_t = 0.0
	model.play("throw", 0.05, 1.4, true)
	var col: Color = LazyFx.g("BeastModels").INFO[bid]["chakra"]
	LazyFx.g("BijuuArts").use(self, bid, key, {"s": 1.15, "dmg": 16.0 * power, "from": global_position + Vector3.UP * 1.4 + face_dir(), "aim": target.global_position + Vector3.UP,
		"tgt": target, "col": col})
	Combat.popup_text(global_position + Vector3.UP * (height + 1.2), String(LazyFx.g("BijuuArts").tech(bid, key).get("name", "")), col.lightened(0.3))


## Haritadan silinirken (uzaklaşınca, görev bitince) saldırı sırasını geri bırak — yoksa sayaç dolu kalıp
## bütün düşmanlar saldırmadan etrafında dolaşıyordu (pasif düşman hatası)
func _exit_tree() -> void:
	if has_token:
		has_token = false
		_tok_add(-1)


var _step_ph := -1.0


## Yakındaki (25 m) düşmanın ayak sesleri: animasyonda ayak yere bastığında
func _footsteps(_dt: float) -> void:
	if model == null or not grounded or Game.player == null or global_position.distance_to(Game.player.global_position) > 25.0:
		_step_ph = -1.0
		return
	if model.footstep_cross(_step_ph):
		Game.play_step(global_position, randf_range(0.88, 1.05), 0.2)
		LazyFx.g("GroundMarks").step(self, false)   # kumda/karda iz (oyuncuyla aynı)
	_step_ph = model.anim_progress() if model.current in CharacterModel.FOOT_PHASES else -1.0


## Dünyanın üstündeki katta (Kamui boyutu, iç mekân) önündeki adım bir uçurum mu (2.5 m'den derin düşüş). Arazide hep false.
## 0.2 sn önbellekli (her karede ışın atmasın)
var _ledge_t := 0.0
var _ledge_v := false
func _ledge_ahead(dir: Vector3) -> bool:
	if dir.length_squared() < 0.0001 or global_position.y - _ground_here() < 30.0:
		return false
	var now = Game.now()
	if now < _ledge_t:
		return _ledge_v
	_ledge_t = now + 0.2
	var ahead = global_position + dir.normalized() * 1.3
	var fl = Game.jutsu_floor_at(Vector3(ahead.x, global_position.y + 1.0, ahead.z))
	_ledge_v = global_position.y - fl.y > 2.5
	return _ledge_v


## Zemin: iç mekânda (mağara/in, dünyanın çok üstünde) arazi değil bulunduğu kat
func _floor_y(x: float, z: float) -> float:
	var g = Game.ground_height(x, z)
	return global_position.y if global_position.y - g > 30.0 else g


## Kombo temaslı mı (ölçülmüş gövde mekaniği: uzuv rakibe değince isabet) — yaklaşma vuruş boyuna kadar
func _contact_combo() -> bool:
	var kid := String(_keyed_id())
	if kid == "style_temel":
		return true
	if kid == "" or not KEYED.has(kid):
		return false
	var st: Array = KEYED.steps(kid)
	return not st.is_empty() and (st[0] as Dictionary).has("eff")


## Atılma saldırısı: orta mesafeden hedefe chakra adımıyla yaklaşıp kombo başlatır
func _lunge() -> void:
	var v = target.global_position - global_position
	v.y = 0
	var to = target.global_position - v.normalized() * (target.radius + radius + (0.3 if _contact_combo() else 1.0))   # temaslı kombo: değeceği yere
	to.y = _floor_y(to.x, to.z)
	FX.speed_lines(global_position + Vector3.UP, v.normalized())
	FX.smoke_puff(global_position + Vector3.UP * 0.3, 0.5, 6)
	global_position = to
	facing = atan2(-v.x, -v.z)
	if not has_token:
		has_token = true
		_tok_add(1)
	combo_left = randi_range(2, 3 + int(skill * 3.0))
	state = "attack"
	Eyes.warn_attack(self)   # açık Sharingan hamleyi önceden görür (kırmızı iz)
	state_t = 0.0
	_swing()


## Elle yapılmış anahtar kombolu silahlar: oyuncuyla AYNI kayıt (combat/keyed_combos.gd) — yeni silah oraya eklenince düşman da kullanır
const KEYED = preload("res://scripts/combat/keyed_combos.gd")
var key_i := 0          # bu saldırı dizisindeki kombo adımı
var key_step := {}      # oynayan adım: {hit, len, two, i}


const OMORI = preload("res://scripts/combat/omori.gd")
const AmagasaFX = preload("res://scripts/combat/fx/amagasa_fx.gd")
const TateFX = preload("res://scripts/combat/fx/tate_fx.gd")
const ChakuraYoroiFX = preload("res://scripts/combat/fx/chakura_yoroi_fx.gd")
const HirakiTateFX = preload("res://scripts/combat/fx/hiraki_tate_fx.gd")
const NunoFX = preload("res://scripts/combat/fx/nuno_maki_fx.gd")
const KusariFundoFX = preload("res://scripts/combat/fx/kusari_fundo_fx.gd")
## Silah dövüşte elde, sakinleşince kınında (oyuncuyla aynı çekme / kınlama hareketi)
var _calm_t := 0.0
func _update_drawn(dt: float) -> void:
	if not (model is CharacterModel) or not model.has_weapon():
		return
	var foe_ok = target != null and is_instance_valid(target)
	var pl = Game.player
	var seen = pl != null and global_position.distance_to(pl.global_position) < 40.0
	if state != "idle" or foe_ok:
		_calm_t = 0.0
		if not model.drawn:
			# rakip dibindeyse kol hareketi vuruşu kesmesin: silah doğrudan ele gelir
			model.set_drawn(true, seen and not (foe_ok and global_position.distance_to(target.global_position) < 3.0))
	elif model.drawn:
		_calm_t += dt
		if _calm_t >= 4.0:
			model.set_drawn(false, seen)


var _kid_c := ""
var _kid_t := -1.0
var _kid_storm := false
## Dövüş tarzı / silah anahtarı: 0,5 sn önbellekli (her fizik karesinde klan, silah ve soy tabloları taranıyordu)
func _keyed_id() -> String:
	var nowk = Game.now()
	if nowk < _kid_t and _kid_storm == Combat.storm:
		return _kid_c
	_kid_t = nowk + 0.5
	_kid_storm = Combat.storm
	_kid_c = _keyed_id1()
	return _kid_c


func _keyed_id1() -> String:
	var k = _keyed_id0()
	# arena kuralları: silahsız, tarzsız düşman da oyuncunun temel kombosunu (aynı el yapımı hareketler) kullanır
	if k == "" and Combat.storm and model != null and model.get("overlay") != null and float(arch.get("size", 1.0)) < 2.0 and not arch.has("beast") and look is Dictionary and (look.get("weapon_r") == null or String(look.get("weapon_r", "")) == ""):
		return "style_temel"
	return k


func _keyed_id0() -> String:
	var wid = look.get("weapon_r") if look is Dictionary else null
	if (wid == null or String(wid) == "") and model != null and arch is Dictionary:
		var mk = LazyFx.g("Modes").npc_style(self)   # açık modun kendi kombosu (oyuncuyla aynı tablo)
		if mk != "" and KEYED.has(mk):
			return mk
		if int(arch.get("level", 99)) < LazyFx.g("FightingStyles").WAKE_POWER:
			return ""   # oyuncuyla aynı kural: klan / kan soyu tarzı Güç 10'da uyanır (zayıf genin temel taijutsu dövüşür)
		var ck = LazyFx.g("FightingStyles").npc_key(String(arch.get("clan", "")), arch.get("jutsu", []) if arch.get("jutsu") is Array else [])   # silahsız klanlı düşman: klanın dövüş tarzı (oyuncuyla aynı kombo)
		if ck == "":   # klansız kekkei genkai (Ranton/Yōton/Bakuton/Shakuton/Shōton/Jinton/Mokuton): oyuncu soyuyla aynı tarz
			ck = LazyFx.g("FightingStyles").npc_kg_key(String(element), arch.get("jutsu", []) if arch.get("jutsu") is Array else [])
		return ck
	var skin = String(look.get("weapon_skin_r", "")) if look is Dictionary else ""
	if model != null and not model.weapons.is_empty() and model.drawn:
		# silah duruşunun kendi kombosu (kılıçta ters tutuş / iki elle): oyuncuyla aynı
		for sid in [skin, LazyFx.g("Gear").base_id(String(wid))]:
			var sw := WeaponStance.combo_id(String(sid), wstance) if String(sid) != "" else ""
			if sw != "" and sw != String(sid) and KEYED.has(sw):
				return sw
	if skin != "" and KEYED.has(skin) and model != null and not model.weapons.is_empty() and model.drawn:
		return skin   # kendi kombosu olan özel silah (Hakkō Chakura Tō): oyuncuyla aynı kombo
	if wid == null or not KEYED.has(LazyFx.g("Gear").base_id(String(wid))) or model == null or model.weapons.is_empty() or not model.drawn:
		return ""
	return LazyFx.g("Gear").base_id(String(wid))


## Silah duruşu seçimi (oyuncunun duruş tuşuyla aynı etkiler): 5 sn'de bir; rakip blokta -> Ağır (bloğu kırar),
## rakibin canı az -> Hafif (hızlı bitirir), yoksa kişiliğine göre (kimliğinden sabit)
func _ws_think(dt: float) -> void:
	_ws_t -= dt
	if _ws_t > 0.0 or model == null:
		return
	_ws_t = 5.0
	var bare = (look.get("weapon_r") if look is Dictionary else null) in [null, ""]
	if bare or target == null or not is_instance_valid(target):
		if bare:
			wstance = "orta"
		model.wstance = wstance
		return
	var fg := false
	if target is Player:
		fg = target.combat != null and String(target.combat.action) == "guard"
	elif target.get("guarding") != null:
		fg = bool(target.get("guarding"))
	var fl := target.get("hp") != null and target.get("max_hp") != null and float(target.max_hp) > 0.0 and float(target.hp) / float(target.max_hp) < 0.3
	var nst := WeaponStance.ai_pick(int(get_instance_id() % 997), fg, fl)
	# kendi kanon kombosu olan özel silah (Shibuki patlaması, Samehada emişi...): gücü Orta duruştaki kendi kombosunda;
	# usta takım arkadaşı / düşman onu bırakıp etkisiz Hafif / Ağır diziye geçmiyordu (Discord: "Shibuki patlamıyor")
	var wbase := String(LazyFx.g("Gear").base_id(String(look.get("weapon_r", ""))))
	if KEYED.TABLE.has(wbase) and wbase in LazyFx.g("Gear").LEGENDARY:
		nst = "orta"
	if nst != wstance:
		wstance = nst
		_kid_t = -1.0   # kombo kimliği yeniden seçilsin
	model.wstance = wstance


## Silahın kendi kombo adımını oynat (oyuncunun animasyonu): süre ve vuruş anı anahtarlardan; iki elli adımda sol el sapta
func _swing_keyed(wid: String) -> void:
	var st: Array = KEYED.steps(wid)
	var i = key_i % st.size()
	key_i += 1
	var ks: Dictionary = st[i]
	var spd = KEYED.speed(wid) * (1.0 + skill * 0.15) * (1.0 if wid.begins_with("style_") else WeaponStance.spd(wstance))
	model.overlay.key_mass = KEYED.mass(wid)
	model.overlay.play_keys(ks, spd)
	KEYED.on_start(wid, i, self)   # oyuncuyla aynı adım başı etkileri (sıçrama, Samehada açılması)
	key_step = {"ks": ks, "hit": float(ks["hit"]) / spd, "len": float(ks["len"]) / spd, "chain": float(ks.get("chain", ks["len"])) / spd, "two": bool(ks.get("two", false)), "i": i, "id": wid,
		"extra": (ks.get("extra_hits", []) as Array).map(func(x): return float(x) / spd), "extra_r": float(ks.get("extra_radius", 2.5)), "extra_done": 0}
	var rig: WeaponRig = model.rig
	if rig and not model.weapons.is_empty():
		var wn: Node3D = model.weapons[0]["node"]
		rig.two_hand_node = wn
		rig.two_hand_off = KEYED.two_off(wid)
		var otw = get_meta("two_tw") if has_meta("two_tw") else null   # varsayılan null "değer yok" sayılıp hata yazıyordu
		if otw is Tween and (otw as Tween).is_valid():
			(otw as Tween).kill()   # önceki adımın bırakışı yeni adımda eli saptan koparmasın (oyuncuyla aynı)
		var tw = model.create_tween()
		set_meta("two_tw", tw)
		tw.tween_property(rig, "two_hand_w", 1.0 if key_step["two"] else 0.0, 0.08)
		if key_step["two"]:
			tw.tween_interval(maxf(0.1, float(key_step["len"]) + 0.05))
			tw.tween_property(rig, "two_hand_w", 0.0, 0.12)
	model.flash(0.25)
	set_meta("swung", false)


## Bekleme süresi dolmuş aletler (düşmanın taşıdıkları: kunai, shuriken; Kiri/Oto/kaçaklar senbon da)
## Hazır alet var mı (tam liste ancak kunai / shuriken / senbon beklemedeyse taranır; sonuç _ready_tools().size() > 0 ile aynı)
func _any_tool_ready() -> bool:
	var now = Game.now()
	for k in (["kunai", "shuriken"] + (["senbon"] if String(arch.get("kind", "")) in ["kiri", "oto", "rogue"] else [])):
		if now >= float(tool_cd.get(k, 0.0)):
			return true
	return _ready_tools().size() > 0


func _ready_tools() -> Array:
	var now = Game.now()
	var kinds = ["kunai", "shuriken"] + (["senbon"] if String(arch.get("kind", "")) in ["kiri", "oto", "rogue"] else [])
	kinds += load("res://scripts/combat/fx/alet_kit.gd").ai_tools(self)
	return kinds.filter(func(k): return now >= float(tool_cd.get(k, 0.0)))


func _swing() -> void:
	swings += 1
	if e_branch != "":
		_swing_branch()
		return
	var kw = _keyed_id()
	if kw != "":
		_swing_keyed(kw)
		return
	key_step = {}
	var anims = ["jab", "cross", "slash_a", "hook"] if arch.get("kind") != "samurai" and arch.get("kind_anim", "") != "sword" else ["slash_a", "slash_b", "slash_c"]
	model.play(anims.pick_random(), 0.05, 1.3 + skill * 0.45, true)
	model.flash(0.25)  # saldırı öncesi küçük uyarı
	set_meta("swung", false)


func _attack(dt: float) -> void:
	if target == null or not is_instance_valid(target):
		_end_attack()
		return
	if e_branch == "air":   # havada rakibin hizasında kalır (oyuncuyla aynı)
		velocity.y = clampf((target.global_position.y - global_position.y) * 8.0, -10.0, 14.0)
	var v = target.global_position - global_position
	v.y = 0
	facing = lerp_angle(facing, atan2(-v.x, -v.z), minf(1.0, dt * 10.0))
	if not key_step.is_empty():
		var close = target != null and is_instance_valid(target) and target.global_position.distance_to(global_position) < radius + 1.3
		var cst: float = Combat.contact_stand(model, key_step.get("ks"), radius)
		if cst >= 0.0 and target != null and is_instance_valid(target):
			# ölçülmüş vuruş: yumruk / ayak tam gövdeye değecek boşluğa sokulur (oyuncuyla aynı kural)
			var trad = target.get("radius")
			var gap: float = target.global_position.distance_to(global_position) - (float(trad) if trad != null else 0.4) - radius
			var lv := 0.0
			if state_t < float(key_step["hit"]) + (0.0 if get_meta("swung") else 0.1) and gap > cst + 0.05 and gap < cst + 0.6:
				lv = minf(3.0, (gap - cst) / maxf(0.05, float(key_step["hit"]) - state_t))
			step_move(model.overlay.root_vel_m + face_dir() * lv, dt, false)
		else:
			step_move((Vector3.ZERO if close else model.overlay.root_vel) + model.overlay.root_vel_m + face_dir() * (1.5 if state_t < 0.15 and not close else 0.0), dt, false)   # adımla ilerleme (oyuncuyla aynı; hedefe değince durur)
	else:
		step_move(face_dir() * (3.0 if state_t < 0.2 else 0.0), dt, false)
	if not key_step.is_empty():
		_attack_keyed()
		return
	if not get_meta("swung") and state_t > 0.28 / (1.0 + skill * 0.35):
		set_meta("swung", true)
		var rch: float = buff_mod("reach")   # erim buff'ı oyuncuyla aynı (Tenrō Kaken, Bubun Baika...)
		var pt = global_position + Vector3.UP * 1.1 + face_dir() * (radius + 0.9 * rch)
		var heavy = combo_left == 1 and randf() < 0.5
		var wpn = LazyFx.g("Gear").weapon_of(self)   # oyuncuyla aynı kural: silahın kendi vuruş hasarı
		var base_hit = float(wpn.get("hit", 4.5)) if wpn.get("style", "fist") != "fist" else 4.5
		var hits = Combat.hit_sphere(self, pt, 0.9 * rch, {"dmg": base_hit * (1.0 if not heavy else 1.8) * power * buff_mod("melee"), "knock": 3.0 if not heavy else 10.0,
			"launch": 0.0 if not heavy else 4.0, "kind": "heavy" if heavy else "light", "hitstop": 0.04, "melee": true})
		if String(wpn.get("special", "")) == "drain":
			for h in hits:   # Samehada: vurduğunun chakrasını emer
				if h is Player:
					h.chakra = maxf(0.0, h.chakra - 6.0)
					Combat.popup_text(h.global_position + Vector3.UP * 2.0, "Chakra emildi -6", Color(0.5, 0.75, 1.0))
				elif "chakra" in h:
					h.chakra = maxf(0.0, float(h.chakra) - 6.0)
				if h.has_method("apply_status"):
					h.apply_status("slow", 1.5)
		var armed = look is Dictionary and look.get("weapon_r") != null and String(look.get("weapon_r", "")) != ""
		Sfx.play("swing_sword" if armed else "whoosh", global_position + Vector3.UP, randf_range(0.92, 1.1), 0.6)
		Combat.punch_fist(model, "style_juken" if String(arch.get("clan", "")) == "hyuga" else "", armed, 0.5)   # düşman da yumruk sıkar (Hyūga avuç)
		if not hits.is_empty():
			_combo_landed(0.8 if heavy else 0.3)
			FX.hit_spark(pt, Color(1, 0.6, 0.4), 0.8)
			Sfx.play("hit_sword" if armed else "punch", pt, randf_range(0.92, 1.08))
	if state_t > 0.6 / (1.0 + skill * 0.35):
		combo_left -= 1
		if combo_left > 0:
			state_t = 0.0
			_swing()
		else:
			_end_attack()


## Anahtar kombolu silah: vuruş anı ve menzil silaha göre; tırpan adımlarının etkileri oyuncununkiyle aynı
func _attack_keyed() -> void:
	# ek darbeler (Samehada rendesi vb.): oyuncuyla aynı — çevrede hafif, savurmasız
	var xh: Array = key_step.get("extra", [])
	if not xh.is_empty() and not key_step.has("extra_done"):
		key_step = key_step.duplicate()   # salt okunur adım sözlüğü: sayaç yazılamıyordu (her vuruşta betik hatası)
		key_step["extra_done"] = 0
	while not xh.is_empty() and int(key_step.get("extra_done", 0)) < xh.size() and state_t >= float(xh[int(key_step["extra_done"])]):
		key_step["extra_done"] = int(key_step["extra_done"]) + 1
		var w0 = LazyFx.g("Gear").weapon_of(self)
		Combat.hit_sphere(self, global_position + Vector3.UP * 0.9, float(key_step["extra_r"]),
			{"dmg": float(w0.get("hit", 4.5)) * power * buff_mod("melee") * 0.35, "knock": 1.0, "launch": 0.0, "kind": "light", "hitstop": 0.03, "melee": true})
	# TEMAS: ölçülmüş vuruşta isabet vuran uzuv gövdeye değdiği karede (oyuncuyla aynı pencere)
	var cpt: Vector3 = Combat.contact_pt(model, key_step.get("ks"))
	var fire: bool = not get_meta("swung") and state_t >= float(key_step["hit"])
	if cpt != Vector3.INF and not get_meta("swung"):
		fire = (state_t >= float(key_step["hit"]) - 0.06 and Combat.touching(self, cpt, Combat.CONTACT_R)) or state_t >= float(key_step["hit"]) + 0.1
	if fire:
		set_meta("swung", true)
		var wpn = LazyFx.g("Gear").weapon_of(self)
		var reach = 1.3 + float(wpn.get("reach", 0.0))
		var i = int(key_step["i"])
		var wid = String(key_step["id"])
		var wsn := "orta" if wid.begins_with("style_") else WeaponStance.valid(wstance)
		var dmg = float(wpn.get("hit", 4.5)) * power * buff_mod("melee") * (1.5 if i >= 5 else 1.0) * WeaponStance.dmg(wsn)
		var info = {"dmg": dmg, "knock": 3.0, "launch": 0.0, "kind": "light", "hitstop": 0.05, "melee": true, "wst": wsn}
		var km: Dictionary = KEYED.mods(wid, i)   # oyuncuyla AYNI adım değiştiricileri
		if km.is_empty() and i >= 5:
			km = {"knock": 10.0, "launch": 4.0, "heavy": true}
		for mk in ["knock", "launch", "stun", "element"]:
			if km.has(mk):
				info[mk] = km[mk]
		info["knock"] = float(info["knock"]) * WeaponStance.knock(wsn)
		if km.get("heavy", false) or (wsn == "agir" and i >= 4):
			info["kind"] = "heavy"   # Ağır duruş: son iki vuruş yere serer (oyuncuyla aynı)
		reach += float(km.get("reach_add", 0.0))
		if Combat.storm and i < 5 and combo_left > 1 and float(info.get("launch", 0.0)) > 5.0:
			info["launch"] = 5.0   # kombonun ortasında rakip erişilemeyecek kadar yükselmez (oyuncuyla aynı)
		var mv: Dictionary = key_step.get("mv", {})
		if not mv.is_empty():   # kombo dalı adımı: değerler oyuncununkiyle aynı tablodan
			km = {"heavy": bool(mv.get("heavy", false))}
			dmg = float(wpn.get("hit", 4.5)) * power * buff_mod("melee") * float(mv["dmg"]) / 4.2
			info = {"dmg": dmg, "knock": float(mv["knock"]), "launch": float(mv.get("launch", 0.0)), "kind": "heavy" if mv.get("heavy", false) else "light", "hitstop": 0.06, "melee": true}
			if mv.has("float") or mv.has("spike"):
				info.merge({"force_down": true, "juggle": true, "kind": "heavy", "launch": 3.0}, true)
			if mv.get("down", false):
				info["force_down"] = true
			if mv.has("spike") or mv.get("down", false):
				info["hard_down"] = true
			reach = float(mv["reach"])
		else:
			KEYED.on_strike(wid, i, self, dmg)   # zemin/patlama/uçan kâğıt: oyuncuyla aynı
		var pt = global_position + Vector3.UP * 1.1 + face_dir() * (radius + reach * 0.6)
		if Combat.storm and target != null and is_instance_valid(target):
			pt.y += clampf(target.global_position.y - global_position.y, -0.5, 1.4)   # havadaki / yerdeki rakibe nişan (oyuncuyla aynı)
		if cpt != Vector3.INF:
			pt = cpt
		var hits = [] if km.get("shot", false) else Combat.hit_sphere(self, pt, Combat.CONTACT_R * buff_mod("reach") if cpt != Vector3.INF else reach * 0.65, info)
		for h in hits:
			if mv.has("spike") and "velocity" in h:   # yere çakma
				h.velocity = face_dir() * 3.0 + Vector3.DOWN * float(mv["spike"])
			if not mv.is_empty():
				continue
			KEYED.on_target(wid, i, self, h)   # kanca çekişi vb.
			if String(km.get("special", wpn.get("special", ""))) == "drain":
				if "chakra" in h:
					h.chakra = maxf(0.0, float(h.chakra) - 6.0)
				if h.has_method("apply_status"):
					h.apply_status("slow", 1.5)
		var bare = wid == "style_temel" or wid in CharacterModel.ARM_WEAR   # çıplak el / kolluk: kılıç sesi değil
		var kick_now: bool = key_step.get("ks") is Dictionary and String((key_step["ks"] as Dictionary).get("eff", "")).begins_with("ank")
		if not km.get("shot", false) and bare and kick_now:   # tekme (ayakla vuruş): oyuncuyla aynı tok bacak savuruşu
			Sfx.play("swing_staff", global_position + Vector3.UP, randf_range(0.7, 0.8), 0.4)
		elif not km.get("shot", false):
			Sfx.play("whoosh" if bare else "swing_sword", global_position + Vector3.UP, randf_range(0.85, 1.0), 0.6)
		if not hits.is_empty():
			set_meta("br_landed", true)
			_combo_landed(0.8 if km.get("heavy", false) else 0.3)
			FX.hit_spark(pt, Color(1, 0.6, 0.4), 1.0)
			Sfx.play("punch" if bare else "hit_heavy_weapon" if wid in ["uc_tirpan", "samehada", "gunbai", "shibuki"] else "hit_sword", pt, randf_range(0.92, 1.08))
	if key_step.is_empty():   # vuruşun karşılığında kesildi (kombo kırma patlaması)
		return
	# ölçülmüş adım: kombo sürecekse vuran uzuv korumaya dönünce (zincir noktası) sıradaki vuruş (oyuncuyla aynı kural)
	if state_t >= float(key_step["len"]) or ((combo_left > 1 or key_step.has("mv")) and state_t >= float(key_step.get("chain", 99.0))):
		if Combat.storm and _branch_next():
			return
		combo_left -= 1
		if combo_left > 0:
			state_t = 0.0
			_swing()
		else:
			_end_attack()


## Kombo dalı (oyuncuyla aynı kural ve hareketler): kombosu isabet ediyorsa usta düşman üçüncü vuruştan sonra rakibi havaya kaldırıp
## havada sürdürür ya da yere serer (sırayla, zar yok). true: yeni adım başladı
func _branch_next() -> bool:
	var hit_ok: bool = get_meta("br_landed", false)
	set_meta("br_landed", false)
	if e_branch == "":
		if hit_ok and skill > 0.35 and int(key_step.get("i", 0)) >= 2 and int(key_step.get("i", 0)) < 5 and grounded and not String(key_step.get("id", "")) in KEYED.RANGED:
			e_style = String(key_step.get("id", ""))
			e_armed = not e_style.begins_with("style_")   # silahlı düşman dalı silahıyla oynar (oyuncuyla aynı hareketler)
			_br_n += 1
			e_branch = "down"   # hava kombosu kaldırıldı: yalnız yere serme dalı (oyuncuyla aynı)
			e_bstep = 0
			state_t = 0.0
			_swing()
			return true
		return false
	if e_branch == "up" and hit_ok:
		e_branch = "air"
		e_bstep = 0
		velocity.y = 14.0
		state_t = 0.0
		_swing()
		return true
	if e_branch != "up" and e_bstep < SM.moves(e_branch, e_armed, e_style).size() - 1:
		e_bstep += 1
		state_t = 0.0
		_swing()
		return true
	e_branch = ""
	combo_left = 0
	_end_attack()
	return true


func _swing_branch() -> void:
	var ms: Array = SM.moves(e_branch, e_armed, e_style)
	var mv: Dictionary = ms[clampi(e_bstep, 0, ms.size() - 1)]
	var spd = 1.0 + skill * 0.15
	model.overlay.play_keys(mv, spd)
	key_step = {"hit": float(mv["hit"]) / spd, "len": float(mv["len"]) / spd, "two": false, "i": 0, "id": e_style if e_style.begins_with("style_") else "style_temel", "extra": [], "extra_r": 2.5, "extra_done": 0, "mv": mv, "ks": mv}
	if mv.has("chain") and e_branch != "up" and e_bstep < ms.size() - 1:   # ölçülmüş dal adımı: sıradaki dal vuruşu zincir noktasında (oyuncuyla aynı)
		key_step["chain"] = float(mv["chain"]) / spd
	model.flash(0.25)
	set_meta("swung", false)


## İsabetli vuruş (oyuncuyla aynı kural): bekleyen jutsuların süresinden düşer, kombo bitince jutsuya geçilebilir
func _combo_landed(s: float) -> void:
	if not Combat.storm:
		return
	set_meta("combo_landed", true)
	for k in jcd.keys():
		jcd[k] = float(jcd[k]) - s


func _end_attack() -> void:
	e_branch = ""
	if has_meta("combo_landed"):   # kombodan jutsuya geçiş
		remove_meta("combo_landed")
		ranged_cd = 0.0
		jgap = minf(jgap, Game.now())
	if not key_step.is_empty():
		key_step = {}
		key_i = 0
		if model:
			model.overlay.stop_keys()
	state = "recover"
	state_t = 0.0
	attack_cd = randf_range(0.35, 1.1) / arch["aggr"] / (1.0 + skill)
	if has_token:
		has_token = false
		_tok_add(-1)


## Can barı: düşmansa ve (hasar almışsa ya da sana saldırıyorsa) görünür; rengi sana göre tehlikesini söyler
## (kırmızı = çok güçlü, turuncu = güçlü, sarı = denk, gri-yeşil = zayıf) — eskiden yalnız boss/olay düşmanlarında bar vardı,
## sıradan düşmanın senden 20-100 seviye güçlü olabildiği görünmüyordu
var _bar_f := -1.0
var _bar_l := -1.0
var _bar_ct := 0.0
var _bar_c := Color(0, 0, 0, 0)
## Stats.npc_chakra_mastery yalnız seviyeye bağlı: seviye değişince yeniden hesaplanır (her fizik karesinde pow + betik araması yapılıyordu)
var _cached_chakra_lv := -INF
var _cached_chakra_mastery := 0.0
func _npc_chakra_mastery_cached() -> float:
	var lv := float(level)
	if lv != _cached_chakra_lv:
		_cached_chakra_lv = lv
		_cached_chakra_mastery = float(LazyFx.g("Stats").npc_chakra_mastery(lv))
	return _cached_chakra_mastery


func _update_hp_bar(dt: float, pl: Node3D) -> void:
	if hp_bar == null:
		return
	var hostile = String(team) not in ["player", "neutral"] and not has_meta("teammate")
	var d = global_position.distance_to(pl.global_position)
	var engaged = hp < max_hp - 0.5 or (target == pl and state in ["chase", "attack", "cast", "ranged", "guard", "dodge"])
	if engaged:
		_bar_t = 6.0
	_bar_t -= dt
	var show = hostile and not dead and d < 32.0 and _bar_t > 0.0
	if hp_bar.visible != show:
		hp_bar.visible = show
	if not show:
		return
	var f = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	_hp_lag = maxf(f, lerpf(_hp_lag, f, minf(1.0, dt * 2.5)))
	if absf(_hp_lag - f) <= 0.0005:   # yaklaşan gecikme çubuğu hedefe varınca yazım durur (sonsuz küçük adımla her kare gölgelendirici yazılıyordu)
		_hp_lag = f
	# yalnız değişince yazılır; tehlike rengi saniyede bir (her fizik karesinde Güç hesabı + 3 gölgelendirici yazımı yapılıyordu)
	var m: ShaderMaterial = hp_bar.material_override
	if f != _bar_f:
		_bar_f = f
		m.set_shader_parameter("fill", f)
	if _hp_lag != _bar_l:
		_bar_l = _hp_lag
		m.set_shader_parameter("lag", _hp_lag)
	_bar_ct -= dt
	if _bar_ct <= 0.0:
		_bar_ct = 1.0
		var tc := threat_color()
		if tc != _bar_c:
			_bar_c = tc
			m.set_shader_parameter("col", tc)


## Oyuncunun Gücüne göre tehlike rengi (seviye rakamı gösterilmez: ustalık sistemi)
func threat_color() -> Color:
	var mine = float(LazyFx.g("Mastery").power(Game.profile)) if not Game.profile.is_empty() else 1.0
	var diff = float(level) - mine
	if diff >= 25.0:
		return Color(0.85, 0.05, 0.25)
	if diff >= 10.0:
		return Color(0.95, 0.45, 0.1)
	if diff >= -8.0:
		return Color(0.92, 0.78, 0.2)
	return Color(0.55, 0.75, 0.45)


## Hareket ederken mühür (oyuncuyla aynı eşikler, PlayerCombat._cast_move): Güç 70 yürüyerek, 120 koşarak hedefin çevresinde
## dolaşır, 200 havadaysa hızını korur. Altında durup mühür yapar.
var _cast_side := 1.0
var _cast_loco := ""
func _cast_wish() -> Vector3:
	var lv := float(level)
	if lv < PlayerCombat.CAST_MOVE_WALK or state_t >= cast_release:
		return Vector3.ZERO
	if not grounded:
		return Vector3(velocity.x, 0, velocity.z) if lv >= PlayerCombat.CAST_MOVE_AIR else Vector3.ZERO
	if not (is_instance_valid(target) and target is Node3D):
		return Vector3.ZERO
	var to: Vector3 = target.global_position - global_position
	to.y = 0.0
	if to.length() < 0.5:
		return Vector3.ZERO
	if state_t < 0.05:
		_cast_side = 1.0 if randf() < 0.5 else -1.0
	var sp := Player.RUN * 0.45
	if lv >= PlayerCombat.CAST_MOVE_RUN:
		sp = Player.RUN
	var side := to.normalized().cross(Vector3.UP) * _cast_side
	var w := (side + to.normalized() * (0.3 if to.length() > 9.0 else -0.2)).normalized() * sp
	var clip := "walk" if sp < 8.0 else "run"
	if clip != _cast_loco and model:
		model.play(clip, 0.15, clampf(sp / 2.4, 0.7, 1.3) if clip == "walk" else 1.1)
		_cast_loco = clip
	return w


func take_hit(info: Dictionary) -> void:
	if has_meta("kokun_until") and Game.now() < float(get_meta("kokun_until")):
		return   # Chōmei kozası: içindeyken vurulamaz (oyuncuda combat.invuln)
	Combat.landed(info, self)   # vuran oyuncunun savaş duruşu (isabette)
	if Combat.other_space(self, info):
		return   # başka uzaydaki saldırganın hasarı geçmez (oyuncuyla aynı)
	# sis / göz bağı körlüğü: darbeyi yiyen saldırının geldiği yönü sezer (kanon: Kirigakure'de Kakashi sesten / acıdan yönü bulur)
	if blind_t > 0.0 and has_meta("mist_blind") and info.get("attacker") is Node3D and float(info.get("dmg", 0.0)) > 0.0:
		blind_t = 0.0
		remove_meta("mist_blind")
	if info.get("attacker") is Node3D and float(info.get("dmg", 0.0)) > 0.0:
		set_meta("heard", [info["attacker"], Game.now() + 2.0])   # gizli saldırgan vurunca 2 sn yeri belli olur (Combat.hidden_from)
	if has_meta("war_neutral") and info.get("attacker") == Game.player and float(info.get("dmg", 0.0)) > 0.0:
		# cephede tarafsız oyuncu bu tarafa vurdu: o taraf artık ona da düşman (bütün takım)
		var ws := String(get_meta("war_side", ""))
		for e2 in get_tree().get_nodes_in_group("fighters"):
			if e2 is Enemy and String(e2.get_meta("war_side", "")) == ws:
				e2.remove_meta("war_neutral")
	if sub_inv > 0.0 and not dead:
		return   # Kawarimi anı: darbe kütüğe gider
	# hazır Kawarimi (jutsu yuvası; oyuncuyla aynı — Player.take_hit): bloktan önce gelir, darbeyi kütük alır, saldıranın
	# arkasına geçer; usta ninjanın kütüğü etiketli patlar (PathJutsu.kawa_trap). Bedeli jutsuda ödendi.
	var katk = info.get("attacker")
	if not dead and Game.now() < float(get_meta("kawa_armed_until", 0.0)) and katk is Node3D and is_instance_valid(katk) and not info.get("sure", false):
		remove_meta("kawa_armed_until")
		var kat = global_position
		FX.smoke_puff(kat + Vector3.UP, 0.9, 14)
		Combat.kawarimi_log(kat, Vector3(info.get("dir", Vector3.ZERO)))
		var behind = katk.global_position - katk.face_dir() * 2.0 if katk.has_method("face_dir") else global_position
		behind.y = _floor_y(behind.x, behind.z)
		global_position = PlayerCombat.safe_dest(self, global_position, behind)
		Combat.popup_text(global_position + Vector3.UP * 2.2, "Kawarimi!", Color(0.9, 0.9, 0.6))
		LazyFx.g("PathJutsu").kawa_trap(self, kat)
		sub_inv = 0.5
		target = katk
		state = "chase"
		attack_cd = 0.0
		return
	if not dead and Combat.speed_dodge(self, info):   # Jinton: Mikiri — bulanık yan adım (oyuncuyla aynı)
		return
	# göz okuması (oyuncuyla aynı tablo: Eyes.dodge_for): Sharingan / Mangekyō / Ebedi sahibi düşman hafif darbeyi okuyup yana kayar;
	# ağır darbeyi yalnız Ebedi yarı şansla okur. Yakalanmış (sersem / havada / bağlı) düşman okuyamaz.
	if not dead and has_meta("eyes") and not info.get("sure", false):
		var em = get_meta("eyes")
		var ek = int(em.get("kind", 0)) if em is Dictionary else 0
		if ek in [1, 4, 5]:
			var eatk = info.get("attacker")
			var ech = Eyes.read_chance(ek, int(em.get("lvl", 3)), self, eatk)   # güç farkıyla (oyuncuyla aynı)
			if info.get("kind", "light") == "heavy":
				ech = ech if ek == 5 else ech * 0.5   # oyuncuyla aynı (PlayerModes.on_player_hit)
			if ech > 0.0 and randf() < ech and not Combat.caught(self, eatk):
				global_position += global_transform.basis.x * (1.0 if randf() < 0.5 else -1.0) * 1.6
				global_position.y = maxf(global_position.y, _floor_y(global_position.x, global_position.z))
				Combat.popup_text(global_position + Vector3.UP * 2.2, "Okundu!", Color(1, 0.4, 0.4))
				sub_inv = 0.3
				# kanon: okunan yakın dövüş hamlesinin boşluğuna karşı vuruş (oyuncunun Sharingan karşı vuruşuyla aynı oran)
				if info.get("melee", false) and randf() < 0.5 and eatk is Node3D and is_instance_valid(eatk) and eatk.has_method("take_hit") 						and global_position.distance_to((eatk as Node3D).global_position) < 4.0:
					var cd := ((eatk as Node3D).global_position - global_position)
					cd.y = 0.0
					facing = atan2(-cd.x, -cd.z)
					model.play("cross", 0.05, 2.4, true)
					eatk.take_hit({"dmg": 22.0 * power * buff_mod("melee"), "knock": 10.0, "kind": "heavy", "dir": cd.normalized(), "element": "", "attacker": self, "melee": true})
				return
	if not dead and load("res://scripts/combat/style_gaara.gd").sand_shield(self, info):   # Gaara tarzı kum kalkanı (oyuncuyla aynı)
		return
	if not dead and NunoFX.block(self, info):   # oyuncuyla aynı
		return
	if not dead and KusariFundoFX.parry(self, info):   # oyuncuyla aynı
		return
	if not dead and (guarding or has_meta("soha_uke")):
		load("res://scripts/combat/fx/soha_kote_fx.gd").on_guarded(self, info)
	if not dead and ChakuraYoroiFX.block(self, info):   # bariyer: jutsu ve atılan alet tam durur
		return
	if not dead and HirakiTateFX.parry(self, info):   # açık kalkan: silah tam durur
		return
	if not dead and TateFX.block(self, info):   # oyuncuyla aynı
		return
	if not dead and AmagasaFX.parry(self, info):   # oyuncuyla aynı
		return
	if not dead and state == "dodge" and state_t < _dg_inv and not info.get("sure", false):   # kaçışın ilk anı (Player.take_hit ile aynı)
		if not info.get("melee", false) and float(info.get("_r", 0.0)) >= 3.0:
			info = info.duplicate()
			info["dmg"] = float(info.get("dmg", 5.0)) * 0.35
			for s in ["stun", "launch", "knock", "bind"]:
				info.erase(s)
			Combat.popup_text(global_position + Vector3.UP * (height + 0.4), "Sıyırdı", Color(1.0, 0.75, 0.5))
		else:
			Combat.popup_text(global_position + Vector3.UP * (height + 0.4), "Iska!", Color(0.75, 0.9, 1.0))
			chakra = minf(max_chakra, chakra + 3.0)
			return
	if Combat.storm and state == "knockdown" and down_land >= 0.0 and float(info.get("knock", 2.0)) > 0.5:
		if down_otg >= 1:
			return   # yerdeyken yalnız bir ek darbe yer (yerde sonsuz dövülmez)
		down_otg += 1
	var _was_down = state == "knockdown"
	Combat.note_hit(self, info)
	if Combat.shirahadori_catch(self, info):   # çıplak avuçla bıçak yakalama (Shinken Shirahadori)
		return
	info = Combat.cap_one_shot(self, info)   # tek atan darbe: hedef güçlüyse kırpılır (AI eşitliği)
	if float(info.get("chakra_drain", 0.0)) > 0.0:   # chakra emen teknikler (Mokuryū, kikaichū, ruh solucanı...) — oyuncuyla aynı
		chakra = maxf(0.0, chakra - float(info["chakra_drain"]))
	if info.get("kikai", false):
		ClanConstruct.eat_strings(self)   # kikaichū ipler boyunca kuklalara yürür
	if info.get("blade", false) or float(info.get("bleed", 0.0)) > 0.0:
		set_meta("last_wound", Time.get_ticks_msec())   # Ketsuryūgan kan kontrolü: kanına chakra karışabilecek yara
	Combat.larch_counter(self, info)
	# Iburi (kanon): duman hâlindeyken rüzgâr bedeni dağıtır — ölümcül zayıflık
	if String(info.get("element", "")) == "fuuton" and (has_meta("kemuri_tai_until") and float(get_meta("kemuri_tai_until")) > Time.get_ticks_msec() / 1000.0 or has_meta("ibushimi")):
		info["dmg"] = float(info.get("dmg", 0.0)) * 4.0 + 30.0
		info["pierce_guard"] = true
		Combat.popup_text(self.global_position + Vector3.UP * 2.4, "Rüzgâr dumanı dağıttı!", Color(0.85, 0.9, 1.0))
	if Jutsu.preta_absorbs(self, info):   # Gakidō bariyeri (oyuncuyla aynı kural)
		return
	if String(arch.get("clan", "")) == "kaguya" and String(info.get("element", "")) == "":
		info["dmg"] = float(info.get("dmg", 0.0)) * 0.8   # Shikotsumyaku: çelikten sert kemik (oyuncuyla aynı)
	# Suika no Jutsu açık (oyuncunun Buff'ıyla aynı kural): raiton 2x + beden dağılır + sersemler; hafif darbe geçer; ağır yarı
	var suika_on = has_meta("suika_until") and float(get_meta("suika_until")) > Time.get_ticks_msec() / 1000.0
	if suika_on and not dead:
		var sel = String(info.get("element", ""))
		if sel in ["raiton", "ranton", "jinton"]:
			info["dmg"] = float(info.get("dmg", 0.0)) * 2.0
			remove_meta("suika_until")
			Combat.popup_text(global_position + Vector3.UP * (height + 0.5), "Su beden elektriklendi!", Color(1, 1, 0.4))
			if has_method("apply_status"):
				apply_status("stun", 1.2)
		elif info.get("kind", "light") == "heavy":
			info["dmg"] = float(info.get("dmg", 0.0)) * 0.5
		else:
			VFX.splash(global_position + Vector3.UP * 1.0, 1.0)
			return
	# Hōzuki (oyuncuyla aynı kural): fiziksel darbe kendiliğinden sıvılaşan bedenden geçer (su harcar); raiton 1.5x
	if String(arch.get("clan", "")) == "hozuki" and not dead and not suika_on:   # oyuncu gibi: Suika açıkken klan kuralı ayrıca uygulanmaz
		var hel = String(info.get("element", ""))
		if hel in ["raiton", "ranton", "jinton"]:
			info["dmg"] = float(info.get("dmg", 0.0)) * 1.5
		elif hel == "" and float(get_meta("su", LazyFx.g("ClanMech").SU_MAX)) >= LazyFx.g("ClanMech").SUIKA_HIT_COST:
			set_meta("su", float(get_meta("su", LazyFx.g("ClanMech").SU_MAX)) - LazyFx.g("ClanMech").SUIKA_HIT_COST)
			VFX.splash(global_position + Vector3.UP * 1.0, 1.2)
			Jutsu.water_body(self, 0.45, false)   # darbe yeri suya döner (anime)
			Combat.popup_text(global_position + Vector3.UP * (height + 0.5), "Suika", Color(0.6, 0.85, 1.0))
			return
	if dead:
		return
	if not info.get("kamui", false) and LazyFx.g("EnemyArts").kamui_phase(self):
		return   # Kamui geçirgenliği: darbe içinden geçti (katılaşma anında vurulabilir)
	# Susanoo içindeki düşman: darbeler Susanoo'ya çarpar -> savrulmaz; hasarı Susanoo kalkanı emer (Combat.absorb, oyuncuyla
	# aynı: EnemyArts._susanoo_after). Eski "%50 / Entenka %40 azaltma" kaldırıldı (kullanıcı 2026-11-16).
	if has_meta("ea_susanoo") and is_instance_valid(get_meta("ea_susanoo")):
		info = info.duplicate()
		info["knock"] = float(info.get("knock", 2.0)) * 0.2
		info["launch"] = 0.0
	# Yata no Kagami (oyuncudaki Buff ile aynı): ayna kalkan açıkken gelen hasar %95 azalır
	if has_meta("yata_until") and Time.get_ticks_msec() < int(get_meta("yata_until")):
		info = info.duplicate()
		info["dmg"] = float(info.get("dmg", 5.0)) * 0.05
		info["knock"] = 0.0
		info["launch"] = 0.0
	# blok: yalnız önden gelen darbe, bekleme süresiyle; ağır darbe ya da üst üste 3 darbe savunmayı kırar
	var atk0: Node3D = info.get("attacker")
	var front = true
	if atk0 and is_instance_valid(atk0):
		var to_a = atk0.global_position - global_position
		to_a.y = 0
		front = to_a.length() < 0.1 or face_dir().dot(to_a.normalized()) > Combat.BLOCK_DOT
	var kind_ok = info.get("kind", "light") == "light" or (skill > 0.8 and info.get("kind", "") == "heavy")
	var want_guard: bool
	if Combat.storm:
		# zar yok: saldırıyı görebildiyse bloklar — hazırlığı tepki süresinden uzun süren vuruş (usta 0.16 sn, acemi 0.42 sn) ya da
		# az önce dayak yemiş, tetikte bekliyorken gelen vuruş. Kendi saldırısının toparlanmasında (recover) bloklayamaz: cezalandırılır.
		var now_g = Time.get_ticks_msec() / 1000.0
		var alert = not hit_times.is_empty() and now_g - float(hit_times[-1]) < 1.5
		var gready: bool = (stamina >= Combat.weapon_block_cost(info) and Combat.weapon_blockable(info)) if _wguard() else guard_bar >= 1.0   # silahlı: stamina + yalnız düz vuruş / kenjutsu
		want_guard = state in ["chase", "idle"] and gready and float(arch.get("guard", 0.15)) > 0.0 and (alert or Combat.windup_of(atk0) >= lerpf(0.42, 0.16, skill))
	else:
		want_guard = state in ["chase", "recover", "idle"] and randf() < minf(0.3, arch.get("guard", 0.15) * 0.5 + skill * 0.12) and kind_ok
	if not guarding and guard_cd <= 0.0 and front and want_guard and not has_status("stun") and not has_status("bind"):
		state = "guard"
		state_t = 0.0
		guarding = true
		guard_hits = 0
		model.play("block", 0.05)
		model.overlay.set_pose("guard", 1.0)
	var gbreak: bool
	var wgb := guarding and front and _wguard()
	if wgb:
		# silah bloğu (oyuncuyla aynı kural, Combat.weapon_blockable): ninjutsu tutulmaz; düz vuruş / kenjutsu stamina yer, yetmezse kırılır
		if not Combat.weapon_blockable(info):
			guarding = false
			model.overlay.set_pose("guard", 0.0)
			state = "chase"
			gbreak = false
		else:
			var wc: float = Combat.weapon_block_cost(info)
			gbreak = stamina < wc
			stamina = maxf(0.0, stamina - wc)
			_stam_rest = 0.0
			if not gbreak:
				guard_hits += 1
				model.overlay.guard_hit(0.45 + wc / 40.0)
				velocity += Vector3(info.get("dir", Vector3.ZERO)) * 2.0
				FX.hit_spark(global_position + Vector3.UP * 1.3 + face_dir() * 0.55, Color(1.0, 0.9, 0.6), 0.6)
				Sfx.play("clash", global_position, randf_range(0.95, 1.08))
				Combat.note_block(self, info)
				state_t = 0.0
				if skill > 0.6 and guard_hits >= 2:   # iki darbe tuttuktan sonra karşı saldırı
					guarding = false
					model.overlay.set_pose("guard", 0.0)
					state = "chase"
					attack_cd = 0.0
				return
	elif Combat.storm:
		# blok gücü: her tutulan darbe eksiltir (hafif 1, ağır 2, jutsu kademesine göre daha çok); bitince savunma kırılır
		if guarding and front:
			guard_bar -= (2.0 if info.get("kind", "") in ["heavy", "launch"] else 1.0) + maxf(0.0, float(info.get("tier", -1)))
		gbreak = guarding and (not front or guard_bar < 0.0)
		if gbreak:
			guard_bar = 0.0   # tükendi: yeniden dolana kadar bloklayamaz (bu sürede usta ninja kaçınır)
	else:
		gbreak = guarding and (not front or info.get("kind", "") in ["heavy", "launch"] and skill <= 0.8 or guard_hits >= 2)
	if gbreak:
		# savunma kırıldı: kısa sersemleme, darbe tam geçer
		guarding = false
		guard_cd = 3.0
		model.overlay.set_pose("guard", 0.0)
		state = "chase"
		Combat.popup_text(global_position + Vector3.UP * 2.2, "Savunma kırıldı!", Color(1.0, 0.75, 0.4))
		apply_status("stun", 0.7)
	if guarding:
		guard_hits += 1
		model.overlay.guard_hit(0.5 + float(info.get("dmg", 5.0)) / maxf(1.0, max_hp) * 12.0)
		velocity += Vector3(info.get("dir", Vector3.ZERO)) * 2.5
		FX.hit_spark(global_position + Vector3.UP * 1.2 + face_dir() * 0.5, Color(0.7, 0.85, 1.0), 0.5)
		var steel = info.get("attacker") is Player and Game.profile.get("weapon_drawn", false) and String(LazyFx.g("Gear").weapon(Game.profile).get("style", "fist")) in ["sword", "blade", "dual", "heavy", "sickle", "chain"]
		Sfx.play("clash" if steel else "block", global_position, randf_range(0.95, 1.08))
		info = info.duplicate()
		Combat.note_block(self, info)
		info["dmg"] = info.get("dmg", 5.0) * Combat.block_pass(info, 0.0) * Combat.jutsu_factor(info)   # yakın dövüş önden tutulunca hasar kesilir   # jutsu bloğu deler (büyüdükçe daha çok)
		info["kind"] = "guarded"
		info["dmg"] = maxf(0.0, Combat.absorb(self, float(info["dmg"])))   # kalkan blokta da önce emer (oyuncuyla aynı sıra)
		hp -= info["dmg"]
		if hp <= 0.0:   # bloklanan darbe de öldürebilir (yoksa can eksiye düşüp düşman ölümsüz kalıyordu)
			hp = 0.0
			guarding = false
			die(info)
			return
		state_t = 0.0   # blok, son tutulan darbeden sonra 0.6 sn daha sürer
		if skill > 0.6 and (guard_hits >= 2 if Combat.storm else randf() < skill * 0.5):   # bloktan karşı saldırı (arena: iki darbe tuttuktan sonra)
			guarding = false
			model.overlay.set_pose("guard", 0.0)
			state = "chase"
			attack_cd = 0.0
		return
	# Kawarimi
	# zar yok: kombo yerken, ustalığına göre kaçıncı vuruşta okuyabiliyorsa o vuruşta kaçar (usta 2., acemi 5. vuruş) ve bir hak harcar.
	# Jutsudan Kawarimi ile kaçmaz: isabet eden teknik boşa gitmez.
	var now_k = Time.get_ticks_msec() / 1000.0
	var chain = hit_times.filter(func(t2): return now_k - t2 < 1.4).size() + 1
	var do_sub := false
	if Combat.storm:
		do_sub = info.get("melee", false) and _is_ninja() and sub_bars >= 1.0 and chakra >= Combat.KAWARIMI_COST and chain >= 5 - int(round(skill * 3.0)) and not has_status("bind")
		if do_sub:
			statuses.erase("stun")   # oyuncuyla aynı: Kawarimi sersemlemeden kurtarır
			sub_bars -= 1.0
			chakra -= Combat.KAWARIMI_COST
			hit_times.clear()
	elif sub_cd <= 0.0 and chakra >= Combat.KAWARIMI_COST and randf() < maxf(arch.get("sub", 0.0), skill * 0.25) and hp < max_hp * (0.7 + skill * 0.2):
		chakra -= Combat.KAWARIMI_COST
		do_sub = true
		sub_cd = lerpf(16.0, 9.0, skill)
	if do_sub:
		FX.smoke_puff(global_position + Vector3.UP, 0.9, 14)
		Combat.kawarimi_log(global_position, Vector3(info.get("dir", Vector3.ZERO)))   # darbe kütüğe gider (oyuncuyla aynı)
		var atk: Node3D = info.get("attacker")
		if atk:
			var behind = atk.global_position - atk.face_dir() * 2.0 if atk.has_method("face_dir") else global_position
			behind.y = _floor_y(behind.x, behind.z)
			global_position = PlayerCombat.safe_dest(self, global_position, behind)   # duvar içine / oda dışına geçmesin (oyuncuyla aynı)
		Combat.popup_text(global_position + Vector3.UP * 2.2, "Kawarimi!", Color(0.9, 0.9, 0.6))
		velocity = Vector3.ZERO   # savrulma / asılı kalma kütükte kaldı: beden ayakta, dik çıkar (oyuncuyla aynı)
		if model and model.get("overlay"):
			model.overlay.stop_keys()
			model.play("idle", 0.05, 1.0, true)
		sub_inv = 0.5 if Combat.storm else 0.0
		attack_cd = 0.0
		state = "chase"
		if model and model.get("overlay"):
			model.overlay.set_pose("guard", 0.0)
		# arkadan anında karşı saldırı (Kawarimi'nin anlamı): blokla ya da kendi Kawarimi'nle karşıla
		if Combat.storm and atk and is_instance_valid(atk) and Combat.hostile(self, atk):
			target = atk
			var tv: Vector3 = atk.global_position - global_position
			facing = atan2(-tv.x, -tv.z)
			if not has_token:
				has_token = true
				_tok_add(1)
			combo_left = randi_range(2, 3 + int(skill * 3.0))
			state = "attack"
			state_t = 0.0
			Eyes.warn_attack(self)
			_swing()
		return
	if has_token:
		has_token = false
		_tok_add(-1)
	var was_cast = state == "cast"
	var st0 = state_t
	var hp0 = hp
	super.take_hit(info)
	if not dead and hp0 - hp > 0.0:
		LazyFx.g("Limbs").on_hit(self, info, hp0 - hp)   # nadir: kol / bacak kopar ya da kırılır (oyuncuyla aynı kural)
	if was_cast and not dead:
		# düz vuruş da mührü bozar (oyuncuda olduğu gibi); yalnız süper zırhlı boss ve Kage dayanır
		if state == "cast" and float(info.get("dmg", 0.0)) > 0.0 and poise <= 0.0 and not has_meta("kage_of") and String(get_meta("elite_boss", "")) != "S":
			state = "recover"
			state_t = 0.0
		if state != "cast":
			_break_cast()
	if state == "knockdown" and (not _was_down or state_t < st0):   # yeni düşüş (ya da havada yeniden savruldu)
		if not _was_down:
			down_otg = 0
			down_n += 1
		down_hard = bool(info.get("hard_down", false))
		down_bounced = false
		down_land = -1.0
		if tech_t >= 0.0:
			tech_t = -1.0
			_flip_model(1.0)
			model.overlay.tuck = 0.0
	if state in ["hitstun", "knockdown"]:
		e_branch = ""
		if not key_step.is_empty():   # yarıda kesilen silah kombosu
			key_step = {}
			key_i = 0
			model.overlay.stop_keys()
		if has_meta("combo_landed"):
			remove_meta("combo_landed")
	if state == "charge":   # sersemlemese de darbe chakra toplamayı keser (oyuncuyla aynı)
		state = "chase"
	# yenilen kaçak pes eder: öldür / teslim et / bağışla (kaçak dostluğu)
	if not dead and hp > 0.0 and hp < max_hp * (0.25 + LazyFx.g("Stats").skill(Game.profile, "persuade") * 0.3) and LazyFx.g("RogueBonds").spareable(self, info):   # Sosyal: İkna
		set_physics_process(false)
		LazyFx.g("RogueBonds").yield_to(self)
		return
	var atk = info.get("attacker")
	if atk != null and is_instance_valid(atk) and Combat.hostile(self, atk) and (target == null or (atk != target and randf() < 0.5)):
		target = atk   # vurana karşılık verir (düelloda araya giren oyuncuya da)
		if state == "idle":
			state = "chase"
	# kombodan sıyrılma: 1.4 sn'de 3+ darbe yiyen usta ninja geri sıçrar (tek komboyla dövüş bitmesin)
	var now = Time.get_ticks_msec() / 1000.0
	hit_times.append(now)
	hit_times = hit_times.filter(func(t2): return now - t2 < 1.4)
	var esc: bool = (hit_times.size() >= 6 - int(round(skill * 3.0)) and skill > 0.3) if Combat.storm else (hit_times.size() >= 3 and randf() < skill * 0.55)
	if esc and not dead and dodge_cd <= 0.0 and info.get("attacker") is Node3D and not has_status("bind"):
		hit_times.clear()
		state = "chase"
		_dodge(info["attacker"], false)
		if state == "dodge":
			Combat.popup_text(global_position + Vector3.UP * 2.2, "Sıyrıldı!", Color(0.8, 0.9, 1.0))


## Ceset ganimeti: para (eskiden doğrudan cebe giriyordu) + şansa göre merhem, asker hapı, kunai, shuriken, parşömen.
## Ceset "catchables" grubunda: yakında F -> üstünü ara.
func _make_loot() -> void:
	var lv = int(level)
	var l = {"ryo": int(ryo)}
	if randf() < 0.3: l["salve"] = 1
	if randf() < 0.12: l["pill"] = 1
	if randf() < 0.35: l["kunai"] = randi_range(1, 3)
	if randf() < 0.2: l["shuriken"] = randi_range(2, 5)
	if randf() < 0.03 + lv * 0.0005: l["scroll"] = 1   # 2026-12-06 Discord: raidlerde çok parşömen (seviye 100: %26 -> %8)
	set_meta("loot", l)
	add_to_group("catchables")


var catch_label := "Üstünü ara"
func catch() -> void:
	if not has_meta("loot"):
		return
	var l: Dictionary = get_meta("loot")
	remove_meta("loot")
	remove_from_group("catchables")
	var pr = Game.profile
	var got = []
	if int(l.get("ryo", 0)) > 0:
		Progress.add_ryo(int(l["ryo"]))
		got.append("%d Ryō" % int(l["ryo"]))
	var inv: Dictionary = pr["inventory"]
	for k in ["salve", "pill", "kunai", "shuriken"]:
		if l.has(k):
			if LazyFx.g("Stats").unlimited(k):   # sınırsız eşya (kunai, shuriken, Asker Hapı): sayılmaz; yoksa bir kez sahip olunur
				if int(inv.get(k, 0)) > 0:
					continue
				inv[k] = 1
				got.append({"pill": "Asker Hapı", "kunai": "Kunai", "shuriken": "Shuriken"}[k])
				continue
			inv[k] = int(inv.get(k, 0)) + int(l[k])
			got.append("%s ×%d" % [{"salve": "Merhem", "pill": "Asker Hapı", "kunai": "Kunai", "shuriken": "Shuriken"}[k], int(l[k])])
	if l.has("scroll"):
		var opts = Progress.scroll_shop_items(6, 2)
		if not opts.is_empty():
			var iid = String(opts.pick_random())
			var jid = String(Data.items[iid]["jutsu"])
			if Progress.learn(jid, false):
				got.append("Parşömen: %s" % String(Data.jutsu[jid]["name"]))
	Hud.msg("Ganimet: " + (", ".join(got) if not got.is_empty() else "boş çıktı"), Color(1, 0.85, 0.4))
	Sfx.play("seal", global_position, 1.4, 0.4)
	FX.burst(global_position + Vector3.UP * 0.4, {"amount": 10, "life": 0.5, "size": 0.12, "vmin": 1.0, "vmax": 2.5, "colors": [Color(1, 0.85, 0.3, 1), Color(1, 0.85, 0.3, 0)]})


## Düşenler (kanon Dış Yol için): {arch, pos, team, teammate, friend_id, t, name} — son 2 dk, en çok 30
static var fallen: Array = []


## Ölümün payı kimde: "player" (oyuncu), "summon" (oyuncunun çağırdığı / klonu / yapısı: takımı "player", takım arkadaşı değil),
## "teammate" (oyuncunun yanındaki takım arkadaşı), "npc" (bağımsız biri). Saldıran yoksa (yanık / zehir alanı) oyuncu yakındaysa onun.
func kill_credit(info: Dictionary) -> String:
	var at = info.get("attacker")
	if at != null and is_instance_valid(at):
		if at == Game.player:
			return "player"
		if at.has_meta("teammate") and bool(at.get_meta("teammate")):
			return "teammate"
		if String(at.get("team") if "team" in at else "") == "player":
			return "summon"
		return "npc"
	if Game.player and is_instance_valid(Game.player) and Game.player.global_position.distance_to(global_position) < 60.0:
		return "player"
	return "npc"


func die(info: Dictionary) -> void:
	if has_meta("edo_id") and not dead and LazyFx.g("EdoTensei").on_down(self, info):
		return   # Edo Tensei bedeni ölmez: kâğıt külüne dağılır, kap yıpranır (kap biterse beden yok olur)
	_charge_end()   # chakra toplarken ölürse aura cesette kalmasın
	if model and model.get("overlay") and not has_meta("spare") and not has_meta("kidnap"):
		for pk in model.overlay.targets.keys():   # mühür / blok / duruş katmanları: jutsu ya da toplama ortasında ölen ceset o pozda donuyordu (baga.png)
			model.overlay.snap(pk, 0.0)
	if has_meta("jin_cloak") and not has_meta("spare") and not has_meta("kidnap"):
		LazyFx.g("EnemyJin").clear_cloak(self)   # ölünce chakra pelerini söner (cesette kalıyordu)
	if has_meta("spare") and not dead:   # ölmeyen rakip (Akatsuki adayı sınavı): yere çöker, son can kalır
		hp = maxf(1.0, max_hp * 0.05)
		return
	if has_meta("kidnap") and not dead:
		dead = true
		LazyFx.g("Kidnap").on_down(self)   # kaçırılan ninja ölmez: bayılır, bağlanır
		return
	if info.get("execute", false) and not Combat.execute_ok(info.get("attacker"), self):
		take_hit(info)   # hedef saldırandan güçlü: anında ölüm yerine kırpılmış darbe (cap_one_shot)
		return
	if has_meta("pain_path"):   # Pein bedeni: ağır yıkımla düşerse (büyük darbe, Amaterasu, Jinton, patlama) kalıcı yok olur
		var el := String(info.get("element", ""))
		if float(info.get("dmg", 0.0)) >= max_hp * 0.35 or el in ["jinton", "bakuton", "amaterasu"] or bool(info.get("amaterasu", false)):
			set_meta("pain_destroyed", true)
	var kamui_gone = info.get("kamui", false)   # Kamui boyutuna yutuldu: ölmedi, boyutta tutsak (ceset / ganimet / yeniden doğuş yok)
	if not kamui_gone:
		fallen.append({"arch": arch, "pos": global_position, "team": String(team), "teammate": bool(get_meta("teammate", false)), "friend_id": String(get_meta("friend_id", "")),
			"t": Time.get_ticks_msec() / 1000.0, "name": display_name, "size": size})
		if fallen.size() > 30:
			fallen.pop_front()
	if not info.get("execute", false) and LazyFx.g("PathJutsu").izanagi_rewrite(self):
		return   # açık İzanagi: ölüm yanılsamaydı
	LazyFx.g("PathJutsu").ura_shisho_trigger(self)   # Ura Shishō Fūin: ölünce kara küre (oyuncuyla aynı)
	if kamui_gone:
		WorldPeople.on_kamui_taken(self)
	else:
		WorldPeople.on_enemy_died(self, info)
		LazyFx.g("ClanFolk").on_enemy_died(self, info)   # kayıtlı klan üyesi: kayıtta da ölür
	if has_meta("village_guard") and not has_meta("kage_of") and info.get("attacker") == Game.player:
		LazyFx.g("VillageFall").on_kill(String(get_meta("village_guard")))   # alarmda gelen köy ninjası da köyün kaybıdır
		Orgs.blood_alarm(String(get_meta("village_guard")))
	if has_meta("kage_of"):   # köyün Kage'si düştü: haber + halef
		Kage.kage_killed(String(get_meta("kage_of")), info.get("attacker") == Game.player or Game.player != null and global_position.distance_to(Game.player.global_position) < 60.0)
		remove_meta("kage_of")
	if has_meta("host_beast"):   # köyün jinchūriki'si yenildi: canavar bedeninden fışkırır (mühürle / salıver)
		var bid = String(get_meta("host_beast"))
		var at0 = global_position
		remove_meta("host_beast")
		TailedBeasts.release_from_host_later(bid, at0)   # kayıt hemen (arada kayıt alınsa da tutarlı), fışkırma 2.5 sn sonra
	if has_token:
		has_token = false
		_tok_add(-1)
	nameplate.visible = false
	if has_meta("stolen_ryo") and int(get_meta("stolen_ryo")) > 0:
		Progress.add_ryo(int(get_meta("stolen_ryo")))
		Hud.msg("Çalınan %d Ryō'nu geri aldın." % int(get_meta("stolen_ryo")), Color(0.7, 1.0, 0.7), 5.0)
		var tf: Dictionary = LazyFx.g("Friends").all().get(String(get_meta("thief_id", "")), {})
		if not tf.is_empty():
			tf["stolen"] = 0
		remove_meta("stolen_ryo")
	if kamui_gone:
		if info.get("attacker") is Player and int(ryo) > 0:
			Progress.add_ryo(int(ryo))   # ceset aranamaz: üstündeki para doğrudan
	elif not has_meta("teammate") and size < 2.5:
		_make_loot()
	if not kamui_gone and LazyFx.g("SixPaths").wants_corpse(self):   # Rinnegan sahibi: ceset Pein bedeni olarak alınabilsin
		set_meta("pain_ok", true)
		add_to_group("pain_corpses")
	super.die(info)
	# Mangekyō: yakın olduğun birini (dost, sevgili; hain/kaçak olmuş olsa bile) kendi elinle öldürmek
	if info.get("attacker") is Player and not kamui_gone:
		var fid = String(get_meta("friend_id", get_meta("slain_fid", "")))
		if fid == "" and has_meta("bingo_id"):
			for be in Missions._bingo()["list"]:
				if int(be["id"]) == int(get_meta("bingo_id")):
					fid = String(be.get("friend_id", ""))
		if fid != "" and LazyFx.g("Friends").all().has(fid) and String(LazyFx.g("Friends").all()[fid].get("status", "")) != "öldü":
			# öldürdüğün tanıdık: kaydı "öldü" (ilişki listesinde Ezeli Düşman diye yaşamaya devam ediyordu)
			LazyFx.g("Friends").all()[fid]["status"] = "öldü"
			LazyFx.g("Friends").all()[fid]["party"] = false
			LazyFx.g("Friends").log_event(LazyFx.g("Friends").all()[fid], "Onu sen öldürdün")
		if fid != "" and LazyFx.g("Friends").closeness(fid) >= 60 and Game.player.combat and Game.player.combat.modes and Game.player.combat.modes.get("eyes"):
			Game.player.combat.modes.eyes.on_close_kill(String(LazyFx.g("Friends").all().get(fid, {}).get("name", display_name)))
	if has_meta("teammate"):
		# takım arkadaşının düşmesi bayılmadır (Squad onu geri çeker, sonra döner): Mangekyō'yu yalnız kalıcı ölüm (KinDrama.slain) açar
		return   # takım arkadaşı düştü: öldürme sayılmaz (XP, görev sayacı yok), yeniden doğmaz
	set_meta("kill_credit", kill_credit(info))   # Bingo ödülü / öç kimin payı (inceleme #85)
	Progress.on_enemy_killed(self)
	if info.get("attacker") is Player and display_name != "" and (level >= 15 or self is Boss):
		LazyFx.g("EdoTensei").add_dna(self)   # Edo Tensei: tam beden kaydı (görünüş, güç, teknikler) — Kuchiyose sekmesinde tabutlara atanır
		# Akasuna yolu: güçlü rakibin bedeni insan kuklası için saklanır
		if LegendPaths.joined("akasuna"):
			var bodies: Array = Game.profile.get("kugutsu_bodies", [])
			if not display_name in bodies:
				bodies.append(display_name)
				if bodies.size() > 6:
					bodies.pop_front()
				Game.profile["kugutsu_bodies"] = bodies
				Hud.msg("%s: bedeni insan kuklası için mühürlendi (%d kukla)." % [display_name, bodies.size()], Color(0.85, 0.6, 0.5), 4.0)
	if get_meta("respawn", true) and arch.get("respawn", true) and not kamui_gone:
		var a = arch
		var h = home
		var parent = get_parent()
		var pid := parent.get_instance_id()
		parent.get_tree().create_timer(120.0).timeout.connect(func():
			if not is_instance_id_valid(pid):
				return
			var par = instance_from_id(pid)
			if is_instance_valid(par) and par.is_inside_tree() and not par.is_queued_for_deletion():
				var e = Enemy.new()
				e.setup(a)
				par.add_child(e)
				e.global_position = h)


## Bu Mangekyō tekniği NPC'nin tarzında mı (Eyes.MS_STYLES: tarzın göz + jutsu listesi; birden çok tarzın ortağı, ör. Susanoo)
func _ms_ok(jid: String) -> bool:
	var st = LazyFx.g("EnemyArts").ms_style(self)
	var d: Dictionary = Eyes.MS_STYLES.get(st, {})
	return jid in d.get("eyes", []) or jid in d.get("jutsu", [])


## Silah çekili mi ve silahlı blok duruşu var mı (Combat.weapon_blockable kuralı; oyuncuyla aynı)
func _wguard() -> bool:
	return model != null and is_instance_valid(model) and model.get("overlay") != null and String(model.overlay.guard_kind) != ""


## ---------------------------------------------------------------- dikey dövüş (duvar / ağaç gövdesi)
var _wall_cd := randf_range(2.0, 5.0)
var _wpt := Vector3.ZERO
var _wn := Vector3.ZERO
var _wph := 0
var _w_xf := Transform3D.IDENTITY
var _p_hit := false


## Yakındaki (6 m) dik ve yüksek (4 m+), yüzü rakibe dönük yüzey: 8 yöne göğüs hizasında ışın, aynı yöne 4 m yukarıdan ikinci ışın
func _find_wall() -> Dictionary:
	var space = get_world_3d().direct_space_state
	var c := global_position + Vector3.UP * 1.0
	var a0 := randf() * TAU
	for k in 8:
		var dv := Vector3(sin(a0 + k * TAU / 8.0), 0, cos(a0 + k * TAU / 8.0))
		var q = PhysicsRayQueryParameters3D.create(c, c + dv * 6.0, 1)
		q.exclude = [get_rid()]
		var h = space.intersect_ray(q)
		if h.is_empty() or absf(float(h["normal"].y)) > 0.3:
			continue
		var q2 = PhysicsRayQueryParameters3D.create(c + Vector3.UP * 4.0, c + Vector3.UP * 4.0 + dv * 7.0, 1)
		q2.exclude = [get_rid()]
		var h2 = space.intersect_ray(q2)
		if h2.is_empty():
			continue
		var n: Vector3 = h["normal"]
		n.y = 0.0
		n = n.normalized()
		var tv: Vector3 = target.global_position - (h["position"] as Vector3)
		tv.y = 0.0
		if n.dot(tv.normalized()) < 0.35:
			continue   # yüzü rakibe dönük olmayan duvardan atılış rakibe varmaz
		return {"pt": h["position"] as Vector3, "n": n}
	return {}


func _wall_state(dt: float) -> void:
	if target == null or not is_instance_valid(target) or state_t > 3.5:
		_wall_end()
		state = "chase"
		return
	if _wph == 0:   # duvara koş
		var v := _wpt - global_position
		v.y = 0.0
		if v.length() < radius + 0.5 or (state_t > 0.3 and is_on_wall()):
			_wph = 1
			state_t = 0.0
			_w_xf = model.transform
			grounded = false
		else:
			facing = atan2(-v.x, -v.z)
			step_move(v.normalized() * float(arch.get("speed", 7.0)) * 1.3, dt, false)
			if state_t > 2.0:
				state = "chase"
		return
	# duvara yapışık tırmanış (oyuncunun duvar koşusuyla aynı görünüş: ayaklar duvarda, gövde duvara dik)
	velocity = Vector3.UP * 9.0 - _wn * 2.0
	move_and_slide()
	var center := global_position + Vector3.UP * 0.9
	var right := Vector3.UP.cross(_wn).normalized()
	var fwd := _wn.cross(right).normalized()
	var sc: float = _w_xf.basis.get_scale().x
	model.global_transform = Transform3D(Basis(right, _wn, -fwd).scaled(Vector3.ONE * sc), center - _wn * (radius - 0.02))
	model.play("run", 0.12, 1.3)
	model.overlay.set_pose("ninja_run", 1.0)
	if state_t > 0.45 + skill * 0.35 or global_position.y - Game.ground_height(global_position.x, global_position.z) > 7.0:
		_wall_end()
		_pounce_at()


func _wall_end() -> void:
	if _wph == 1:
		model.transform = _w_xf
		model.overlay.set_pose("ninja_run", 0.0)
		_wph = 0


## Hedefe atılış (duvardan ya da duvardaki rakibe yerden): havadan vuruş + inişte çakma (oyuncunun _wall_pounce'u ile aynı)
func _pounce_at() -> void:
	var d := (target.global_position + Vector3.UP * 0.9 - (global_position + Vector3.UP * 0.9)).normalized()
	if _wn != Vector3.ZERO and d.dot(_wn) < 0.25:
		d = (d - _wn * d.dot(_wn) + _wn * 0.6).normalized()
	if Vector2(d.x, d.z).length() > 0.05:
		facing = atan2(-d.x, -d.z)
	model.rotation = Vector3(0, facing, 0)
	velocity = d * 21.0 + Vector3.UP * 2.0
	state = "pounce"
	state_t = 0.0
	grounded = false
	_p_hit = false
	model.play("slash_b", 0.05, 1.5, true)
	model.overlay.set_pose("kick", 1.0)
	Sfx.play("dash", global_position, 1.1, 0.7)


func _pounce_state(dt: float) -> void:
	velocity.y -= 32.0 * dt * 0.5
	if not _p_hit and target != null and is_instance_valid(target):   # hafif yönelme: rakibe doğru süzülür (kaçan rakibi biraz izler)
		var hv := target.global_position - global_position
		hv.y = 0.0
		var hs := Vector2(velocity.x, velocity.z).length()
		var want := hv.normalized() * maxf(hs, 12.0)
		velocity.x = lerpf(velocity.x, want.x, minf(1.0, dt * 3.0))
		velocity.z = lerpf(velocity.z, want.z, minf(1.0, dt * 3.0))
	move_and_slide()
	var wpn = LazyFx.g("Gear").weapon_of(self)
	var base_hit = float(wpn.get("hit", 4.5)) if wpn.get("style", "fist") != "fist" else 4.5
	if not _p_hit:
		var pt := global_position + Vector3.UP * 0.6 + face_dir() * 0.8
		if not Combat.hit_sphere(self, pt, 0.9, {"dmg": base_hit * 1.8 * power * buff_mod("melee"), "knock": 6.0, "launch": 2.0, "kind": "heavy", "hitstop": 0.05, "melee": true}).is_empty():
			_p_hit = true
	var g := Game.ground_height(global_position.x, global_position.z)
	if global_position.y < g:
		global_position.y = g
	if (state_t > 0.15 and (is_on_floor() or global_position.y <= g + 0.05)) or state_t > 1.0:
		model.overlay.set_pose("kick", 0.0)
		FX.impact(global_position, Color(0.9, 0.8, 0.6), 0.6)
		Combat.hit_sphere(self, global_position + Vector3.UP * 0.5, 2.2, {"dmg": 8.0 * power * buff_mod("melee"), "knock": 10.0, "launch": 4.0, "kind": "heavy", "melee": true})
		grounded = true
		velocity = Vector3.ZERO
		_wn = Vector3.ZERO
		state = "chase"
