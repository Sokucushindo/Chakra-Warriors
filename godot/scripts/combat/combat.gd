extends Node
const WeaponStance = preload("res://scripts/combat/weapon_stance.gd")   # silah duruşları (Hafif / Orta / Ağır)
## Dövüş çekirdeği (autoload "Combat"): kapsül hitbox testleri, hasar, hit-stop, hasar sayıları, element tablosu.
## Her savaşçı "fighters" grubundadır ve şunları sağlar: team, radius, height, take_hit(info), is_dead()

const BEATS := {"katon": "fuuton", "fuuton": "raiton", "raiton": "doton", "doton": "suiton", "suiton": "katon"}



## Element üstünlüğü (kekkei genkai dahil, bkz. elements.gd) x hava etkisi (yağmur)
## ---------------------------------------------------------------- kontrol (stun/bağlama) azalan getirisi
## Aynı hedefe 8 sn içinde art arda: süre %100 -> %60 -> %35, dördüncüde 4 sn direnç.
## Kesintisiz kontrol en fazla 3 sn sürer; sonra hedef kurtulur ve 3 sn dirençli olur ("stun at kes" yok).
## Yeni dövüş kuralları (sendeletme, kombo dalları, kombodan jutsuya geçiş, zarsız Kawarimi / blok, yere düşme-kalkma...).
## Arenada olgunlaştı; kullanıcı 2026-11-15'te ana oyuna alınmasını istedi: artık her yerde açık.
var storm := true
const CC := ["stun", "bind", "frozen", "fear", "sleep", "paralyze"]
const CC_MAX := 3.0


## ---------------------------------------------------------------- tek atma (one-shot) güce göre
## Kullanıcı 2026-11-09: "Jigokudō gibi tek atan skilleri güce göre dengeleyelim; adam benden güçlüyse tek atmasın".
## Ortak kural (oyuncu = düşman, AI eşitliği): tek vuruşta canın %60'ından fazlasını götüren darbe ya da execute
## (Kamui, mühür, ruh sökme...) yalnız hedef saldırandan güçsüz/eşitse tam işler. Hedef güçlüyse darbe can oranına
## kırpılır: güç oranı r = saldıran/hedef -> en fazla max_hp * 0.6 * r² (en az %8). Güç: oyuncu Mastery.power, NPC level.
## Saldıran başka bir uzayda mı (Kamui boyutu / iç mekân dünyanın yüzlerce metre üstünde): oradan süren hasar (süreli alan,
## hedefe kilitli tik) geçmez — boyuttan çıkan hâlâ içerideki tekniğin hasarını yiyordu. Oyuncu ve düşman aynı.
func other_space(target: Node, info: Dictionary) -> bool:
	var atk = info.get("attacker")
	if atk == null or not is_instance_valid(atk) or not (atk is Node3D) or not (target is Node3D) or atk == target:
		return false
	return absf((atk as Node3D).global_position.y - (target as Node3D).global_position.y) > 400.0


func power_of(n: Node) -> float:
	if n is Player:
		return float(LazyFx.g("Mastery").power(Game.profile)) if not Game.profile.is_empty() else 1.0
	var lv = n.get("level") if is_instance_valid(n) else null
	return float(lv) if lv != null else 1.0


func execute_ok(atk: Node, target: Node) -> bool:
	if not is_instance_valid(atk) or not is_instance_valid(target) or atk == target:
		return true
	return power_of(target) <= power_of(atk)


## take_hit başında: tek atan darbeyi güce göre kırpar (gerekirse kopya döndürür)
func cap_one_shot(target: Node, info: Dictionary) -> Dictionary:
	var atk = info.get("attacker")
	var mx = float(target.get("max_hp")) if target.get("max_hp") != null else 0.0
	if mx <= 0.0 or not is_instance_valid(atk) or atk == target:
		return info
	if info.has("hp_cap") and float(info.get("dmg", 0.0)) > mx * float(info["hp_cap"]):   # senaryo üst sınırı (ör. yetimin Gedō Mazō'su: tek atmaz)
		info = info.duplicate()
		info["dmg"] = mx * float(info["hp_cap"])
	var dmg = float(info.get("dmg", 0.0))
	if dmg < mx * 0.6 and not bool(info.get("execute", false)):
		return info
	if execute_ok(atk, target):
		return info
	var r = power_of(atk) / maxf(power_of(target), 1.0)
	var out = info.duplicate()
	out["dmg"] = minf(maxf(dmg, mx * 0.6), mx * maxf(0.6 * r * r, 0.08))
	out.erase("execute")
	if float(target.get_meta("_os_pop", 0.0)) < Game.now():
		target.set_meta("_os_pop", Game.now() + 2.0)
		popup_text(target.global_position + Vector3.UP * 2.4, "Direndi!", Color(1.0, 0.8, 0.4))
	return out


## Jinton: Mikiri (Hız salımı): pencere açıkken gelen darbe bulanık bir yan adımla boşa çıkar (en çok "mikiri_n" darbe).
## Oyuncu ve düşman aynı (take_hit başında çağrılır). "sure" darbeler (kaçınılamaz) işlemez. true = kaçtı.
func speed_dodge(target: Node, info: Dictionary) -> bool:
	if target.has_meta("olta_uke") and load("res://scripts/combat/fx/chakra_oltasi_fx.gd").parry(target, info):
		return true   # Chakra oltası: Sao-uke
	# önce sırtında Mugen Kōgai var mı (ucuz): betik yalnız takanda yüklenir — koşulsuz load ilk darbede 50-200 ms derliyordu
	var tm = target.get("model")
	if tm != null and tm.get("look") is Dictionary and str(tm.look.get("back_item", "")) == "mugen_kogai" \
			and load("res://scripts/combat/fx/mugen_kogai_fx.gd").absorb(target, info):
		return true   # Mugen Kōgai: chakralı vuruş yutuldu
	if target.has_meta("kuro_uke") and load("res://scripts/combat/fx/kurosawa_fx.gd").parry(target, info):
		return true   # Kurosawa: Uke-kamae
	if target.has_meta("rai_reflex") and LazyFx.g("RaitonFXC").reflex(target, info):
		return true   # Raiton no Yoroi / Raiton Chakra Modu: refleks şimşek sıçraması
	if not is_instance_valid(target) or int(target.get_meta("mikiri_n", 0)) <= 0 or float(target.get_meta("mikiri_t", 0.0)) < Game.now() or info.get("sure", false):
		return false
	target.set_meta("mikiri_n", int(target.get_meta("mikiri_n")) - 1)
	var atk = info.get("attacker")
	var from: Vector3 = (atk as Node3D).global_position if atk is Node3D and is_instance_valid(atk) else target.global_position - Vector3.FORWARD
	var v: Vector3 = target.global_position - from
	v.y = 0.0
	var side = Vector3(-v.z, 0, v.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
	if side.length() < 0.1:
		side = Vector3.RIGHT
	FX.afterimage(target, 0.5, 0.35)
	var p0: Vector3 = target.global_position
	var p1: Vector3 = p0 + side * 1.8
	p1.y = Game.ground_height(p1.x, p1.z)
	target.global_position = p1
	for q in 3:
		var o = Vector3.UP * (0.4 + q * 0.5)
		LazyFx.g("WindFX").streak(func(u: float) -> Vector3: return p0.lerp(p1, u) + o, 0.15, 0.05, Color(0.95, 0.97, 1.0, 0.7), 0.0, 5)
	popup_text(p1 + Vector3.UP * 2.1, "Iska!", Color(0.75, 0.9, 1.0))
	Sfx.play("whoosh", p1, 1.7)
	return true


## Shinken Shirahadori (kanon: çıplak avuçlarla bıçağı yakalama): pencere açıkken gelen silahlı yakın darbe boşa çıkar,
## saldıran sersemler. Oyuncu ve düşman aynı (take_hit başında çağrılır). true = darbe yakalandı.
func shirahadori_catch(target: Node, info: Dictionary) -> bool:
	if not is_instance_valid(target) or float(target.get_meta("shirahadori_t", 0.0)) < Game.now() or not bool(info.get("melee", false)):
		return false
	var atk = info.get("attacker")
	var armed = bool(info.get("blade", false))
	if not armed and atk is Enemy:
		var lk = atk.get("look")
		armed = lk is Dictionary and String(lk.get("weapon_r", "")) != ""
	if not armed and atk is Player:
		armed = not LazyFx.g("Gear").weapon(Game.profile).is_empty() and bool(Game.profile.get("weapon_drawn", false))
	if not armed:
		return false
	target.remove_meta("shirahadori_t")
	popup_text(target.global_position + Vector3.UP * 2.4, "Shirahadori!", Color(1.0, 0.9, 0.6))
	FX.hit_spark(target.global_position + Vector3.UP * 1.3, Color(1.0, 0.95, 0.8), 1.2)
	Sfx.play("clash", target.global_position, 1.1)
	if is_instance_valid(atk) and atk.has_method("apply_status"):
		atk.apply_status("stun", 1.3)
	return true


## Silahsız vuruşta eller sıkılı yumruk (kullanıcı: yumruklar parmak ucuyla atılıyordu). Avuç/parmakla vurulan tarzlar açık kalır:
## Jūken (Hakke), tıbbi chakra neşteri, kâğıt, mürekkep, kil, kukla ipleri. Oyuncu ve düşman aynı (AI eşitliği).
const PALM_STYLES := ["style_juken", "style_tip", "style_kagit", "style_sumi", "style_kil", "style_akasuna"]
func punch_fist(model, style_id: String, armed: bool, dur: float) -> void:
	if model == null or not is_instance_valid(model) or model.get("overlay") == null:
		return
	var ov = model.overlay
	if armed and "weapons" in model and not (model.weapons as Array).is_empty() and (model.weapons as Array).all(func(w): return String(w["kind"]) == "worn"):
		armed = false   # kolluk (Raikage no Kote): kolda, eller boş -> sıkılı yumruk
	if armed or style_id in PALM_STYLES:
		return
	var tok = randi()
	ov.set_meta("fist_tok", tok)
	ov.fist["Right"] = 1.0
	ov.fist["Left"] = 1.0
	var wov = weakref(ov)   # model silinince yakalanmış düğüm hata basıyordu
	get_tree().create_timer(maxf(0.2, dur)).timeout.connect(func():
		var ox = wov.get_ref()
		if ox != null and is_instance_valid(ox) and int(ox.get_meta("fist_tok", -1)) == tok:
			if float(ox.fist.get("Right", 0.0)) == 1.0:
				ox.fist.erase("Right")
			if float(ox.fist.get("Left", 0.0)) == 1.0:
				ox.fist.erase("Left"))


## Güç farkı (kanon: güçlü ninja zayıfın bağını / yavaşlatmasını kırar). Tekniği yapan hedeften zayıfsa süre güç oranı kadar
## kısalır (Güç 30 -> Güç 80: x0.375, en az x0.2); eşit ya da güçlüyse değişmez. Oyuncu ve düşman aynı kural.
## Kaynak: az önce jutsu yapan (Jutsu.execute) ya da hedefe son vuran (take_hit).
var cc_src: Node = null
var cc_src_t := -99.0
const SLOWS := ["slow", "mud", "chill", "chilled"]


func note_caster(c: Node) -> void:
	cc_src = c
	cc_src_t = Time.get_ticks_msec() / 1000.0


func note_hit(target: Node, info: Dictionary) -> void:
	var a = info.get("attacker")
	if a != null and is_instance_valid(a) and a != target:
		target.set_meta("hit_by", weakref(a))
		target.set_meta("hit_by_t", Time.get_ticks_msec() / 1000.0)


func cc_power_k(n: Node) -> float:
	var now = Time.get_ticks_msec() / 1000.0
	var src: Node = null
	if cc_src != null and is_instance_valid(cc_src) and now - cc_src_t < 2.5 and cc_src != n and hostile(cc_src, n):
		src = cc_src
	elif n.has_meta("hit_by") and now - float(n.get_meta("hit_by_t", -99.0)) < 4.0:
		src = (n.get_meta("hit_by") as WeakRef).get_ref()
	if src == null or not is_instance_valid(src):
		return 1.0
	return clampf(power_of(src) / maxf(power_of(n), 1.0), 0.2, 1.0)


## Bu kilit az önce yapılan bir genjutsudan mı geliyor (kaynağın son tekniği genjutsu kategorisinde)
func _genjutsu_src(n: Node) -> bool:
	var now = Time.get_ticks_msec() / 1000.0
	if cc_src == null or not is_instance_valid(cc_src) or now - cc_src_t > 4.0 or cc_src == n or not cc_src.has_meta("jid"):
		return false
	if now - float(cc_src.get_meta("jid_t", -99.0)) > 6.0:
		return false
	return String(Data.jutsu.get(String(cc_src.get_meta("jid")), {}).get("category", "")) == "genjutsu"


func cc_dur(n: Node, kind: String, d: float) -> float:
	if d <= 0.0:
		return d
	if kind in ["fear", "kokuangyo"] and load("res://scripts/combat/fx/chakura_yoroi_fx.gd").stops_genjutsu(n):
		return 0.0   # Chakura no Yoroi: genjutsu tutmaz
	# genjutsu bağışıklığı (Rinnegan, açık 3 tomoe Sharingan / Mangekyō): genjutsudan gelen her kilit (sersem, korku, bağ, uyku)
	# tutmaz. Eskiden yalnız Sharingan genjutsuları denetliyordu; diğer genjutsular durumu doğrudan uyguluyordu. Oyuncu ve NPC aynı.
	if kind in CC and (kind in ["fear", "kokuangyo"] or _genjutsu_src(n)) and Eyes.genjutsu_resist(n) <= 0.0:
		if float(n.get_meta("_gimm_pop", 0.0)) < Time.get_ticks_msec() / 1000.0:
			n.set_meta("_gimm_pop", Time.get_ticks_msec() / 1000.0 + 2.0)
			_cc_pop(n, "Genjutsu tutmadı")
		return 0.0
	# genjutsuların çoğu hasar vermez, kilitler: atanın jutsu güçlendirmesi (Lanetli Mühür, modlar...) kilidi uzatır / kısaltır
	# (2026-12-16 Discord: Tayuya mührü açıkken genjutsular hiç güçlenmiyordu). Oyuncu ve NPC aynı.
	# Genjutsu ustalığı da kilidi uzatır (Ustalık 100 -> x1.4, en çok x1.6); NPC'de aynı eğri Güç (level) ile. Tutan genjutsu
	# oyuncunun genjutsu ustalığını ayrıca geliştirir (atış başına kazanca ek; hasarsız teknikler ustalıkta geri kalıyordu).
	if kind in CC and _genjutsu_src(n):
		var bm := Buffs.mod("jutsu") if cc_src == Game.player else (float(cc_src.buff_mod("jutsu")) if cc_src.has_method("buff_mod") else 1.0)
		var gv := Mastery.get_v(Game.profile, "genjutsu") if cc_src == Game.player else (float(cc_src.get("level")) if cc_src.get("level") != null else 0.0)
		d *= clampf(bm, 0.5, 1.6) * (1.0 + clampf(gv, 0.0, 150.0) * 0.004)
		if cc_src == Game.player and n.is_in_group("fighters") and float(n.get_meta("_gen_xp_t", -99.0)) < Time.get_ticks_msec() / 1000.0:
			n.set_meta("_gen_xp_t", Time.get_ticks_msec() / 1000.0 + 3.0)   # aynı hedefe aynı genjutsudan bir kez
			Mastery.gain(Game.profile, "genjutsu", 0.25)
	if kind in SLOWS:
		return d * cc_power_k(n)
	if not kind in CC:
		return d
	# kanon: Chibaku Tensei'den güç farkıyla değil yalnız canavar gücüyle çıkılır (Naruto altı kuyrukluyken); sıradan kaçak
	# kayaları kırıp kurtuluyordu (Discord 2026-12-18). Boss / kuyruklu canavarın kısa tutma süresi tekniğin kendisinde
	if kind == "bind" and n.has_meta("chibaku_hold"):
		return d
	var pk = cc_power_k(n)
	if pk < 0.999:
		d *= pk
		if float(n.get_meta("_ccp_pop", 0.0)) < Time.get_ticks_msec() / 1000.0:
			n.set_meta("_ccp_pop", Time.get_ticks_msec() / 1000.0 + 3.0)
			_cc_pop(n, "Kırdı!")
	# kanon teknikler ortak sınırdan muaf (kullanıcı kuralı: anime neyse o) — ör. Kagemane chakra yettikçe tutar
	if kind == "bind" and (n.has_meta("kagemane_hold") or n.has_meta("chibaku_hold") or n.has_meta("gaki_hold") or n.has_meta("mugen_hold")):
		return d
	var now = Time.get_ticks_msec() / 1000.0
	if now < float(n.get_meta("cc_imm", 0.0)):
		_cc_pop(n, "Direnç!")
		return 0.0
	var held = false
	for k in CC:
		if n.has_status(k):
			held = true
	if held:
		if now - float(n.get_meta("cc_start", now)) > CC_MAX:
			n.set_meta("cc_imm", now + 3.0)
			n.set_meta("cc_n", 0)
			_cc_free(n)
			_cc_pop(n, "Kurtuldu!")
			return 0.0
		return d
	var cnt = int(n.get_meta("cc_n", 0)) if now - float(n.get_meta("cc_last", -99.0)) < 8.0 else 0
	if cnt >= 3:
		n.set_meta("cc_imm", now + 4.0)
		n.set_meta("cc_n", 0)
		_cc_pop(n, "Direnç!")
		return 0.0
	n.set_meta("cc_n", cnt + 1)
	n.set_meta("cc_last", now)
	n.set_meta("cc_start", now)
	return d * [1.0, 0.6, 0.35][cnt]


func _cc_free(n: Node) -> void:
	var sts = n.get("statuses")
	if sts is Dictionary:
		for k in CC:
			sts.erase(k)
	if n.get("input_locked") != null:
		n.input_locked = 0.0
	if n is Node3D:
		FX.ring((n as Node3D).global_position + Vector3.UP, Color(0.7, 0.9, 1.0), 3.0, 0.3)


func _cc_pop(n: Node, txt: String) -> void:
	var now = Time.get_ticks_msec()
	if now - int(n.get_meta("cc_pop", 0)) > 1500 and n is Node3D:
		n.set_meta("cc_pop", now)
		popup_text((n as Node3D).global_position + Vector3.UP * 2.3, txt, Color(0.7, 0.9, 1.0))


## ---------------------------------------------------------------- jutsu hasar dengesi
## data/balance.json: her jutsunun ölçülen toplam hasarını rütbesinin hedefine çeken çarpan (tests/dbg_jdmg.gd + tools/balance.py)
var _bal := {}


func jutsu_factor(info: Dictionary) -> float:
	if info.get("melee", false):
		return 1.0
	var a = info.get("attacker")
	if a == null or not is_instance_valid(a) or not a.has_meta("jid"):
		return 1.0
	if Time.get_ticks_msec() / 1000.0 - float(a.get_meta("jid_t", 0.0)) > 12.0:
		return 1.0
	if _bal.is_empty():
		var f = FileAccess.open("res://data/balance.json", FileAccess.READ)
		_bal = JSON.parse_string(f.get_as_text()) if f else {"_": 1}
	return float(_bal.get(String(a.get_meta("jid")), 1.0))


## Hasara göre bekleme KALDIRILDI (kullanıcı 2026-11-08: "güce dayalı cooldown'u kaldır" — alan jutsusu/efsane kademe/modlarla
## beklemeler dakikalara uzuyordu). Bekleme yalnız rütbe süresi (jutsu_cd). Oyuncu ve AI aynı kural.
const DMG_CD := false
func note_jutsu_dmg(atk, info: Dictionary, dmg: float) -> void:
	if not DMG_CD:
		return
	if info.get("melee", false) or atk == null or not is_instance_valid(atk) or not atk.has_meta("jid") or dmg <= 0.0:
		return
	var jid = String(atk.get_meta("jid"))
	if atk is Player:
		if atk.combat:
			atk.combat.note_jutsu_dmg(jid, dmg)
	elif atk.has_method("note_jutsu_dmg"):
		atk.note_jutsu_dmg(jid, dmg)


## Hasar -> toplam bekleme (sn): güç çarpanına bölünmüş ~800 hasar -> ~60 sn
static func dmg_cd(dmg: float, power_mult: float) -> float:
	return 4.0 + dmg / maxf(1.0, power_mult) * 0.07


## ---------------------------------------------------------------- jutsu bekleme süresi (oyuncu ve düşman aynı kural)
## Rütbeye (kademe) göre taban; verideki süre yalnız kademe ortalamasına göre ±%20-40 karakter katar
const CD_TIER := [4.0, 6.0, 9.0, 12.0, 18.0, 28.0]
const CD_AVG := [5.5, 5.2, 8.0, 11.5, 16.3, 35.5]
const CD_UTIL := ["transform", "stealth", "sensor", "utility", "heal", "revive", "teleport", "clone", "counter", "summon"]


## SHURIKENJUTSU (2026-12-10, kullanıcı: "shurikenjutsular attıkça gelişsin ve cooldown'ı düşürsün"): gerçek alet atılan teknikler
## (shuriken / kunai / senbon / telli silah) shurikenjutsu ustalığını büyütür; ustalık bekleme süresini kısaltır (50 -> x0.67, 100 -> x0.5).
## Chakradan yapılmış "shuriken"ler (Rasenshuriken, Mizu / Suna Shuriken, Chidori Senbon) alet değil: dahil değil. Yapay zekâ aynı kural.
const SHURI_J := ["kage_shuriken_no_jutsu", "kage_senbon", "shuriken_kage_bunshin_no_jutsu", "sarutobi_shuriken_tajuu", "genei_taju_shuriken",
	"soshuriken_no_jutsu", "soshujin", "soshoryu", "ito_buki_arashi", "buki_kuchiyose", "kaifujutsu_shuriken", "tenchu", "kushi_kunai", "jouro_senbon",
	"uchiha_ryu_shurikenjutsu_ikazuchi_sanren", "fuma_senpu_fusha", "fuma_shuriken_roheki", "fuma_kazaguruma_rendan", "fuma_kaiten_yaiba",
	"fuma_tenrai_shuriken", "fuma_ito_fusha", "fuma_bakufu_shuriken", "fuma_kaeshi_fusha", "fuma_kaze_guruma", "shiranui_fukibari",
	"shiranui_senbon_ame", "shiranui_tenketsu_bari", "shiranui_kasumi_bari", "shiranui_kage_bari", "shiranui_kagenui_bari", "shiranui_senbon_ogi",
	"shiranui_kuchibari_kaeshi", "shiranui_senbon_shigure", "hagoromo_hane_shuriken", "kawara_shuriken", "rensha", "samidare_kekka",
	"nadeshiko_shinku_enbu", "taiton_reppu_shuriken", "jiton_jakuho_no_sojin", "sogazan", "kusari_sogazan", "kaminarimon_denji_hoko",
	"kaminarimon_denki_ito"]


## Shurikenjutsu ustalığına göre bekleme çarpanı (alet tekniği değilse 1)
func shuri_cd(jid: String, mastery: float) -> float:
	if not jid in SHURI_J:
		return 1.0
	return 1.0 / (1.0 + maxf(mastery, 0.0) / 100.0)


func jutsu_cd(j: Dictionary) -> float:
	if j.has("bijuu") or String(j.get("virtual", "")) != "":
		return float(j.get("cd", 6.0))   # göz / canavar teknikleri kendi süresini kullanır
	var t = clampi(int(j.get("tier", 2)), 0, 5)
	var raw = float(j.get("cd", CD_AVG[t]))
	if String(j.get("shape", "")) in CD_UTIL:
		return maxf(raw, CD_TIER[t])
	return snappedf(CD_TIER[t] * clampf(raw / CD_AVG[t], 0.8, 1.4), 0.5)


## Blok jutsuya karşı: küçük jutsu çoğunlukla bloklanır, büyük jutsu bloğu deler (geçen hasar oranı)
const BLOCK_PASS := [0.25, 0.3, 0.4, 0.55, 0.75, 0.9]


func block_pass(info: Dictionary, melee_pass: float) -> float:
	if info.has("tier"):
		return BLOCK_PASS[clampi(int(info["tier"]), 0, 5)]
	return melee_pass


## SİLAH BLOĞU (2026-12-05, kullanıcı: "düz vuruş ve kenjutsu bloğu, stamina bitene kadar"): silahı çekili savunan düz vuruşları
## ve kenjutsu tekniklerini hasarsız tutar, her tutuş stamina yer; stamina yetmezse blok kırılır. Ninjutsu / büyük teknik silahla
## tutulmaz (tam geçer). Oyuncu ve yapay zekâ aynı kural (player_combat / enemy take_hit).
const WB_LIGHT := 8.0    # hafif düz vuruş
const WB_HEAVY := 16.0   # ağır / fırlatan vuruş
func weapon_blockable(info: Dictionary) -> bool:
	if not info.has("tier"):
		return true
	var a = info.get("attacker")
	if a == null or not is_instance_valid(a) or not a.has_meta("jid"):
		return info.get("melee", false)
	if Time.get_ticks_msec() / 1000.0 - float(a.get_meta("jid_t", 0.0)) > 12.0:
		return info.get("melee", false)
	return String((Data.jutsu.get(String(a.get_meta("jid")), {}) as Dictionary).get("category", "")) == "kenjutsu"


func weapon_block_cost(info: Dictionary) -> float:
	var c := WB_HEAVY if String(info.get("kind", "light")) in ["heavy", "launch"] or float(info.get("launch", 0.0)) > 0.0 else WB_LIGHT
	if info.has("tier"):
		c += 5.0 * maxf(0.0, float(info["tier"]))   # kenjutsu tekniği: rütbesi büyüdükçe daha çok yorar
	return c * WeaponStance.guard_cost(String(info.get("wst", "orta")))   # silah duruşu: Ağır bloğu çok yorar, Hafif az


func element_mult(atk: String, dfn: String) -> float:
	return LazyFx.g("Elements").mult(atk, dfn) * LazyFx.g("Elements").env_mult(atk)


## Bir noktanın savaşçının kapsülüne (boyutuna göre) değip değmediği
## TEMAS KURALI (ölçülmüş vuruşlar): isabet vuran gerçek uzuvdan (yumruk / ayak) — o uzuv rakibin gövdesine değmeli.
## Adımın "eff" alanı hangi uzuv; BodyMech her kare konumunu yazar. Yoksa INF (eski geniş alan kuralı kullanılır).
const CONTACT_R := 0.2   # uzuv kalınlığı + giysi payı (kapsül gövdenin içinde kalır)
func contact_pt(model: Node, ks) -> Vector3:
	if not (ks is Dictionary) or not ks.has("eff") or model == null or not ("overlay" in model) or model.overlay == null:
		return Vector3.INF
	if String(ks["eff"]).begins_with("rod"):   # vuran uç silahın kendisi (Kongōnyoi): sap boyunca değen nokta
		return LazyFx.g("KongoFX").contact(model, String(ks["eff"]))
	var bm = model.overlay._bm
	if bm == null or not bm.eff_w.has(ks["eff"]):
		return Vector3.INF
	return bm.eff_w[ks["eff"]]   # bilek; yumruk boğumu / ayak sırtı payı CONTACT_R içinde


## Uzuv şu an düşman bir gövdeye değiyor mu (yan etkisiz sınama; isabet sonra hit_sphere ile bir kez)
func touching(attacker: Node3D, pt: Vector3, r: float) -> bool:
	if dbg_hits != null:
		dbg_hits.append([pt, r, Time.get_ticks_msec(), "active", attacker])
	var hq := hurt_query(pt, r)
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == attacker or not is_instance_valid(f):
			continue
		if f.has_meta("_hurt") and not hq.has(f):   # fizik sorgusu dışarıda bıraktı (body_hit de aynı kararı verir): erken ele
			continue
		var fr0 = f.get("radius")
		if fr0 != null and not f.has_method("hit_test"):
			var fp0: Vector3 = f.global_position
			var reach0: float = r + float(fr0) + 0.2
			if absf(fp0.x - pt.x) > reach0 or absf(fp0.z - pt.z) > reach0:
				continue
		if f.is_dead() or not hostile(attacker, f):
			continue
		if body_hit(hq, pt, f, r):
			return true
	return false


## Yaklaşma mesafesi: vuruş anında uzvun gövde yüzeyine tam değeceği gövde-gövde boşluğu (ölçülmüş adım; yoksa -1)
func contact_stand(model: Node, ks, my_radius: float) -> float:
	if not (ks is Dictionary) or not ks.has("eff_fw") or model == null or model.overlay == null:
		return -1.0
	var bm = model.overlay._bm
	var s: float = bm._s if bm != null and bm._s > 0.0 else 1.0
	return maxf(0.0, float(ks["eff_fw"]) * s - model.overlay.rt_now.z - my_radius - 0.06)


## GÖVDE (2026-12-06, kullanıcı): içte dar fizik kapsülü (gövdeler iç içe girmesin) + dışta yalnız hasar algılayan Hurtbox Area3D.
## Vuruş kürelerine (hit_sphere / touching) cevap veren dıştaki alandır; fizik kapsülü yalnız hareket çarpışması.
const HURT_LAYER := 1 << 19   # yalnız hurtbox alanları (hiçbir gövde bu katmanı taramaz)
const PHYS_K := 0.75          # fizik kapsülü yarıçapı = hurtbox yarıçapı x bu
const BLOCK_DOT := 0.3        # blok ön açısı: saldıranın yönü · yüz yönü bundan büyükse tutulur (oyuncu ve yapay zekâ)


## Gövdenin fizik kapsülünü (iç, dar) ve hurtbox alanını (dış, n.radius / n.height) boyuna göre kurar / günceller
func fit_body(n: Node3D) -> void:
	var r: float = float(n.radius)
	var h: float = float(n.height)
	for c in n.get_children():
		if c is CollisionShape3D and c.shape is CapsuleShape3D and not c.has_meta("limb"):
			c.shape.radius = r * PHYS_K
			c.shape.height = maxf(h, r * PHYS_K * 2.0 + 0.01)
			c.position.y = h * 0.5
			break
	if n.has_method("hit_test"):
		return   # dev canavarlar parça kutularıyla vurulur
	var a: Area3D = n.get_node_or_null("Hurtbox")
	if a == null:
		a = Area3D.new()
		a.name = "Hurtbox"
		a.collision_layer = HURT_LAYER
		a.collision_mask = 0
		a.monitoring = false
		a.monitorable = true
		var cs := CollisionShape3D.new()
		cs.shape = CapsuleShape3D.new()
		a.add_child(cs)
		n.add_child(a)
		n.set_meta("_hurt", a)
	var cap: CapsuleShape3D = (a.get_child(0) as CollisionShape3D).shape
	cap.radius = r
	cap.height = maxf(h, r * 2.0 + 0.01)
	(a.get_child(0) as CollisionShape3D).position.y = h * 0.5


var _hq: PhysicsShapeQueryParameters3D = null
var _hq_s: SphereShape3D = null
## Küreye değen hurtbox alanlarının sahipleri (sahip -> true)
func hurt_query(center: Vector3, radius: float) -> Dictionary:
	var out := {}
	var w := get_viewport().find_world_3d()
	if w == null:
		return out
	if _hq == null:
		_hq = PhysicsShapeQueryParameters3D.new()
		_hq_s = SphereShape3D.new()
		_hq.shape = _hq_s
		_hq.collide_with_areas = true
		_hq.collide_with_bodies = false
		_hq.collision_mask = HURT_LAYER
	_hq_s.radius = maxf(radius, 0.01)
	_hq.transform = Transform3D(Basis(), center)
	for res in w.direct_space_state.intersect_shape(_hq, 256):
		var a = res.get("collider")
		if a is Area3D and is_instance_valid(a):
			out[a.get_parent()] = true
	return out


## Bu noktadaki küre gövdeye değiyor mu: hurtbox'ı olan için alan sorgusu (hq), olmayan için kapsül hesabı
func body_hit(hq: Dictionary, point: Vector3, f: Node3D, extra: float) -> bool:
	if f.has_meta("_hurt"):
		return hq.has(f)
	return capsule_hit(point, f, extra)


## BLOK tuttu (oyuncu ve yapay zekâ ortak): önden tutulan yakın dövüş darbesinde saldıran geri seker
var _blk := false
func note_block(target: Node3D, info: Dictionary) -> void:
	_blk = true
	var atk = info.get("attacker")
	if not info.get("melee", false) or not (atk is CharacterBody3D) or not is_instance_valid(atk) or atk == target:
		return
	var back: Vector3 = atk.global_position - target.global_position
	back.y = 0.0
	if back.length() > 0.01:
		atk.velocity += back.normalized() * 5.0


func capsule_hit(point: Vector3, f: Node3D, extra: float) -> bool:
	if f.has_method("hit_test"):  # dev canavarlar: parça kutularıyla isabet
		return f.hit_test(point, extra)
	var base = f.global_position
	var h: float = f.height
	var y = clampf(point.y, base.y + f.radius, base.y + h - f.radius)
	var c = Vector3(base.x, y, base.z)
	var reach: float = f.radius + extra
	return reach >= 0.0 and point.distance_squared_to(c) <= reach * reach


## Yere devirme kuralı (oyuncu + NPC ortak): yalnız tekniği gerçekten havaya kaldıran (launch >= 3) ya da çok sert iten
## (knock >= 14) vuruş devirir; diğer ağır vuruşlar sendeletir (eskiden her jutsu vuruşu yere atıyordu)
## Kawarimi kütüğü: kişinin durduğu yerde, göğüs hizasında belirir; darbenin yönüne devrilip yere düşer, bir kez seker, sonra kaybolur.
## Kabuklu gövde + iki ucunda açık renk kesit (oyuncu ve düşman aynısını kullanır).
var _log_mesh: Mesh = null
func kawarimi_log(at: Vector3, push := Vector3.ZERO) -> void:
	# kütük ağı bir kez kurulur (gövde + iki kesit tek ağda; 2026-12-03 savaş profili: her vücut değiştirmede üç ağ + üç malzeme kuruluyordu)
	if _log_mesh == null:
		var b := MB.new()
		b.add("cyl", Vector3.ZERO, Vector3(0.42, 1.1, 0.42), Color(0.42, 0.28, 0.16), Vector3.ZERO, 12)
		b.add("cyl", Vector3(0, 0.555, 0), Vector3(0.37, 0.02, 0.37), Color(0.84, 0.7, 0.46), Vector3.ZERO, 12)
		b.add("cyl", Vector3(0, -0.555, 0), Vector3(0.41, 0.02, 0.41), Color(0.84, 0.7, 0.46), Vector3.ZERO, 12)
		_log_mesh = b.build(LazyFx.g("Props").toon())
	var root = Node3D.new()
	var body = MeshInstance3D.new()
	body.mesh = _log_mesh
	root.add_child(body)
	get_tree().current_scene.add_child(root)
	var d = Vector3(push.x, 0, push.z)
	d = d.normalized() if d.length() > 0.1 else Vector3(0, 0, 1).rotated(Vector3.UP, randf() * TAU)
	var gy = at.y
	root.global_position = at + Vector3.UP * 1.0
	root.rotation.y = atan2(d.x, d.z)   # devrilme ekseni: darbe yönüne doğru yatar
	var land = at + d * 0.9 + Vector3.UP * 0.22
	land.y = gy + 0.22
	var tw = root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "rotation:x", PI * 0.5, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(root, "global_position:x", land.x, 0.38)
	tw.tween_property(root, "global_position:z", land.z, 0.38)
	tw.tween_property(root, "global_position:y", land.y, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.set_parallel(false)
	tw.tween_callback(func(): Sfx.play("hit_heavy", land, 1.5, 0.35))
	tw.tween_property(root, "global_position:y", land.y + 0.16, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "global_position:y", land.y, 0.1).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.3)
	tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(root.queue_free)


## Kombo sendelemesi (arena kuralları): saldıran kombonun ortasındaysa, yediren darbe hangi yoldan gelirse gelsin (silah, tarzın
## özel etkisi, ek darbe) rakip saldıranın SIRADAKİ vuruşuna kadar sendeler — ara vermeden sürdürülen kombo kopmaz.
## Kombonun son vuruşunda / kombo dışında 0 döner (olağan sendeleme süresi).
## Kombo ortasındaki darbe (arena kuralları): hangi yoldan gelirse gelsin (tarzın gölgesi, yılanı, zinciri, gecikmeli etkisi)
## rakibi sendeletir ve erişilemeyecek kadar uzağa / yükseğe atmaz; tam fırlatma bitiriş vuruşuna ve kombo dallarına kalır.
func combo_shape(info: Dictionary) -> Dictionary:
	if not storm or info.get("juggle", false) or info.get("force_down", false) or combo_stun(info.get("attacker")) <= 0.0:
		return info
	info = info.duplicate()
	info["combo_hold"] = true
	info["knock"] = minf(float(info.get("knock", 2.0)), 4.5)
	if float(info.get("launch", 0.0)) > 2.5:
		info["launch"] = 2.5   # kombo ortasında yere serilmez (yerdeki rakibe kombo sürmez, kalkarken dokunulmaz): ayakta sendeler
	return info


func combo_stun(atk) -> float:
	if atk == null or not is_instance_valid(atk):
		return 0.0
	if atk is Player:
		var pc = atk.combat
		if pc == null or pc.action != "attack" or pc.air_attack or pc.branch != "" or pc.step < 0 or pc.step >= pc.COMBO.size() - 1:
			return 0.0
		return clampf(float(pc._combo(pc.step)["dur"]) - float(pc.t) + float(pc._combo(pc.step + 1)["hit"]) + 0.6, 0.0, 2.3)
	if atk is Enemy and atk.state == "attack" and not atk.key_step.is_empty() and atk.combo_left > 1 and atk.key_step.get("mv", {}).is_empty():
		var sts: Array = atk.KEYED.steps(String(atk.key_step["id"]))
		var i = int(atk.key_step["i"])
		var spd0 = float(sts[i]["len"]) / maxf(0.05, float(atk.key_step["len"]))
		return clampf(float(atk.key_step["len"]) - float(atk.state_t) + float(sts[(i + 1) % sts.size()]["hit"]) / spd0 + 0.6, 0.0, 2.3)
	return 0.0


## Saldıranın vuruşa ne kadar önce başladığı (sn): savunan, hazırlığı görebildiyse bloklar. Fırlatılan / jutsu darbesi: hep görülür.
func windup_of(atk) -> float:
	if atk == null or not is_instance_valid(atk):
		return 99.0
	if atk is Player:
		return float(atk.combat.t) if atk.combat and atk.combat.action == "attack" else 99.0
	if "state" in atk and "state_t" in atk and atk.state == "attack":
		return float(atk.state_t)
	return 99.0


## Yere çarpma anı (düşen dövüşçü): toz, yer halkası, tok ses; sert çakılmada toprak parçaları + sarsıntı
func down_impact(who: Node3D, hard: bool) -> void:
	var at = who.global_position
	FX.dust(at, 1.3 if hard else 0.8)
	FX.ring(at + Vector3.UP * 0.05, Color(0.9, 0.86, 0.75), 4.5 if hard else 2.6, 0.3)
	Sfx.play("hit_heavy", at, 0.7 if hard else 0.9, 0.9 if hard else 0.6)
	if hard:
		VFX.debris(at + Vector3.UP * 0.1, Color(0.45, 0.38, 0.28), 10, 6.0, 0.22)
		if Game.world and Game.player and at.distance_to(Game.player.global_position) < 25.0:
			Game.world.env.add_shake(0.5)


func knocks_down(info: Dictionary) -> bool:
	return float(info.get("launch", 0.0)) >= 3.0 or float(info.get("knock", 0.0)) >= 14.0


## Oyuncunun yanındaki savaşan kişi sayısı (oyuncu dahil): 40 m içinde yaşayan takım arkadaşı / dost / görev müttefiki.
## Klon, çağrı, yapı sayılmaz. Ninja düşman grupları bu kadar kişi gelir (yalnızken 1, bir dostla 2 ...): 3-4 kişinin
## yalnız oyuncuyu sersemletip kilitlemesi (stunlock) adil değildi.
func party_size() -> int:
	var pl = Game.player
	if pl == null:
		return 1
	var n = 1
	for f in get_tree().get_nodes_in_group("fighters"):
		if f == pl or not is_instance_valid(f) or f.get("team") != "player":
			continue
		if f is ShadowClone or f is Summon or f is ClanConstruct or f.is_dead():
			continue
		if (f as Node3D).global_position.distance_to(pl.global_position) < 40.0:
			n += 1
	return n


## Ninja grubunun boyu: takım sayısı kadar, en çok "cap" (olayın eski üst sınırı)
func foe_count(cap: int) -> int:
	return clampi(party_size(), 1, maxi(1, cap))


## YAKALANMA (kanon: büyük teknik tetikteki rakibe değmez; isabeti açık getirir — Lee'nin havaya kaldırıp Omote Renge'si,
## Naruto'nun Neji'ye alttan / klonla gelişi, Kakashi'nin Zabuza'yı köpeklerle tutup Chidori'si). Yakalanmış rakip
## büyük jutsudan kaçamaz: sersem / bağlı / donmuş / uykuda / korkuda, sendeliyor / yerde / havada savrulmuş,
## kendi saldırısının ya da mühürünün içinde, ya da saldıran arkasında. Oyuncu ve düşman aynı.
## KALKAN (kullanıcı 2026-11-16: "alınan hasar -%" indirimleri kaldırıldı). Kanon savunma teknikleri yüzde indirim değil:
##  · fiziksel engel (Susanoo, kum / kemik / kristal / taş zırh, kubbe, duvar, kalkan) darbeyi EMER, kırılınca söner
##  · içinden geçirme (Kamui, yerin altı, su beden, ikame beden, Yata aynası; eski armor <= 0.05) süre boyunca darbe boşa gider
##  · güç modları (Bilge, kuyruk örtüsü, Sekiz Kapı, Karma, yemek, tapınak...; melee/speed/jutsu artıranlar) indirim almaz
## Buffs.add / Fighter.add_buff her armor < 1 buff'ı buradan geçirir; kalkan buff'ın ömrüne bağlıdır. Oyuncu ve düşman aynı.
const MODE_KEYS := ["melee", "speed", "jutsu"]
const ARMOR_FORMS := ["kessho_yoroi", "bone_armor", "domu", "raiton_armor", "yoton_yoroi", "raigeki_no_yoroi", "iwa_no_yoroi", "koka",
	"suna_no_yoroi", "nenkin_yoroi", "hiruko", "jugo_kalkan", "kurogane_tsubasa"]
func armor_to_shield(n: Node, bname: String, mods: Dictionary) -> Dictionary:
	var a = float(mods.get("armor", 1.0))
	if a >= 1.0:
		return mods
	mods = mods.duplicate()
	mods.erase("armor")
	var mode := false
	for k in MODE_KEYS:
		if float(mods.get(k, 1.0)) > 1.0:
			mode = true
	if (mode and not bname in ARMOR_FORMS) or n == null or not is_instance_valid(n):
		return mods
	if a <= 0.05:
		set_shield(n, bname, -1.0)
	else:
		set_shield(n, bname, float(n.get("max_hp")) * (1.0 - a) * 0.6)
	if not mods.has("_desc"):
		mods["_desc"] = "kalkan: darbeyi emer, kırılınca söner" if a > 0.05 else "darbeler boşa gider"
	return mods


## hp < 0: içinden geçirme (her darbe boşa). regen: darbe almadan 3 sn sonra saniyede %12 dolar (Susanoo yeniden şekillenir).
func set_shield(n: Node, bname: String, hp: float, regen := false) -> void:
	var sh: Dictionary = n.get_meta("shields", {})
	sh[bname] = {"hp": hp, "max": hp, "regen": regen, "t": 0.0}
	n.set_meta("shields", sh)


func _shield_alive(n: Node, bname: String) -> bool:
	if n is Player:
		return Buffs.active.has(bname)
	return "buffs" in n and (n.buffs as Dictionary).has(bname)


## Gelen hasarı kalkanlarla karşılar; kalanı döner (<= 0: darbe tamamen tutuldu, tepki yok).
func absorb(n: Node, dmg: float) -> float:
	if dmg <= 0.0 or not n.has_meta("shields"):
		return dmg
	var sh: Dictionary = n.get_meta("shields")
	var now = Game.now()
	var pos: Vector3 = (n as Node3D).global_position + Vector3.UP * 1.5
	for bname in sh.keys():
		if not _shield_alive(n, bname):
			sh.erase(bname)
			continue
		var s: Dictionary = sh[bname]
		if float(s["max"]) < 0.0:
			popup_text(pos, "Iska!", Color(0.75, 0.9, 1.0))
			return 0.0
		if s["regen"] and float(s["hp"]) < float(s["max"]):
			s["hp"] = minf(float(s["max"]), float(s["hp"]) + float(s["max"]) * 0.12 * maxf(0.0, now - float(s["t"]) - 3.0))
		s["t"] = now
		if float(s["hp"]) <= 0.0:
			continue
		var took = minf(float(s["hp"]), dmg)
		s["hp"] = float(s["hp"]) - took
		dmg -= took
		if float(s["hp"]) <= 0.0:
			popup_text(pos, "Kalkan kırıldı!", Color(1.0, 0.6, 0.4))
			FX.hit_spark(pos, Color(0.7, 0.85, 1.0), 1.6)
			Sfx.play("hit_heavy", pos, 0.8)
		if dmg <= 0.0:
			FX.hit_spark(pos, Color(0.6, 0.8, 1.0), 0.8)
			return 0.0
	if sh.is_empty():
		n.remove_meta("shields")
	return dmg


## Chakra tükenmesi (kanon: dövüşü chakra bitirir — Kakashi Sharingan'dan sonra yığıldı, Sasuke chakrası bitince
## Orochimaru'yu tutamadı): chakrası %12'nin altındaki ninja yavaşlar (x0.8). Kawarimi chakra ister (KAWARIMI_COST).
## Oyuncu ve düşman aynı (Player.status_speed, Fighter.step_move).
const KAWARIMI_COST := 8.0
func exhaust_k(n: Node) -> float:
	if not ("chakra" in n) or not ("max_chakra" in n) or float(n.max_chakra) <= 20.0:
		return 1.0
	if float(n.chakra) < float(n.max_chakra) * 0.12:
		if not n.has_meta("tukendi"):
			n.set_meta("tukendi", true)
			popup_text((n as Node3D).global_position + Vector3.UP * 2.3, "Chakra tükendi", Color(0.6, 0.75, 1.0))
		return 0.8
	if n.has_meta("tukendi") and float(n.chakra) > float(n.max_chakra) * 0.2:
		n.remove_meta("tukendi")
	return 1.0


## GİZLİLİK (2026-11-16): "stealth" buff'ları (Kakuremino, Suiton Kakuremino, yer altı, Meisaigakure...) eskiden yalnız
## "Gizlisin" yazıyordu, hiçbir düşman / gözcü bakmıyordu. Ortak kural — gizli hedef görülmez, şunlar hariç:
##  · saldırırken / mühür dizerken (gizlilik bozulur) ya da 2.5 m'den yakında
##  · Byakugan / Rinnegan / Tenseigan / Jōgan her gizlenmeyi görür; Sharingan chakra gizlenmesini görür ama örtüyü (cloth) değil
##  · örtü (Kakuremino) kokuyu saklamaz: Inuzuka koklar
##  · örtünün kalitesi (stealth 0..1, ustalıktan) bakanın ustalığından düşükse usta ninja seçer (Konohamaru'nun yatay desenli örtüsü)
## Oyuncu ve düşman aynı (düşmanın gizlenmesi oyuncunun dostlarını / takımını da aynı kuralla şaşırtır).
func stealth_of(n: Node) -> float:
	var q := 0.0
	if n is Player:
		for b in Buffs.active.values():
			q = maxf(q, float(b["mods"].get("stealth", 0.0)))
	elif "buffs" in n:
		for b in (n.buffs as Dictionary).values():
			q = maxf(q, float(b["mods"].get("stealth", 0.0)))
	return q


## ALGILAMA (kanon algılayıcı ninja): algılama tekniği (Kanchi, Kagura Shingan, Kekkai Tengai Hōjin...) atanın menzili
## içinde gizlenmiş herkes görülür. Oyuncu ve düşman aynı; düşman algılayıcı oyuncunun gizlenmesini bozar.
func start_sensing(n: Node, r: float, dur: float) -> void:
	n.set_meta("sense_r", r)
	n.set_meta("sense_until", Game.now() + dur)


func sensing_r(n: Node) -> float:
	if n == null or not is_instance_valid(n) or Game.now() > float(n.get_meta("sense_until", 0.0)):
		return 0.0
	return float(n.get_meta("sense_r", 0.0))


## KUSAGAKURE ("Çimende Saklı Köy", 2026-12-01): Kusa'nın uzun çimen öbeklerinde (çimen gölgelendiricisiyle AYNI gürültü:
## shaders/grass.gdshader b == 16) duran kişi 7 m'den uzaktan görülmez. Saldırınca / az önce vurduysa (heard) görünür; Byakugan / Rinnegan /
## Tenseigan / Jōgan, algılayıcı ve Inuzuka (koku) görür. Oyuncu ve NPC aynı kural.
static func _ghash(p: Vector2) -> float:
	var p3 := Vector3(p.x, p.y, p.x) * 0.1031
	p3 = Vector3(p3.x - floorf(p3.x), p3.y - floorf(p3.y), p3.z - floorf(p3.z))
	var d := p3.dot(Vector3(p3.y, p3.z, p3.x) + Vector3.ONE * 33.33)
	p3 += Vector3.ONE * d
	var r := (p3.x + p3.y) * p3.z
	return r - floorf(r)


static func _gnoise(p: Vector2) -> float:
	var i := Vector2(floorf(p.x), floorf(p.y))
	var f := p - i
	var u := f * f * (Vector2(3, 3) - 2.0 * f)
	return lerpf(lerpf(_ghash(i), _ghash(i + Vector2(1, 0)), u.x), lerpf(_ghash(i + Vector2(0, 1)), _ghash(i + Vector2(1, 1)), u.x), u.y)


func tall_grass_at(p: Vector3) -> bool:
	var v: Dictionary = Game.village("kusa")
	if v.is_empty():
		return false
	var xz := Vector2(p.x, p.z)
	if xz.distance_to(Vector2(float(v["x"]), -float(v["y"]))) > float(v["r"]) * 0.95:
		return false
	if Game.road_dist(p.x, p.z) < 3.5:
		return false   # yol / meydan: çimen yok
	if _on_lane(xz):
		return false   # ev tabanı / bahçe yolu / meydan maskesi (gölgelendirici road_tex G-R): çimen çizilmez
	if _gnoise(xz * 0.03) * 0.7 + _gnoise(xz * 0.11) * 0.3 > 0.545:
		return false   # toprak avlu (gölgelendiricilerle aynı maske): çimen yok
	var tz := _gnoise(xz * 0.045) * 0.7 + _gnoise(xz * 0.21) * 0.3
	return tz > 0.55   # gölgelendiricide uzun çimen smoothstep(0.48, 0.62) — yarı boydan uzun olan kısım


## RoadMap.lanes (ev tabanı, bahçe yolu, meydan; dünya xz) 16 m hücrelere bölünmüş önbellek; şerit sayısı değişince yeniden kurulur
var _lane_grid := {}
var _lane_n := -1
func _on_lane(xz: Vector2) -> bool:
	var RM = load("res://scripts/world/road_map.gd")
	var ls: Array = RM.lanes
	if ls.size() != _lane_n:
		# yalnız yeni eklenenler işlenir: her yeni patikada dünyanın bütün şeritleri baştan bölünüyordu (Kusa'da yarım saniyede bir 60-80 ms)
		if ls.size() < _lane_n or _lane_n < 0:
			_lane_n = 0
			_lane_grid.clear()
		var kv: Dictionary = Game.village("kusa")   # uzun çimen yalnız Kusa'da (tall_grass_at)
		var kc := Vector2(float(kv["x"]), -float(kv["y"]))
		var kr := float(kv["r"]) + 40.0
		var from := _lane_n
		_lane_n = ls.size()
		for li in range(from, ls.size()):
			var ln: Array = ls[li]
			var a: Vector2 = ln[0]
			var e: Vector2 = ln[1]
			if absf(a.x - kc.x) > kr or absf(a.y - kc.y) > kr:
				continue
			var hw: float = float(ln[2]) + 0.8
			var x0 := int(floorf((minf(a.x, e.x) - hw) / 16.0)); var x1 := int(floorf((maxf(a.x, e.x) + hw) / 16.0))
			var z0 := int(floorf((minf(a.y, e.y) - hw) / 16.0)); var z1 := int(floorf((maxf(a.y, e.y) + hw) / 16.0))
			for gx in range(x0, x1 + 1):
				for gz in range(z0, z1 + 1):
					var key := Vector2i(gx, gz)
					if not _lane_grid.has(key):
						_lane_grid[key] = []
					_lane_grid[key].append(ln)
	var cell: Array = _lane_grid.get(Vector2i(int(floorf(xz.x / 16.0)), int(floorf(xz.y / 16.0))), [])
	for ln in cell:
		var a: Vector2 = ln[0]
		var e: Vector2 = ln[1]
		var ab := e - a
		var t := clampf((xz - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if xz.distance_to(a + ab * t) < float(ln[2]) + 0.8:
			return true
	return false


## Savaş duruşu yalnız gerçek İSABETTE (2026-12-02 Discord: "boşa sallayınca değil, canlıya / antrenman ekipmanına vurunca"):
## vuran oyuncuysa ve vurulan canlı ya da antrenman kuklasıysa duruş 5 sn açılır (darbe alınca açılması player.gd'de)
static func landed(info: Dictionary, target: Node) -> void:
	var at = info.get("attacker")
	if at != null and at == Game.player and is_instance_valid(at) and target != at:
		at.fight_until = maxf(float(at.fight_until), Game.now() + 5.0)


func _grass_hidden(viewer: Node, n: Node) -> bool:
	if not (n is Node3D) or not (viewer is Node3D) or not tall_grass_at((n as Node3D).global_position):
		return false
	if (viewer as Node3D).global_position.distance_to((n as Node3D).global_position) < 7.0:
		return false
	if viewer.has_meta("heard"):
		var hd: Array = viewer.get_meta("heard")
		if hd[0] == n and Game.now() < float(hd[1]):
			return false
	if n is Player:
		var pc = n.get("combat")
		if pc != null and String(pc.action) in ["attack", "cast", "throw"]:
			return false
	elif "state" in n and String(n.state) in ["attack", "cast", "throw"]:
		return false
	var ek = int(viewer.get_meta("eyes").get("kind", 0)) if viewer.has_meta("eyes") else 0
	if ek in [2, 6, 7, 8] or sensing_r(viewer) > 0.0:
		return false
	if viewer.get("arch") is Dictionary and String(viewer.arch.get("clan", "")) == "inuzuka":
		return false
	return true


func hidden_from(viewer: Node, n: Node) -> bool:
	if viewer == null or n == null or not is_instance_valid(viewer) or not is_instance_valid(n):
		return false
	if n == Game.player and viewer != n and Cheats.on("invis"):
		return true   # hile: düşmanlara görünmez
	if get_tree().has_group("kemuri_bulut") and load("res://scripts/combat/fx/kemuridama_fx.gd").veiled(viewer, n):
		return true
	if _grass_hidden(viewer, n):
		return true
	var q = stealth_of(n)
	if q <= 0.0:
		return false
	if viewer.has_meta("heard"):   # az önce bu gizli saldırgandan darbe yedi: sesten / acıdan yönünü bilir
		var hd: Array = viewer.get_meta("heard")
		if hd[0] == n and Game.now() < float(hd[1]):
			return false
	var dv = (viewer as Node3D).global_position.distance_to((n as Node3D).global_position)
	if dv < 2.5:
		return false
	if dv <= sensing_r(viewer):
		return false   # algılayıcı chakrayı hisseder: göze dayalı gizlenme ondan kaçamaz (kanon: Karin, Kanchi)
	if n is Player:
		var pc = n.get("combat")
		if pc != null and String(pc.action) in ["attack", "cast", "throw"]:
			return false
	elif "state" in n and String(n.state) in ["attack", "cast", "throw"]:
		return false
	var cloth = String(n.get_meta("stealth_kind", "")) == "cloth"
	var ek = int(viewer.get_meta("eyes").get("kind", 0)) if viewer.has_meta("eyes") else 0
	if ek in [2, 6, 7, 8]:
		return false
	if ek in [1, 4, 5] and not cloth:
		return false
	if cloth and viewer.get("arch") is Dictionary and String(viewer.arch.get("clan", "")) == "inuzuka":
		return false
	var vs = float(viewer.get("skill")) if viewer.get("skill") != null else 0.5
	return q >= 1.0 or q > vs


## Bağın kaynağı: bağlayan jutsu (cc_src'nin son tekniği). Nawanuke yalnız fiziksel bağı çözer (kanon: ip / tel / düğüm).
func tag_bind(n: Node) -> void:
	var jid := ""
	var now = Time.get_ticks_msec() / 1000.0
	if cc_src != null and is_instance_valid(cc_src) and now - cc_src_t < 3.0 and cc_src.has_meta("jid"):
		jid = String(cc_src.get_meta("jid"))
	n.set_meta("bind_jid", jid)


## Fiziksel bağ mı: element yok (gölge / kum / ağaç / su / ateş bağları elementli), Nara / Sabaku / Senju klan tekniği değil,
## genjutsu değil. Kaynağı bilinmeyen bağ (alet: tel, ip, kusari) fiziksel sayılır.
func bind_physical(n: Node) -> bool:
	var jd: Dictionary = Data.jutsu.get(String(n.get_meta("bind_jid", "")), {})
	if jd.is_empty():
		return true
	if String(jd.get("element", "")) != "" or String(jd.get("category", "")) in ["genjutsu", "dojutsu", "senjutsu", "kekkei_genkai"]:
		return false
	return not String(jd.get("clan", "")) in ["nara", "sabaku", "senju", "uzumaki", "aburame"]


const CAUGHT_STATUS := ["stun", "bind", "frozen", "sleep", "fear", "kokuangyo", "mud"]
func caught(n: Node, attacker: Node = null) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	if n.has_method("has_status"):
		for s in CAUGHT_STATUS:
			if n.has_status(s):
				return true
	if n is Player:
		var pc = n.get("combat")
		if pc != null and String(pc.action) in ["attack", "cast", "throw", "hitstun", "knockdown", "charge"]:
			return true
	elif "state" in n and String(n.state) in ["attack", "cast", "throw", "hitstun", "knockdown", "charge"]:
		return true
	if attacker is Node3D and is_instance_valid(attacker) and n is Node3D and n.has_method("face_dir") and not Eyes.byakugan_on(n):   # Byakugan 360° görür: arkadan yakalanmaz
		var to_a: Vector3 = (attacker as Node3D).global_position - (n as Node3D).global_position
		to_a.y = 0.0
		if to_a.length() > 0.5 and n.face_dir().dot(to_a.normalized()) < -0.35:   # arkadan (~110°+)
			return true
	return false


## Dostça / kurallı dövüş rakibi mi (dostla idman, sokak düellosu, klan düellosu, rakip takım, Akatsuki sınavı):
## kimse araya girmez — köy ninjaları yardıma koşmaz, takım arkadaşları / korumalar / çağrılar vurmaz. Tüm türler tek yerde
## (2026-11-30: köyün yardım kodu yalnız "duel" tarafını tanıyordu; dostla idman rakibine köy ninjaları saldırıyordu).
func friendly_bout(e: Node) -> bool:
	if e == null or not is_instance_valid(e):
		return false
	return e.has_meta("spar") or e.has_meta("duel_rival") or e.has_meta("ct_duel") or String(e.get_meta("faction", "")) == "duel"


## Kare içi önbellek (2026-12-02 profil: 30 kişilik savaşta saniyede ~10 bin çağrı, aynı çiftler karede defalarca soruluyor).
## Düşmanlık bir kare içinde değişmez; yalnız ana iş parçacığında (model iş parçacıkları ortak sözlüğe yazmaz).
var _hc := {}
var _hc_f := -1
var _main_tid := OS.get_main_thread_id()
## Kombo kırılması (2026-12-03 Discord önerisi): aynı saldırgandan kısa aralıklarla art arda COMBO_BREAK_N yakın dövüş vuruşu
## yiyen (oyuncu ya da NPC, aynı kural) son vuruşta geri savrulur ve sendeler: takip fırsatı. Sersemletme ortak "stun" kuralından
## geçer (art arda kilitlemeye karşı direnç dahil). Vuruşlar arası COMBO_GAP_MS'den uzun ara sayacı sıfırlar.
const COMBO_BREAK_N := 4
const COMBO_GAP_MS := 900
const COMBO_STUN := 1.2
var _combo_rec := {}
func _combo_break(attacker: Node, f: Node, inf: Dictionary) -> void:
	if not inf.get("melee", false) or attacker == null or not is_instance_valid(attacker) or inf.get("juggle", false):
		return
	var now := Time.get_ticks_msec()
	var key := f.get_instance_id()
	var rec = _combo_rec.get(key)
	if rec == null or int(rec[0]) != attacker.get_instance_id() or now - int(rec[2]) > COMBO_GAP_MS:
		rec = [attacker.get_instance_id(), 0, now]
	rec[1] = int(rec[1]) + 1
	rec[2] = now
	if int(rec[1]) >= COMBO_BREAK_N:
		rec[1] = 0
		inf["knock"] = maxf(float(inf.get("knock", 2.0)), 9.0)
		inf["stun"] = maxf(float(inf.get("stun", 0.0)), COMBO_STUN)
		inf["combo_break"] = true
		popup_text((f as Node3D).global_position + Vector3.UP * 2.3, "Kombo!", Color(1.0, 0.82, 0.35))
	_combo_rec[key] = rec
	if _combo_rec.size() > 400:
		_combo_rec.clear()


func hostile(a: Node, b: Node) -> bool:
	if a == b or b == null or a == null:
		return false
	if OS.get_thread_caller_id() != _main_tid:
		return _hostile(a, b)
	var fr := Engine.get_process_frames()
	if fr != _hc_f:
		_hc_f = fr
		_hc.clear()
	var k := a.get_instance_id() * 1000003 + b.get_instance_id()
	var v = _hc.get(k)
	if v == null:
		v = _hostile(a, b)
		_hc[k] = v
	return v


func _hostile(a: Node, b: Node) -> bool:
	if is_instance_valid(Ceremony.cur) and (a == Game.player or b == Game.player):
		return false   # tören sahnesi sürerken kimse oyuncuyu hedef almaz (af töreninde av ninjaları, nöbetçiler)
	# zincire vurulmuş götürülürken (2026-12-10 oyuncu: "tutuklu gidiyorum, yine dalıyorlar"): eli kolu bağlı tutukluya kimse saldırmaz,
	# o da kimseye; zinciri kırınca (dövüş aşaması) kural kalkar
	if (a == Game.player or b == Game.player) and String(LazyFx.g("Capture").phase) == "transport":
		return false
	# öfke krizi (kontrolü kaybeden jinchūriki): canavar herkese saldırır, dostlar dahil; onlar da kendini korur
	if (a.has_meta("berserk") or b.has_meta("berserk")) and not (a is Prey or b is Prey):
		return a.get("hp") != null and b.get("hp") != null
	if a is Prey or b is Prey:   # av hayvanı: yalnız oyuncu (ve klonu / çağrısı) avlar; köy takımları, haydutlar karışmaz
		var o = b if a is Prey else a
		return o == Game.player or o is ShadowClone or (o is Summon and o.get("owner_f") == Game.player)
	# dostça idman / düello: rakip yalnız oyuncuyla dövüşür; yandaki ninjalar, takım arkadaşların, başka düşmanlar karışmaz
	var fa_b := friendly_bout(a)
	if fa_b or friendly_bout(b):
		return (b if fa_b else a) == Game.player
	var ta = a.get("team"); var tb = b.get("team")
	if ta == null or tb == null:
		return false
	if (a == Game.player and b.has_meta("war_neutral")) or (b == Game.player and a.has_meta("war_neutral")):
		return false   # cephede tarafsız oyuncuya iki taraf da dokunmaz (WarFront; vurursan döner: Enemy.take_hit)
	if tb == "dummy" or ta == "dummy":
		return ta != tb
	if ta == "enemy" and tb == "enemy":
		return faction_hostile(String(a.get_meta("faction", "")), String(b.get_meta("faction", "")))
	return ta != tb and ta != "neutral" and tb != "neutral"


## Oyuncuya düşman olanlar kendi aralarında: köy ninjaları/av ekipleri kaçakları ve canavarları avlar; kuyruklu canavar herkese saldırır;
## haydut ve kaçak birbirine dokunmaz (yalnız oyuncuya düşman herkes aynı takımdaydı, köy ninjaları canavara hiç vurmuyordu)
const LAW := ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "hunter", "samurai"]
func faction_hostile(fa: String, fb: String) -> bool:
	if fa == "" or fb == "" or fa == fb:
		return false
	if fa == "beast" or fb == "beast":
		return true
	if (fa in LAW and fb in ["rogue", "akatsuki"]) or (fb in LAW and fa in ["rogue", "akatsuki"]):
		return true
	if WorldRelations.at_war(fa, fb):
		return true   # savaştaki iki köyün ninjaları karşılaştıkları her yerde dövüşür (cephe: WarFront)
	return false


## Küre içinde kalan düşman savaşçılara vurur. Vurulanları döndürür.
## Kaçak ninja (nukenin) köylüyle konuşmadan vurur: hasarlı vuruşu alandaki köylüye / köy ninjasına / klan sakinine değerse
## o kişi yerinde gerçek savaşçıya döner (Crime.attack — konuşmadaki "Saldır!" ile aynı) ve aynı vuruşu yer.
## Köyüne bağlı oyuncuda yok: düz vuruş yanlışlıkla suç sayılmasın (yalnız konuşmadan saldırır).
func _rogue_strike(attacker: Node3D, center: Vector3, radius: float, info: Dictionary) -> void:
	if not attacker is Player or float(info.get("dmg", 0.0)) <= 0.0 or info.get("heal", false):
		return
	# köyüne bağlıyken vuruş köylünün içinden geçer: antrenmanda / dövüşte yanlışlıkla değen vuruş suç ve kalıcı düşmanlık
	# doğurmuyordu (2026-11-29 kullanıcı: "köylüye yanlışlıkla vursan hemen kaçak oluyorsun"). Bağlıyken saldırı yalnız konuşmadan.
	if not Orgs.is_rogue():
		return
	# kaçakken köylüye inen her gerçek vuruş saldırıdır (konuşmadaki "saldır" seçeneğine gerek yok); kimse görmezse alarm çalmaz
	for v in get_tree().get_nodes_in_group("talkers"):
		if not is_instance_valid(v) or not v is Villager or not v.visible or v.is_queued_for_deletion() or v.has_meta("friend_id"):   # dostuna yanlışlıkla değen vuruş saldırı değil (bilerek: konuşmadaki "Saldır!")
			continue
		var d: Vector3 = v.global_position + Vector3.UP * 0.9 - center
		if d.length() < radius + 0.5:
			var ne = LazyFx.g("Crime").on_struck(v)
			if ne != null and is_instance_valid(ne) and ne.has_method("take_hit"):
				var inf2 = info.duplicate()   # köylüyü dövüşe çeviren vuruş ona da işler (eskiden ilk vuruş boşa gidiyordu)
				inf2["attacker"] = attacker
				if not inf2.has("dir"):
					var dd: Vector3 = ne.global_position - attacker.global_position
					dd.y = 0
					inf2["dir"] = dd.normalized() if dd.length() > 0.01 else -attacker.global_transform.basis.z
				ne.take_hit(inf2)


var dbg_hits = null   # hata ayıklama görünümü (hitbox videosu): dizi verilirse her isabet küresi kaydedilir
func hit_sphere(attacker: Node3D, center: Vector3, radius: float, info: Dictionary, exclude: Array = []) -> Array:
	var hits: Array = []
	_blk = false
	var hq := hurt_query(center, radius)
	WorldDamage.impact(center, radius, info)   # ağaçlar/evler yanar, devrilir, yıkılır
	_rogue_strike(attacker, center, radius, info)
	if String(info.get("element", "")) == "fuuton" and get_tree().has_group("kemuri_bulut"):
		load("res://scripts/combat/fx/kemuridama_fx.gd").wind(center, radius)   # rüzgâr dumanı dağıtır
	for f in get_tree().get_nodes_in_group("fighters"):
		if not is_instance_valid(f):
			continue
		# Mevcut fizik hurtbox sorgusu kesin olarak dışarıda bıraktıysa
		# pahalı takım/düşmanlık ve dar faz sorgusuna girme.
		if f.has_meta("_hurt") and not hq.has(f):
			continue
		# önce ucuz uzaklık elemesi: gövdesi (yarıçap + boy) alana erişemeyecek kadar uzaktakiler için düşmanlık sorgusu yok
		var fr0 = f.get("radius")
		if fr0 != null and not f.has_method("hit_test"):
			var reach0: float = radius + float(fr0) + float(f.height) + 0.5
			var fp0: Vector3 = f.global_position
			if absf(fp0.x - center.x) > reach0 or absf(fp0.z - center.z) > reach0:
				continue
		if f in exclude or not hostile(attacker, f) or f.is_dead():
			continue
		if body_hit(hq, center, f, radius):
			var inf = info.duplicate()
			inf["attacker"] = attacker
			inf["_r"] = radius   # alan genişliği: geniş alandan kaçış tam değil, sıyırır (Player.take_hit)
			if not inf.has("dir"):
				var d: Vector3 = f.global_position - attacker.global_position
				d.y = 0
				inf["dir"] = d.normalized() if d.length() > 0.01 else -attacker.global_transform.basis.z
			_combo_break(attacker, f, inf)
			f.take_hit(inf)
			hits.append(f)
			if inf.get("melee", false):
				_lion_drain(attacker, f)
				if attacker.has_meta("biju_mode"):
					LazyFx.g("BijuModes").on_melee(attacker, f)   # kuyruklu chakra modunun vuruş mekaniği (oyuncu + NPC)
				if attacker.has_meta("doku_n"):
					load("res://scripts/combat/fx/doku_fx.gd").on_melee(attacker, f)
				Eyes.juken_hit(attacker, f)   # Byakugan: tenketsu (oyuncu + NPC)
				if attacker.has_meta("gyojin"):   # Samehada Yūgō: ısırık chakra emer + NPC can çalar (oyuncunun can çalması buff'ta)
					var mc2 = f.get("max_chakra")
					if mc2 != null and f.get("chakra") != null and attacker.get("chakra") != null:
						var dr: float = minf(float(f.get("chakra")), float(mc2) * 0.06)
						f.set("chakra", float(f.get("chakra")) - dr)
						attacker.set("chakra", minf(float(attacker.get("max_chakra")), float(attacker.get("chakra")) + dr))
					if not attacker is Player and attacker.get("hp") != null:
						attacker.hp = minf(float(attacker.max_hp), float(attacker.hp) + float(inf.get("dmg", 0.0)) * 0.15)
				if f.has_meta("rai_reflex"):
					LazyFx.g("RaitonFXC").contact_shock(f, attacker)   # şimşek zırhına dokunan çarpılır
	if attacker is Player:
		for n in get_tree().get_nodes_in_group("ambient_team"):
			if is_instance_valid(n) and not n.dead and capsule_hit(center, n, radius):
				provoke(n)
	if dbg_hits != null:
		dbg_hits.append([center, radius, Time.get_ticks_msec(), ("block" if _blk else "hit") if not hits.is_empty() else "miss", attacker])
	if not hits.is_empty() and info.get("hitstop", 0.0) > 0.0:
		_hitstop_hits(attacker, hits, info["hitstop"])
	return hits


## Karamatsu no Mai (kanon): kemik dikenli bedene yakın dövüşle vuran kendini saplar — darbenin gücü kadar kendine zarar,
## kemiklere çarpan darbe büyük ölçüde boşa gider. Oyuncu (PlayerModes) ve düşman (Enemy.take_hit) aynı fonksiyonu çağırır.
func larch_counter(def: Node3D, info: Dictionary) -> bool:
	var on = Buffs.has("karamatsu") if def is Player else (def.get("buffs") != null and def.buffs.has("karamatsu"))
	if not on or not info.get("melee", false):
		return false
	var atk = info.get("attacker")
	var dmg = float(info.get("dmg", 0.0))
	info["dmg"] = dmg * 0.25
	if atk is Node3D and is_instance_valid(atk) and atk.has_method("take_hit") and not atk.is_dead():
		var heavy = String(info.get("kind", "light")) == "heavy"
		atk.take_hit({"dmg": dmg * (1.6 if heavy else 1.1) + 6.0, "knock": 4.0, "kind": "heavy" if heavy else "light", "bleed": 3.0,
			"attacker": def, "dir": (atk.global_position - def.global_position).normalized()})
		VFX.debris(atk.global_position + Vector3.UP, Color(0.75, 0.05, 0.05), 8, 5.0, 0.25)
		popup_text(atk.global_position + Vector3.UP * 2.3, "Kemiklere saplandı!", Color(1.0, 0.85, 0.7))
	return true


## Jūho Sōshiken (kanon): aslan başları dokunduğu kişinin chakra ağını emer — oyuncunun chakrası azalır,
## düşmanın (chakra değeri yok) ağı kısa süre kapanır; emen taraf chakra kazanır. Oyuncu ve düşman aynı kural.
func _lion_drain(attacker: Node3D, f: Node3D) -> void:
	var on = Buffs.active.has("juho_soshiken") if attacker is Player else (attacker.get("buffs") != null and attacker.buffs.has("juho_soshiken"))
	if not on or not is_instance_valid(f):
		return
	if f is Player:
		f.chakra = maxf(0.0, f.chakra - 6.0)
	else:
		f.apply_status("sealed", 1.2)
	if attacker is Player:
		attacker.chakra = minf(attacker.max_chakra, attacker.chakra + 4.0)
	FX.burst(f.global_position + Vector3.UP * 1.1, {"amount": 6, "life": 0.35, "tex": FX.tex_spark, "size": 0.35, "vmin": 1.5, "vmax": 3.5, "dir": (attacker.global_position - f.global_position).normalized(),
		"colors": [Color(0.75, 0.9, 1.0, 1), Color(0.35, 0.65, 1.0, 0)]})


## Oyuncu yolda yürüyen köy takımından birine vurdu (tarafsız NPC'ye darbe geçmez): takım saldırıya geçer.
## Kaçaksan zaten avcın — suç sayılmaz; köylüysen "köy takımına saldırı" suçu.
func provoke(n: Node) -> void:
	if not n.is_in_group("ambient_team"):
		return
	if not Orgs.is_rogue():
		return   # köyüne bağlıyken yanlışlıkla değen vuruş takımı düşmana çevirmez (2026-11-29: "takımca gezen geninlere vurabiliyorum")
	var at =get_tree().current_scene.find_child("AmbientTeams", true, false)
	if at != null and at.has_method("provoke"):
		at.provoke(n)


## Dev saldırı alanı: origin (yerde) önündeki yelpaze dilimine giren HER düşmana vurur — boy farkı önemsiz
## (Susanoo, kuyruklu canavar, dev çağrılar: küre isabeti yerdeki küçük hedefi ıskalıyordu).
## half_deg: yelpazenin yarım açısı; reach: yatay menzil; height: origin'den yukarı kapsanan yükseklik.
func hit_zone(attacker: Node3D, origin: Vector3, dir: Vector3, reach: float, half_deg: float, height: float, info: Dictionary, exclude: Array = []) -> Array:
	var hits: Array = []
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.ZERO
	WorldDamage.impact(origin + dir * reach * 0.55, reach * 0.45, info)
	var cmin = cos(deg_to_rad(half_deg))
	_rogue_strike(attacker, origin + dir * reach * 0.55, reach * 0.55, info)
	if attacker is Player:
		for n in get_tree().get_nodes_in_group("ambient_team"):
			if is_instance_valid(n) and not n.dead and (n.global_position - origin).length() < reach + 1.0:
				provoke(n)
	for f in get_tree().get_nodes_in_group("fighters"):
		if not is_instance_valid(f) or f == attacker or f in exclude:
			continue
		var v: Vector3 = f.global_position - origin
		var fr: float = f.radius if "radius" in f else 0.5
		if f.has_method("hit_test"):
			fr = maxf(fr, float(f.height) * 0.3)
		if v.y < -3.0 - fr or v.y > height:
			continue
		var vh = Vector3(v.x, 0, v.z)
		var dh = vh.length()
		if dh > reach + fr:
			continue
		if dir != Vector3.ZERO and dh > fr + reach * 0.15 and vh.normalized().dot(dir) < cmin:
			continue
		if not hostile(attacker, f) or f.is_dead():
			continue
		var inf = info.duplicate()
		inf["attacker"] = attacker
		if not inf.has("dir"):
			inf["dir"] = vh.normalized() if dh > 0.01 else dir
		f.take_hit(inf)
		hits.append(f)
	if not hits.is_empty() and info.get("hitstop", 0.0) > 0.0:
		_hitstop_hits(attacker, hits, info["hitstop"])
	return hits


func nearest_enemy(from: Node3D, max_d: float, dir := Vector3.ZERO, cone := -1.0) -> Node3D:
	var best: Node3D = null
	if max_d < 0.0:
		return null
	var bd2: float = max_d * max_d
	var origin: Vector3 = from.global_position
	var smoke_fx = load("res://scripts/combat/fx/kemuridama_fx.gd") if get_tree().has_group("kemuri_bulut") else null
	for f in get_tree().get_nodes_in_group("fighters"):
		if not is_instance_valid(f) or f == from:
			continue
		var v: Vector3 = f.global_position - origin
		var d2: float = v.length_squared()
		if d2 > bd2:
			continue
		if not hostile(from, f) or f.is_dead():
			continue
		if smoke_fx != null and smoke_fx.veiled(from, f):
			continue
		if dir != Vector3.ZERO and cone > -1.0:
			var vf = Vector3(v.x, 0, v.z).normalized()
			if vf.dot(dir) < cone:
				continue
		bd2 = d2
		best = f
	return best


## Vuruş anında oyunu kısa süre yavaşlat (Storm hissi). Gerçek zamanla ölçülür.
var hitstop_until = 0
var base_time_scale = 1.0  # Sharingan vb. yavaş çekim için
## Algı yavaşlaması (Sharingan / dojutsu modu): dünya yavaşlar, oyuncu NORMAL hızda kalır (telafi çarpanı).
## Vuruş duraksaması (hitstop) telafi edilmez: o an herkes donar.
var self_slow := false


func player_comp() -> float:
	if not self_slow or hitstop_until > 0 or base_time_scale >= 0.999:
		return 1.0
	return 1.0 / maxf(0.1, base_time_scale)


## Vuruş duraksaması yalnız oyuncunun içinde olduğu vuruşta: uzaktaki NPC-NPC dövüşü bütün dünyayı yavaşlatıyordu
## (15 kişilik dövüşte duraksamalar üst üste binip oyun sürekli 0.05 hızda kalıyordu)
func _hitstop_hits(attacker, hits: Array, t: float) -> void:
	var pl = Game.player
	if pl != null and (attacker == pl or pl in hits):
		hitstop(t)
	elif Engine.has_meta("hs_skip"):
		Engine.set_meta("hs_skip", float(Engine.get_meta("hs_skip")) + t)


func hitstop(t: float) -> void:
	hitstop_until = maxi(hitstop_until, Time.get_ticks_msec() + int(t * 1000.0))
	Engine.time_scale = 0.05


var _grass_t := 0.0
func _process(_dt: float) -> void:
	_grass_t -= _dt
	if _grass_t <= 0.0:
		_grass_t = 0.5
		if Game.player != null and is_instance_valid(Game.player) and tall_grass_at(Game.player.global_position):
			Buffs.add("cimen_gizli", 0.7, {"_name": "Çimende Gizli", "_desc": "uzun çimende 7 m ötesinden görülmezsin"})
	if hitstop_until > 0 and Time.get_ticks_msec() >= hitstop_until:
		hitstop_until = 0
		Engine.time_scale = base_time_scale
	elif hitstop_until == 0 and absf(Engine.time_scale - base_time_scale) > 0.001:
		Engine.time_scale = base_time_scale


var quiet := false   # görsel denetim testleri: hasar sayısı/yazı yok


func damage_number(pos: Vector3, amount: float, col := Color(1, 0.9, 0.3), crit := false) -> void:
	if quiet or not _pop_ok(pos):
		return
	# yazı havuzu (2026-12-03 savaş profili: 30 sn'de ~530 hasar yazısı düğümü kurulup siliniyordu): biten yazı gizlenip yeniden kullanılır
	var l: Label3D = null
	while not _num_pool.is_empty() and l == null:
		var o = _num_pool.pop_back()
		if is_instance_valid(o) and o.is_inside_tree() and not o.is_queued_for_deletion():
			l = o
	if l == null:
		l = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.fixed_size = true
		l.font_size = 48
		l.outline_size = 12
		l.outline_modulate = Color(0.1, 0.05, 0.05)
		get_tree().current_scene.add_child(l)
	l.text = str(int(round(amount)))
	l.pixel_size = 0.0018 if not crit else 0.0026
	l.modulate = col
	l.transparency = 0.0
	l.visible = true
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	var tw = l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 1.4, 0), 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "transparency", 1.0, 0.35).set_delay(0.45)   # renk saydamlığı her karede yazı ağını yeniden kuruyordu
	tw.chain().tween_callback(func():
		if is_instance_valid(l):
			if _num_pool.size() < 40:
				l.visible = false
				_num_pool.append(l)
			else:
				l.queue_free())


var _num_pool: Array = []


## Yazı kurulsun mu: kameradan 45 m'den uzaktaki okunmaz; kalabalıkta oyuncunun 8 m dışındaki yazılar (hasar sayısı dahil)
## saniyede en çok ~12 (her yazı bir metin ağı kurar)
func _pop_ok(pos: Vector3) -> bool:
	var pcam := get_viewport().get_camera_3d()
	if pcam != null and pcam.global_position.distance_squared_to(pos) > 2025.0:
		return false
	if not FX.seen(pos, 1.5):   # kameranın arkasında / ekran dışında: yazı kurulmaz
		return false
	var nowp := Time.get_ticks_msec()
	_pop_tok = minf(6.0, _pop_tok + (nowp - _pop_ms) * 0.012)
	_pop_ms = nowp
	if Game.player != null and Game.player.global_position.distance_squared_to(pos) > 64.0:
		if _pop_tok < 1.0:
			return false
		_pop_tok -= 1.0
	return true


var _pop_tok := 6.0
var _pop_ms := 0
func popup_text(pos: Vector3, text: String, col := Color(1, 1, 1)) -> void:
	if quiet:
		return
	if not _pop_ok(pos):
		return
	var l = Label3D.new()
	l.text = Keys.fix(text)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0016
	l.font_size = 40
	l.outline_size = 10
	l.modulate = col
	get_tree().current_scene.add_child(l)
	pos += Vector3(randf_range(-0.5, 0.5), randf_range(0.0, 0.4), randf_range(-0.5, 0.5))
	l.global_position = pos
	var tw = l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position", pos + Vector3(0, 1.0, 0), 0.9)
	tw.tween_property(l, "transparency", 1.0, 0.4).set_delay(0.6)   # renk saydamlığı her karede yazı ağını yeniden kuruyordu
	tw.chain().tween_callback(l.queue_free)
