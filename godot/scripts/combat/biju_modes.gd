extends RefCounted
## Kuyruklu Chakra Modları (2026-12-08 kullanıcı kararı: "kanon olmasa da oyuncu görmek ister"): Kurama'nın üç modunun
## (Kyūbi Chakra Modu, Kurama Bağ Modu, Baryon Modu) karşılığı diğer sekiz kuyrukluda ve On Kuyruk'ta. Renk değiştirilmiş KCM
## değil: her biri canavarın kendi chakra dokusu + kendi parçaları (CloakLook.apply_mode) ve kendi vuruş mekaniği (PERK).
##   Kademe 1 Chakra Modu: canavarın chakrasını kazanmış (zihin dünyası) taşıyıcı. Açık kaldıkça chakra yer.
##   Kademe 2 Bağ Modu  : canavarla tam güven (100). Canavar kendi chakrasını verir: daha güçlü, daha az chakra.
##   Kademe 3 Baryon    : tam güven; ikisinin yaşam gücü yanar (can erir), 3 dk; bitince canavar bitkin (Modes.baryon_rest).
## On Kuyruk: güven / zihin dünyası yok — On Kuyruk'un jinchūriki'si olmak yeter.
## AI eşitliği: kontrollü NPC taşıyıcı savaşta Chakra / Bağ Modu'nu açar (npc_start), vuruş mekaniği aynı (on_melee).

const ROMAJI := {"shukaku": "Ichibi", "matatabi": "Nibi", "isobu": "Sanbi", "son_goku": "Yonbi", "kokuo": "Gobi", "saiken": "Rokubi",
	"chomei": "Nanabi", "gyuki": "Hachibi", "jubi": "Jūbi"}
const TIER_FMT := ["", "%s Chakura Mōdo", "%s Rinku Mōdo", "%s Baryon Mōdo"]
const MODS := [{}, {"melee": 1.3, "speed": 1.2, "jutsu": 1.15}, {"melee": 1.45, "speed": 1.3, "jutsu": 1.3}, {"melee": 1.7, "speed": 1.25, "jutsu": 1.25}]
const DRAIN := [0.0, 2.0, 1.2, 0.0]   # chakra / sn (Baryon: can yanar)
const BARYON_S := 180.0   # kanon: dövüş boyu (Modes.MODE_S["barion"] ile aynı); bedel can
## canavarın vuruş mekaniği (kademe 2'de x1.4, Baryon'da x2):
##   Shukaku kum bağlar (yavaşlatır) • Matatabi mavi alev (yanık) • Isobu her 3. vuruşta mercan hapsi (sersemletir) •
##   Son Gokū lav (yanık + itiş) • Kokuō buhar itişi (sert itiş, ek hız) • Saiken asit (yavaşlatır + aşındırıp sonradan yakar) •
##   Chōmei pul tozu (yavaşlatır, ek hız) • Gyūki dokunaç (uzun erişim, yavaşlatır) • On Kuyruk her 4. vuruşta sersemletir + yavaşlatır
const PERK := {
	"shukaku": {"slow": 1.2, "desc": "kum bağlar: vurduğun yavaşlar"},
	"matatabi": {"burn": 2.5, "desc": "mavi alev: vurduğun yanar"},
	"isobu": {"stun": 0.7, "every": 3, "desc": "mercan hapsi: her üçüncü vuruş sersemletir"},
	"son_goku": {"burn": 1.5, "knock": 3.0, "desc": "lav yumruk: yakar ve iter"},
	"kokuo": {"knock": 6.0, "speed": 0.12, "desc": "buhar itişi: sert savurur, daha hızlısın"},
	"saiken": {"slow": 1.5, "acid": 3, "desc": "asit: yavaşlatır, sonradan aşındırıp yakar"},
	"chomei": {"slow": 0.8, "speed": 0.12, "desc": "pul tozu: yavaşlatır, kanatlarla daha hızlısın"},
	"gyuki": {"slow": 1.0, "reach": 1.35, "desc": "dokunaç: uzağa erişir, yakalar"},
	"jubi": {"stun": 0.6, "every": 4, "slow": 1.0, "desc": "On Kuyruk'un ağırlığı: yavaşlatır, her dördüncü vuruş sersemletir"},
}

## canavar gözleri (göz bebeği biçimi = canavarın kendi gözü; anime ref refs/eyes_modes): 1 dikey yarık 2 yatay çubuk 3 yuvarlak
## 4 Shukaku yıldızı 5 böcek peteği 6 On Kuyruk halkaları 7 Baryon (Kurama: koyu kızıl yarık)
const EYES := {"kurama": [1, Color(1.0, 0.5, 0.08)], "shukaku": [4, Color(0.95, 0.85, 0.35)], "matatabi": [1, Color(0.75, 0.9, 0.25)],
	"isobu": [3, Color(0.95, 0.25, 0.15)], "son_goku": [3, Color(0.4, 0.85, 0.3)], "kokuo": [2, Color(0.55, 0.8, 1.0)],
	"saiken": [3, Color(0.95, 0.9, 0.4)], "chomei": [5, Color(1.0, 0.6, 0.15)], "gyuki": [2, Color(0.95, 0.75, 0.2)],
	"jubi": [6, Color(0.85, 0.1, 0.12)], "raiju": [1, Color(0.55, 0.85, 1.0)]}

static var tier := 0
static var bid := ""
static var look := {}
static var _t := 0.0


static func L():
	return LazyFx.g("Lang")


## Oyuncunun modlarını kullanabileceği canavar ("" = yok; Kurama'nın kendi modları var, Raijū kanon dışı küçük canavar)
static func beast() -> String:
	if bool(Game.profile.get("jubi_jinchuriki", false)):
		return "jubi"
	var jin: String = TailedBeasts.player_jinchuriki()
	return jin if ROMAJI.has(jin) else ""


static func tier_name(t: int, b := "") -> String:
	if b == "":
		b = beast()
	return TIER_FMT[clampi(t, 1, 3)] % String(ROMAJI.get(b, "Bijū"))


static func lock_reason(t: int) -> String:
	var b := beast()
	if b == "":
		if TailedBeasts.player_jinchuriki() == "kurama":
			return "Kurama'nın kendi modları var: Kyūbi Chakra Modu, Kurama Bağ Modu, Baryon Modu."
		return "Kurama dışında bir Kuyruklu Canavarın (ya da On Kuyruk'un) jinchūriki'si olmalısın."
	if b == "jubi":
		return ""
	if not TailedBeasts.bound(b):
		return "Önce canavarının chakrasını zihin dünyasında savaşarak al."
	if t >= 2 and TailedBeasts.trust(b) < 100.0:
		return "Canavarınla tam güven gerekir (güven %d/100)." % int(TailedBeasts.trust(b))
	return ""


static func _m():
	return Game.player.combat.modes if Game.player and Game.player.combat else null


## Oyuncu: kademeyi aç (açıksa üstüne geçer)
static func start(t: int) -> void:
	var p = Game.player
	if p == null or p.model == null:
		return
	var b := beast()
	var m = _m()
	if m != null and m.cloak != null and m.cloak.level > 0:
		m.cloak.set_level(0)   # canavar pelerini ile mod aynı chakra: biri açılınca öbürü kapanır
	tier = t
	bid = b
	var mods: Dictionary = (MODS[t] as Dictionary).duplicate()
	var pk: Dictionary = PERK.get(b, {})
	if pk.has("speed"):
		mods["speed"] = float(mods["speed"]) + float(pk["speed"])
	if pk.has("reach"):
		mods["reach"] = float(pk["reach"])
	mods["_name"] = tier_name(t, b)
	mods["_desc"] = String(pk.get("desc", ""))
	Buffs.add("biju_mode", BARYON_S if t == 3 else 9999.0, mods)
	p.set_meta("biju_mode", [b, t])
	LazyFx.g("CloakLook").apply_mode(p.model, look, b, t)
	p.add_look_hook("biju_mode", func(nm, _om):
		if tier > 0:
			LazyFx.g("CloakLook").apply_mode(nm, look, bid, tier))
	var col: Color = Color(LazyFx.g("CloakLook").DEF.get(b, [0, "", "", Color(1, 0.6, 0.2)])[3]) if b != "jubi" else Color(0.95, 0.95, 0.92)
	LazyFx.g("BeastFX").mode_erupt_hit(p, [0.0, 12.0, 18.0, 26.0][clampi(t, 0, 3)], col)   # Chakra / Bağ / Baryon açılışı
	Sfx.play("roar", p.global_position, 1.25 - t * 0.1, 0.6)
	Hud.banner(tier_name(t, b).to_upper(), L().t(String(pk.get("desc", ""))), col)


static func stop() -> void:
	if Buffs.has("biju_mode"):
		Buffs.remove("biju_mode")
	_cleanup()


static func _cleanup() -> void:
	var p = Game.player
	LazyFx.g("CloakLook").clear(look)
	if p and p.has_meta("biju_mode"):
		p.remove_meta("biju_mode")
	var was := tier
	var wb := bid
	tier = 0
	bid = ""
	if was == 3:
		_baryon_end(wb)


## Baryon bitti: canavar bitkin düşer (Kurama'nın Baryon'uyla aynı bekleme)
static func _baryon_end(b: String) -> void:
	LazyFx.g("Modes").baryon_rest(b)


## Her kare (Modes.tick): bedel, bitiş, görünüş korunur
static func tick(dt: float) -> void:
	eyes_tick_player()
	if tier == 0:
		return
	var p = Game.player
	if p == null:
		return
	if not Buffs.has("biju_mode") or beast() != bid or p.is_dead():
		_cleanup()   # kapandı / Baryon süresi doldu (Baryon bitişi canavarı öldürür)
		return
	if Cheats.on("nomodecost"):
		return
	if tier == 3:
		p.hp = maxf(1.0, p.hp - p.max_hp * 0.003 * dt)   # 3 dk: ~%54 can
	else:
		p.chakra -= DRAIN[tier] * dt
		if p.chakra <= 0.0:
			p.chakra = 0.0
			Hud.msg(L().t("Chakran tükendi: %s söndü.") % tier_name(tier, bid), Color(1, 0.7, 0.45))
			stop()
			return
	_t += dt
	if _t > 1.0:
		_t = 0.0
		LazyFx.g("CloakLook").apply_mode(p.model, look, bid, tier)   # model yeniden kurulduysa (kıyafet değişimi) parçalar geri gelir


## Göz: hangi dönüşüm açıksa onun canavar gözü (pelerin 1-4, chakra modları, KCM / Bağ, Baryon); kapalıysa kendi gözü.
## Sürüm 2 (yüz örtülü) ve tam dönüşümde (canavar bedeni) göz değişmez. Değişince bir kez yazar (model meta "beast_eye").
static func eye_want(bid: String, cloak_lvl: int, t: int, kcm: bool, baryon: bool) -> Array:
	if baryon:
		return [7, Color(0.95, 0.25, 0.08), 2] if bid == "kurama" or bid == "" else [int(EYES.get(bid, [1])[0]), Color(EYES.get(bid, [0, Color(1, 0.5, 0.1)])[1]).lerp(Color(0.9, 0.1, 0.05), 0.55), 2]
	if kcm:
		return EYES["kurama"]
	if t > 0 or (cloak_lvl >= 1 and cloak_lvl <= 4):
		return EYES.get(bid, EYES["kurama"])
	return [0, Color.BLACK]


static func eyes_apply(model, want: Array) -> void:
	if model == null or not is_instance_valid(model) or not model.has_method("set_beast_eyes"):
		return
	var face: int = int(want[2]) if want.size() > 2 else (1 if int(want[0]) > 0 else 0)
	var key := "%d/%s/%d" % [int(want[0]), Color(want[1]).to_html(), face]
	if String(model.get_meta("beast_eye", "0/")) == key or (int(want[0]) == 0 and not model.has_meta("beast_eye")):
		return
	if int(want[0]) == 0:
		model.remove_meta("beast_eye")
	else:
		model.set_meta("beast_eye", key)
	model.set_beast_eyes(int(want[0]), Color(want[1]), face)


static func eyes_tick_player() -> void:
	var p = Game.player
	if p == null or p.model == null:
		return
	var m = _m()
	var cl: int = m.cloak.level if m != null and m.cloak != null else 0
	var cb: String = m.cloak.beast_id() if m != null and m.cloak != null else ""
	var b := bid if tier > 0 else cb
	var kcm: bool = Buffs.has("kyubi_chakura") or (cl == 5 and cb == "kurama" and bool(m.cloak.get_meta("link", false)))
	var bary: bool = Buffs.has("barion") or tier == 3
	if cl == 5 and kcm:
		cl = 1   # Bağ Modu yüzü açık: göz görünür
	var rk: bool = Buffs.has("rikudo_sennin") and (tier > 0 or kcm or cl >= 1)
	var hm = p.model.get_meta("haori_mat") if p.model.has_meta("haori_mat") else null
	if hm is ShaderMaterial and is_instance_valid(hm):
		hm.set_shader_parameter("rikudo", 1.0 if rk else 0.0)
	if rk and not bary:
		eyes_apply(p.model, [8, Color(1.0, 0.8, 0.2)])   # canavar modu + Altı Yol Bilge Modu: altın iris, artı bebek
		return
	eyes_apply(p.model, eye_want(b if b != "" else "kurama", cl, tier, kcm, bary))


## Vuruş mekaniği (oyuncu + NPC): Combat.hit_sphere yakın dövüş darbesinde çağırır
static func on_melee(attacker: Node3D, f: Node) -> void:
	var mm = attacker.get_meta("biju_mode") if attacker.has_meta("biju_mode") else null
	if not (mm is Array) or f == null or not is_instance_valid(f) or not f.has_method("apply_status"):
		return
	var b := String(mm[0])
	var t := int(mm[1])
	var pk: Dictionary = PERK.get(b, {})
	var k: float = [0.0, 1.0, 1.4, 2.0][clampi(t, 0, 3)]
	var n := int(attacker.get_meta("biju_hits", 0)) + 1
	attacker.set_meta("biju_hits", n)
	if pk.has("slow"):
		f.apply_status("slow", float(pk["slow"]) * k)
	if pk.has("burn"):
		f.apply_status("burn", float(pk["burn"]) * k)
	if pk.has("stun") and n % int(pk.get("every", 1)) == 0:
		f.apply_status("stun", float(pk["stun"]) * minf(k, 1.5))
	if pk.has("knock") and f is CharacterBody3D:
		var d: Vector3 = (f as Node3D).global_position - attacker.global_position
		d.y = 0.0
		(f as CharacterBody3D).velocity += d.normalized() * float(pk["knock"]) * k + Vector3.UP * 1.5
	if pk.has("acid"):
		# asit: vuruştan sonra üç kez aşındırır (yavaş yanık)
		var tree := attacker.get_tree()
		for i in int(pk["acid"]):
			tree.create_timer(0.6 + i * 0.6).timeout.connect(func():
				if is_instance_valid(f) and is_instance_valid(attacker) and not f.is_dead():
					f.take_hit({"dmg": 1.5 * k, "kind": "light", "knock": 0.0, "attacker": attacker, "no_link": true, "acid": true}))


## NPC: kontrollü taşıyıcı savaşta modunu açar (Chakra Modu; güçlüyse Bağ Modu), 30 sn
static func npc_start(e, b: String) -> void:
	var t := 2 if int(e.get("level") if e.get("level") != null else 100) >= int(LazyFx.g("Modes").POWER_NEED["biju_link"]) else 1
	var mods: Dictionary = (MODS[t] as Dictionary).duplicate()
	var pk: Dictionary = PERK.get(b, {})
	if pk.has("speed"):
		mods["speed"] = float(mods["speed"]) + float(pk["speed"])
	if pk.has("reach"):
		mods["reach"] = float(pk["reach"])
	e.add_buff("biju_mode", 30.0, mods)
	e.set_meta("biju_mode", [b, t])
	e.set_meta("biju_mode_used", true)
	var st := {}
	e.set_meta("biju_look", st)
	LazyFx.g("CloakLook").apply_mode(e.model, st, b, t)
	LazyFx.g("BeastFX").mode_erupt_hit(e, [0.0, 12.0, 18.0, 26.0][clampi(t, 0, 3)], Color(LazyFx.g("CloakLook").DEF.get(b, [0, "", "", Color(1, 0.6, 0.2)])[3]))   # oyuncuyla aynı açılış
	Combat.popup_text(e.global_position + Vector3.UP * (float(e.height) + 1.2), tier_name(t, b), Color(1, 0.8, 0.4))


## NPC mod buff'ı bitti (Modes.npc_buff_ended): görünüş ve vuruş mekaniği kalkar
static func npc_end(e) -> void:
	if e.has_meta("biju_look"):
		LazyFx.g("CloakLook").clear(e.get_meta("biju_look"))
		e.remove_meta("biju_look")
	if e.has_meta("biju_mode"):
		e.remove_meta("biju_mode")
