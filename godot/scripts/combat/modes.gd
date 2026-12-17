extends RefCounted
## Modlar (Tab > Modlar, tek tuş B): bedeni / durumu bir süre değiştiren her şey jutsu yuvasında değil burada.
## Sekmede seçili mod B'ye dokununca açılır (kademeli modlarda bir kademe yükselir), B basılı tutulunca kapanır.
## Kanon bedeller: jinchūriki pelerini (kontrolsüz: bedeni yakar, öfke krizi; kontrollü: chakra yer), Sekiz Kapı (bedeni yırtar: can),
## Sennin Modu (doğa enerjisi tükenir), mod jutsuları (kendi süresi + bekleme), Baryon Modu (bitince canavar bitkin düşer).
## AI eşitliği: NPC'ler aynı mod jutsularını kendi jutsu listesinden atar (süre / bekleme aynı), jinchūriki NPC pelerini EnemyJin.

## Mod olan jutsular (yuvaya takılmaz; eski kayıtlarda yuvadakiler buraya geçer)
const MODE_JUTSU := ["kyubi_chakura_modo", "barion_modo", "cho_modo", "yoton_chakura_modo", "sennin_modo", "hakuja_sennin_modo",
	"rikudo_sennin_modo", "rikudo_senjutsu", "senninka", "jugo_ofke", "juin_ni_no_dankai", "tsukuyomi_mode", "tenseigan_chakura_modo",
	"hoshigaki_gyojin", "raiton_chakura_modo", "raiton_armor", "raigeki_no_yoroi", "doton_iwa_no_yoroi", "sanmai_no_shinka"]

## Sistem modları (jutsu değil): sıra sekmedeki sıra
const SYSTEM := ["cloak", "kurama_link", "biju", "biju_chakra", "biju_link", "biju_baryon", "gates", "sage"]

const NAMES := {"cloak": "Jinchūriki Pelerini", "kurama_link": "Kurama Bağ Modu", "biju": "Bijū Modu", "gates": "Hachimon Tonkō", "sage": "Sennin Mōdo (sözleşme diyarı)",
	"jugo_ofke": "Senninka (Jūgo ichizoku)", "senninka": "Senninka (doğa bedeni)"}   # aynı adlı modlar sekmede ayrışsın
const DESC := {
	"cloak": "Canavarın chakrası bedenini sarar: Sürüm 1 (kuyruk kuyruk) → Sürüm 2. Kontrol etmiyorsan bedenini yakar ve öfke krizine sürükler; kontrol ediyorsan chakranı yer.",
	"kurama_link": "Kurama ile tam güven: altın Kurama pelerini, chakra kolları. Kurama kendi chakrasını verir, bedelini az chakrayla ödersin.",
	"biju": "Canavarın tam bedeni, senin iradenle. Kontrol etmeyen için öfke krizi demektir; kontrol eden için en büyük güç. Chakra hızla erir.",
	"gates": "Sekiz Kapı: her kapı gücünü ve hızını katlar, ama kaslarını yırtar — açıkken canın erir. Sekizinci kapı ölümdür.",
	"sage": "Kımıldamadan doğa enerjisi topla, sonra bilge gibi savaş. Enerji tükenince mod biter.",
	"biju_chakra": "Canavarının chakrası bedenini ince bir örtü gibi sarar (Kyūbi Chakra Modu'nun karşılığı): her canavarın kendi dokusu ve vuruş gücü. Açık kaldıkça chakra yer.",
	"biju_link": "Canavarınla tam güven: onun kuyrukları ve parçaları seninle (Kurama Bağ Modu'nun karşılığı). Canavar kendi chakrasını verir.",
	"biju_baryon": "İkinizin yaşam gücü çekirdek gibi kaynaşır: kısa süre her şeyi aşan güç. Açıkken can erir; bitince canavarın bitkin düşer, Baryon uzun süre kapalı.",
}
const COST := {"cloak": "Kontrolsüz: can yanar, öfke krizi • Kontrollü: chakra", "kurama_link": "Az chakra", "biju": "Çok chakra", "gates": "Can (kapı başına artar)", "sage": "Doğa enerjisi",
	"biju_chakra": "Chakra", "biju_link": "Az chakra", "biju_baryon": "Can erir; bitince canavar bitkin (15 dk Baryon yok)"}


static func _m():
	return Game.player.combat.modes if Game.player and Game.player.combat else null


## Kurama da öteki canavarlar gibi aynı üç kademe satırından açılır (2026-12-08 kullanıcı: "link mode niye Kurama'ya özel,
## en başta çıkıyor"): Chakra Modu = Kyūbi Chakura Mōdo, Bağ Modu = Kurama Bağ Modu, Baryon = Barion Mōdo
const KURAMA_OF := {"biju_chakra": "kyubi_chakura_modo", "biju_link": "kurama_link", "biju_baryon": "barion_modo"}
const KURAMA_ONLY := ["kurama_link", "kyubi_chakura_modo", "barion_modo"]
static func _kur(id: String) -> String:
	if KURAMA_OF.has(id) and TailedBeasts.player_jinchuriki() == "kurama":
		return String(KURAMA_OF[id])
	return id


static func is_mode_jutsu(jid: String) -> bool:
	return jid in MODE_JUTSU


static func name_of(id: String) -> String:
	if _kur(id) != id:
		return name_of(_kur(id))
	if id in ["biju_chakra", "biju_link", "biju_baryon"]:
		return LazyFx.g("BijuModes").tier_name(["biju_chakra", "biju_link", "biju_baryon"].find(id) + 1)
	if NAMES.has(id):
		return String(NAMES[id])
	return String(Data.jutsu.get(id, {}).get("name", id))


## Sekmede gösterilecek bütün modlar (kilitliler dahil): sistem modları + öğrenilmiş ya da öğrenilebilir mod jutsuları
static func all_ids() -> Array:
	var o: Array = SYSTEM.duplicate()
	o.erase("kurama_link")
	for j in MODE_JUTSU:
		if Data.jutsu.has(j) and not j in KURAMA_ONLY:
			o.append(j)
	return o


## Sahip olunan mod (2026-12-08 kullanıcı: "sahip olunmayan mod görünmesin"): kaynağı oyuncuda var mı (canavar, yol, sözleşme,
## öğrenilmiş teknik). Güç / dinlenme / güven gibi geçici kilitler sahipliği bozmaz: mod listede kalır, nedeni yazar.
static func owned(id: String) -> bool:
	var jin: String = TailedBeasts.player_jinchuriki()
	match id:
		"cloak", "biju_chakra", "biju_link", "biju_baryon":
			return jin != ""
		"biju":
			return jin != "" and jin != "raiju"
		"gates":
			return LegendPaths.joined("kapi")
		"sage":
			var m = _m()
			return m != null and not m.sage_contracts().is_empty()
	return id in Game.profile.get("learned", []) or (id in KURAMA_ONLY and jin == "kurama")


static func owned_ids() -> Array:
	var o: Array = all_ids().filter(func(i): return owned(String(i)))
	if "sage" in o:   # sözleşmeden gelen Sennin Modu varken aynı modun teknik kopyası listede ikinci kez görünmesin
		o.erase("sennin_modo")
	return o


## Modların Güç şartı (2026-12-08 kullanıcı: "modların belli güç seviyeleri olmalı, adam hepsini çat çat açıyorsa saçma").
## Dünya ölçeği: köy jōnin'i 60-85, ANBU 80-100, Bingo S 110-200, efsaneler 200+. NPC aynı eşikler (BijuModes.npc_start, EnemyJin).
## Kontrolsüz pelerin sızıntısı (öfke) Güçten bağımsız: kanonda çocuk Naruto'da da açılır.
const POWER_NEED := {"biju_chakra": 70, "kyubi_chakura_modo": 70, "biju": 100, "biju_link": 130, "kurama_link": 130,
	"biju_baryon": 170, "barion_modo": 170, "sage": 60, "sennin_modo": 60, "hakuja_sennin_modo": 90, "senninka": 50,
	"rikudo_sennin_modo": 200, "rikudo_senjutsu": 200, "tenseigan_chakura_modo": 170, "raiton_chakura_modo": 110,
	"raigeki_no_yoroi": 100, "raiton_armor": 90, "yoton_chakura_modo": 90, "cho_modo": 80, "sanmai_no_shinka": 80,
	"juin_ni_no_dankai": 50, "hoshigaki_gyojin": 60, "doton_iwa_no_yoroi": 50, "tsukuyomi_mode": 150}
static func power_need(id: String) -> int:
	return int(POWER_NEED.get(_kur(id), 0))


## Açılabilir mi: "" = evet, değilse nedeni (nasıl açılacağı)
static func lock_reason(id: String) -> String:
	if _kur(id) != id:
		return lock_reason(_kur(id))
	var why := _lock_core(id)
	var rl := reopen_left(id)
	if why == "" and rl > 0.0:
		why = Lang.t("Beden toparlanıyor: %d sn sonra yeniden açılır.") % int(ceil(rl))
	var need := power_need(id)
	if why == "" and need > 0 and not Game.profile.is_empty():
		var pw: int = Mastery.power(Game.profile)
		if pw < need:
			return LazyFx.g("Lang").t("Güç %d gerekir (şu an %d).") % [need, pw]
	return why


static func _lock_core(id: String) -> String:
	var jin: String = TailedBeasts.player_jinchuriki()
	match id:
		"cloak":
			if jin != "" and rest_left() > 0.0:
				return LazyFx.g("Lang").t("Canavarın Baryon'dan sonra bitkin (%d sn).") % int(ceil(rest_left()))
			return "" if jin != "" else "İçinde mühürlü bir Kuyruklu Canavar olmalı."
		"kurama_link":
			if jin != "kurama":
				return "Kurama'nın jinchūriki'si olmalısın."
			if not TailedBeasts.bound("kurama"):
				return "Önce Kurama'nın chakrasını zihin dünyasında savaşarak al (mod kapalıyken [B] basılı: zihin dünyası)."
			return ""
		"biju":
			if jin == "" or jin == "raiju":
				return "Bir Kuyruklu Canavarın jinchūriki'si olmalısın."
			if not TailedBeasts.bound(jin):
				return "Canavarının chakrasını zihin dünyasında savaşarak almalısın; yoksa tam dönüşüm öfke krizidir (pelerinin en üst kademesi)."
			return ""
		"gates":
			return "" if LegendPaths.joined("kapi") else "Sekiz Kapı Yolu'nu bul ve bir ustadan öğren (Tab > Yollar)."
		"sage":
			var m = _m()
			return "" if m != null and not m.sage_contracts().is_empty() else "Bir sözleşme hayvanının diyarında Sennin antrenmanını bitir."
		"biju_chakra", "biju_link", "biju_baryon":
			var why0: String = LazyFx.g("BijuModes").lock_reason(["biju_chakra", "biju_link", "biju_baryon"].find(id) + 1)
			if why0 != "":
				return why0
			if id == "biju_baryon" and rest_left("baryon") > 0.0:
				return LazyFx.g("Lang").t("Baryon'dan sonra canavarın dinleniyor (%d dk).") % int(ceil(rest_left("baryon") / 60.0))
			if rest_left() > 0.0:
				return LazyFx.g("Lang").t("Canavarın bitkin, chakrasını veremiyor (%d sn).") % int(ceil(rest_left()))
			return ""
	if not Data.jutsu.has(id):
		return "?"
	if not id in Game.profile.get("learned", []) and not (id in KURAMA_ONLY and jin == "kurama"):
		return "Henüz öğrenmedin."
	if id == "barion_modo" and (jin != "kurama" or not TailedBeasts.bound("kurama") or TailedBeasts.trust("kurama") < 100.0):
		return "Kurama'nın chakrasını almış ve onunla tam güvene ulaşmış olmalısın (Kurama Bağ Modu)."
	if id == "barion_modo" and rest_left("baryon", "kurama") > 0.0:
		return LazyFx.g("Lang").t("Baryon'dan sonra Kurama dinleniyor (%d dk).") % int(ceil(rest_left("baryon", "kurama") / 60.0))
	if id in ["kyubi_chakura_modo", "barion_modo"] and rest_left("rest", "kurama") > 0.0:
		return LazyFx.g("Lang").t("Kurama bitkin, chakrasını veremiyor (%d sn).") % int(ceil(rest_left("rest", "kurama")))
	if id in ["rikudo_sennin_modo", "rikudo_senjutsu"] and not rikudo_ok():
		return "Altı Yol gücü gerekir: On Kuyruk'un jinchūriki'si ol ya da canavarının chakrasını alıp Sennin Modunu öğren."
	if id == "kyubi_chakura_modo" and not TailedBeasts.bound("kurama"):
		return "Kurama'nın chakrasını zihin dünyasında savaşarak almalısın."
	return ""


static func selected() -> String:
	var s := String(Game.profile.get("mode_sel", ""))
	if s == "" or not s in owned_ids():
		var ow := owned_ids()
		for id in ow:
			if lock_reason(id) == "":
				return id
		return String(ow[0]) if not ow.is_empty() else ""
	return s


static func select(id: String) -> void:
	Game.profile["mode_sel"] = id


## Mod açık mı (sekmede "AÇIK" yazısı ve B basılı tutma)
static func is_on(id: String) -> bool:
	var m = _m()
	if m == null:
		return false
	if _kur(id) != id:
		return is_on(_kur(id))
	match id:
		"cloak":
			return m.cloak != null and m.cloak.level >= 1 and m.cloak.level <= 5 and not bool(m.cloak.get_meta("link", false))
		"kurama_link":
			return m.cloak != null and m.cloak.level == 5 and bool(m.cloak.get_meta("link", false))
		"biju":
			return m.cloak != null and m.cloak.level == 6
		"gates":
			return m.gates > 0
		"sage":
			return m.sage
		"biju_chakra", "biju_link", "biju_baryon":
			return LazyFx.g("BijuModes").tier == ["biju_chakra", "biju_link", "biju_baryon"].find(id) + 1
	var bn := buff_of(id)
	return bn != "" and Buffs.has(bn)


## Mod süreleri (sn, kanon: kullanıcı 2026-12-08 "bu süreler şaka mı"; eskiden çoğu 20 sn). Bedel süreden değil kanon
## bedelinden gelir (chakra, can, körlük); canla ödenen Baryon kısa kalır. Oyuncu ve NPC aynı tablo.
const MODE_S := {"sennin_modo": 300.0, "hakuja": 300.0, "rikudo_sennin": 600.0, "rikudo_senjutsu": 600.0, "kyubi_chakura": 300.0,
	"tenseigan_modo": 300.0, "yoton_chakura": 180.0, "raiton_armor": 120.0, "raiton_chakura_modo": 120.0, "cho_modo": 90.0,
	"gyojin": 180.0, "jugo_senninka": 90.0, "jugo_senninka2": 60.0, "juin1": 300.0, "juin2": 180.0, "senninka": 90.0, "barion": 180.0}
static func mode_s(buff: String, def := 20.0) -> float:
	return float(MODE_S.get(buff, def))


## Mod hâlâ açık mı (oyuncu: Buffs; NPC: kendi buff kaydı)
static func mode_live(c: Node, buff: String) -> bool:
	if c == null or not is_instance_valid(c):
		return false
	if c == Game.player:
		return Buffs.has(buff)
	return true   # NPC: mod süresi boyunca (kapatma tuşu yok)


## Mod görünüşünün ömrü: dt aralıkla tick(i) çağırır; mod kapanınca (başka mod açıldı, B ile kapatıldı), süre dolunca ya da
## sahibi yok olunca done() bir kez çağrılır. Görünüş modla birlikte biter (uzun sürelerde sabit zamanlayıcı kalıntı bırakıyordu).
static func watch(c: Node, buff: String, dur: float, dt: float, tick := Callable(), done := Callable()) -> void:
	if c == null or not is_instance_valid(c):
		if done.is_valid():
			done.call()
		return
	var tm := Timer.new()
	tm.wait_time = dt
	c.add_child(tm)
	var st := {"t": 0.0, "i": 0, "end": false}
	var fin := func():
		if st["end"]:
			return
		st["end"] = true
		if is_instance_valid(tm):
			tm.queue_free()
		if done.is_valid():
			done.call()
	tm.timeout.connect(func():
		st["t"] = float(st["t"]) + dt
		if float(st["t"]) >= dur or (float(st["t"]) > 1.5 and not mode_live(c, buff)):
			fin.call()
			return
		if tick.is_valid():
			tick.call(int(st["i"]))
		st["i"] = int(st["i"]) + 1)
	tm.tree_exiting.connect(func():
		if not st["end"]:
			st["end"] = true
			if done.is_valid():
				done.call())
	tm.start()


## Mod görünüşünü toplama: fx_begin büyüden önce sahibin / modelin / iskeletin çocuklarını not alır; fx_new büyüden hemen
## sonra yeni eklenenleri (örtü, aura, kıvılcım, top) verir. Mod erken kapanınca bunlar fx_kill ile söner (görünüş üst üste binmez).
static func _fx_hosts(c: Node) -> Array:
	var out: Array = [c]
	var m = c.get("model")
	if m is Node and is_instance_valid(m):
		out.append(m)
		var sk = m.get("skel")
		if sk is Node and is_instance_valid(sk):
			out.append(sk)
	return out


static func fx_begin(c: Node) -> Dictionary:
	var snap := {}
	if c == null or not is_instance_valid(c):
		return snap
	for h in _fx_hosts(c):
		for ch in h.get_children():
			snap[ch.get_instance_id()] = true
	return snap


static func fx_new(c: Node, snap: Dictionary) -> Array:
	var out: Array = []
	if c == null or not is_instance_valid(c):
		return out
	var m = c.get("model")
	var keep: Array = []
	if m is Node and is_instance_valid(m):
		keep.append(m)
	for h in _fx_hosts(c):
		for ch in h.get_children():
			if not snap.has(ch.get_instance_id()) and not ch in keep and not ch is CollisionShape3D and not ch is Camera3D:
				out.append(ch)
	return out


static func fx_kill(nodes: Array) -> void:
	for n in nodes:
		if n == null or not is_instance_valid(n):
			continue
		if n is GPUParticles3D or n is CPUParticles3D:
			n.emitting = false
			n.get_tree().create_timer(1.0).timeout.connect(func():
				if is_instance_valid(n):
					n.queue_free())
		else:
			n.queue_free()


## Mod jutsusunun bıraktığı buff adı (açık mı / kapat)
const BUFF_OF := {"kyubi_chakura_modo": "kyubi_chakura", "barion_modo": "barion", "cho_modo": "cho_modo", "yoton_chakura_modo": "yoton_chakura",
	"sennin_modo": "sennin_modo", "hakuja_sennin_modo": "hakuja", "rikudo_sennin_modo": "rikudo_sennin", "rikudo_senjutsu": "rikudo_senjutsu",
	"senninka": "senninka", "jugo_ofke": "jugo_senninka", "juin_ni_no_dankai": "juin2", "tenseigan_chakura_modo": "tenseigan_modo",
	"hoshigaki_gyojin": "gyojin", "raiton_chakura_modo": "raiton_chakura_modo", "raiton_armor": "raiton_armor"}
static func buff_of(id: String) -> String:
	return String(BUFF_OF.get(id, ""))


## B dokun: seçili modu aç / bir kademe yükselt
static func tap() -> void:
	var m = _m()
	if m == null:
		return
	var id := selected()
	if id == "":
		Hud.msg("Açabileceğin bir mod yok. (Tab > Modlar)", Color(0.8, 0.8, 0.85))
		return
	id = _kur(id)
	var why := lock_reason(id)
	if why != "":
		Hud.msg("%s: %s" % [name_of(id), why], Color(1, 0.7, 0.45), 3.0)
		return
	if not is_on(id) and not _close_others(id):
		return
	match id:
		"cloak":
			if m.cloak.level == 6:
				return
			m.cloak.set_meta("link", false)
			var nx: int = BeastCloak.next_level(m.cloak.level, BeastCloak.beast_tails(m.cloak.beast_id()))
			if m.cloak.level >= 5 or nx > m.cloak.max_level():
				Hud.msg("Pelerin en üst kademede (Sürüm 2). Tam dönüşüm: Bijū Modu.", m.cloak.chakra_col(), 2.5)
				return
			# kanon: kontrol edemediğin canavarın chakrasını isteyerek ancak 3 kuyruğa dek çekersin; 4. kuyruk / Sürüm 2 yalnız
			# öfkeyle sızar (can düştükçe kendiliğinden, BeastCloak._untamed_tick) — 2026-12-08 kullanıcı: "4'ten sonra göte giriyor"
			if nx >= 4 and not TailedBeasts.bound(m.cloak.beast_id()) and nx > int(m.cloak.leak_lvl):
				Hud.msg("Kontrol edemediğin canavarın chakrasını isteyerek daha fazla çekemezsin: ötesi yalnız öfkeyle sızar (canın azaldıkça).", m.cloak.chakra_col(), 3.0)
				return
			m.cloak.set_level(nx)
		"kurama_link":
			if is_on(id):
				_avatar(m)   # Bağ Modu açıkken B: dev altın Kurama avatarı
				return
			m.cloak.set_meta("link", true)
			m.cloak.set_level(5)
			Hud.banner("KURAMA BAĞ MODU", "Kurama ile tek beden: altın chakra pelerini", Color(1.0, 0.82, 0.28))
		"biju":
			if m.cloak.level != 6:
				m.cloak.set_level(6)
		"gates":
			m.next_gate()
		"sage":
			if not m.sage:
				m.toggle_sage()
		"biju_chakra", "biju_link":
			var BM = LazyFx.g("BijuModes")
			if BM.tier == 3:
				return
			var want := 1 if id == "biju_chakra" else 2
			if BM.tier == 2:   # Bağ Modu açıkken B: canavarın chakra avatarı (tam dönüşüm, kendi chakrasından)
				_avatar(m)
				return
			if BM.tier == want:   # zaten açık (2026-12-08 kullanıcı: ikinci basış üst kademeye geçmesin; her mod ayrı seçilir)
				return
			BM.start(want)
		"biju_baryon":
			var BM = LazyFx.g("BijuModes")
			if BM.tier == 3:
				return
			BM.start(3)   # 2026-12-08 kullanıcı: "emin misiniz" sorma
		_:
			if is_on(id):
				Hud.msg("%s zaten açık." % name_of(id), Color(0.85, 0.85, 0.9), 1.5)
				return
			Game.player.combat.begin_cast(id)


## B basılı: seçili modu kapat (Ölüm Kapısı, Baryon ve süreli mod jutsuları kapanmaz)
## Tam bağda bir üst kademe: canavarın chakra avatarı (BeastCloak tam dönüşümü, avatar görünüşüyle)
static func _avatar(m) -> void:
	if m.cloak == null or m.cloak.beast_id() == "" or m.cloak.max_level() < 6:
		Hud.msg("Canavarının tam bedenine geçemezsin.", Color(1, 0.7, 0.45), 2.5)
		return
	var BM = LazyFx.g("BijuModes")
	if BM.tier > 0:
		BM.stop()
	m.cloak.set_meta("avatar", true)
	m.cloak.set_level(6)


## Herhangi bir mod / pelerin / dönüşüm açık mı (B basılıyı kapatma mı zihin dünyası mı diye ayırır)
static func any_on() -> bool:
	var m = _m()
	if m == null:
		return false
	if (m.cloak != null and m.cloak.level > 0) or m.gates > 0 or m.sage or LazyFx.g("BijuModes").tier > 0:
		return true
	var sel := selected()
	return sel != "" and is_on(sel)


static func hold() -> void:
	_close(_kur(selected()))


## Modlar üst üste binmez (2026-12-08 kullanıcı + Discord: "Sennin Modu + Chakra Modu saçma, her biri kendi doruğu"):
## yeni mod açılırken açık olan öteki mod kapanır; kapatılamayan (Baryon, Ölüm Kapısı, kontrolsüz pelerin) açıkken yeni mod açılmaz
static func _close_others(id: String) -> bool:
	var m = _m()
	for o in all_ids():
		var k := _kur(o)
		if k == id or not is_on(o):
			continue
		if k in ["cloak", "biju"] and id in ["cloak", "biju", "kurama_link"]:
			continue   # pelerin kademeleri aynı sistem: set_level geçişi yapar
		# kanon istisnası (Naruto: Kurama Sennin Modu; 2026-12-17 Discord): Sennin modu jinchūriki bağ / chakra moduyla birlikte
		# açık kalır. Öteki modlar yine birbirini kapatır; üst üste açık modun chakra bedeli _stack_tick'te
		var tied := ["kurama_link", "kyubi_chakura_modo", "biju_chakra", "biju_link"]
		if (k == "sage" and id in tied) or (k in tied and id == "sage"):
			continue
		var stuck: bool = k in ["biju_baryon", "barion_modo"] or (k == "gates" and m != null and m.gates >= 8) 			or (k in ["cloak", "biju", "kurama_link"] and m != null and m.cloak != null and m.cloak.leak_lvl > 0)
		if stuck:
			Hud.msg("%s açıkken başka mod açılamaz." % name_of(o), Color(1, 0.7, 0.45), 2.5)
			return false
		_close(k)
	return true


static func _close(id: String) -> void:
	var m = _m()
	if m == null:
		return
	match id:
		"cloak", "kurama_link", "biju":
			if m.cloak and m.cloak.level > 0:
				if m.cloak.leak_lvl > 0:
					Hud.msg("Canavarın chakrası bırakmıyor — onu kontrol etmiyorsun.", m.cloak.chakra_col(), 2.5)
				else:
					m.cloak.set_level(0)
		"gates":
			if m.gates > 0 and m.gates < 8:
				m.gates = 0
				Buffs.remove("gates")
				m._set_aura("gates", null)
				m._gate_look(0)
				Hud.msg("Kapılar kapandı.", Color(0.8, 0.9, 0.8))
		"sage":
			if m.sage:
				m._end_sage()
		"biju_chakra", "biju_link":
			if LazyFx.g("BijuModes").tier in [1, 2]:
				LazyFx.g("BijuModes").stop()
		"biju_baryon":
			if LazyFx.g("BijuModes").tier == 3:
				Hud.msg("Baryon durdurulamaz: ateş sönene kadar yanar.", Color(1, 0.5, 0.5), 2.5)
		_:
			var bn := buff_of(id)
			if id == "barion_modo":
				Hud.msg("Baryon Modu durdurulamaz: ateş sönene kadar yanar.", Color(1, 0.5, 0.5), 2.5)
			elif bn != "" and Buffs.has(bn):
				Buffs.remove(bn)
				Hud.msg("%s kapandı." % name_of(id), Color(0.8, 0.85, 0.9))


## Her kare (PlayerModes._process): Baryon sonu. (Sekiz Kapı can bedeli PlayerModes._process'te, pelerin bedeli BeastCloak'ta)
static func tick(dt: float) -> void:
	_baryon_watch()
	LazyFx.g("BijuModes").tick(dt)
	_fatigue_watch(dt)


## Baryon bitince canavar bitkin düşer (2026-12-08 kullanıcı: "yaratığı öldürme işi bozuk, cooldown girsin yeter"; kanonda Kurama
## ölüyordu): BARYON_CD boyunca Baryon yok, BEAST_REST boyunca canavarın hiçbir modu / pelerini açılmaz (oyun saatiyle, kayıtta)
const BARYON_CD := 900.0   # 2026-12-08 kullanıcı: 30 dk çok, 15 dk
const BEAST_REST := 180.0


## Bitkinlik CANAVAR BAŞINA (2026-12-08 kullanıcı: "Gyūki ile bitkin oldum, öbür canavara geçtim, o da bitkin görünüyor")
static func baryon_rest(id := "") -> void:
	if id == "":
		id = TailedBeasts.player_jinchuriki()
	var now: float = Aging.clock()
	var by: Dictionary = Game.profile.get("beast_rest_by", {})
	by[id] = {"baryon": now + BARYON_CD, "rest": now + BEAST_REST}
	Game.profile["beast_rest_by"] = by
	Hud.banner("CANAVARIN BİTKİN", "Baryon'un ateşi söndü. Canavarın derin bir uykuya çekildi: bir süre chakrasını veremez.", Color(1, 0.55, 0.3))
	Sfx.play("roar", Game.player.global_position, 0.55, 0.4)


## kalan dinlenme (sn): "rest" canavarın bütün modları, "baryon" yalnız Baryon
static func rest_left(kind := "rest", id := "") -> float:
	if id == "":
		id = TailedBeasts.player_jinchuriki()
	var r: Dictionary = (Game.profile.get("beast_rest_by", {}) as Dictionary).get(id, {})
	return maxf(0.0, float(r.get(kind, 0.0)) - Aging.clock())


static func _baryon_watch() -> void:
	if Buffs.has("barion"):
		Game.profile["baryon_lit"] = true
		return
	if not bool(Game.profile.get("baryon_lit", false)):
		return
	Game.profile["baryon_lit"] = false
	baryon_rest("kurama")


## Eski kayıt / yeni öğrenme: yuvadaki mod jutsuları yuvadan çıkar (Modlar sekmesine)
static func migrate_slots(pr: Dictionary) -> void:
	var slots: Array = pr.get("slots", [])
	for i in slots.size():
		if slots[i] != null and String(slots[i]) in MODE_JUTSU:
			if String(pr.get("mode_sel", "")) == "":
				pr["mode_sel"] = String(slots[i])
			slots[i] = ""

## Açık modun düz vuruş kombosu (dövüş tarzı): mod açıkken silahsız kombo onun tarzına döner (oyuncu + NPC aynı tablo)
##   canavar pelerini / Kyūbi / Baryon -> canavarın tarzı, Kapılar -> Gōken, Sennin -> kurbağa kata, Hakuja -> yılan,
##   Rikudō -> Gudōdama küreleri, Jūgo / Lanet mührü 2 -> Senninka, Raiton zırhı -> Yotsuki nintaijutsu, Chō modu -> Akimichi
const BUFF_STYLE := {"kyubi_chakura_modo": "style_jin_kurama", "barion_modo": "style_jin_kurama", "cho_modo": "style_akimichi",
	"sennin_modo": "style_gama", "hakuja_sennin_modo": "style_yilan", "rikudo_sennin_modo": "style_jubi", "rikudo_senjutsu": "style_jubi",
	"senninka": "style_jugo", "jugo_ofke": "style_jugo", "juin_ni_no_dankai": "style_jugo",
	"raiton_chakura_modo": "style_yotsuki", "raiton_armor": "style_yotsuki"}


static func player_style() -> String:
	var m = _m()
	if m == null:
		return ""
	if m.cloak != null and m.cloak.level >= 1 and m.cloak.level <= 5:
		return "style_jin_" + String(m.cloak.beast_id())
	var BM = LazyFx.g("BijuModes")
	if BM.tier > 0:
		return "style_jubi" if BM.bid == "jubi" else "style_jin_" + String(BM.bid)
	if m.gates > 0:
		return "style_kapi"
	if m.sage:
		# 2026-12-09 Discord (23shot): yılan sözleşmesiyle açılan Sennin'de yakın dövüş kurbağa katasıydı -> yılan sanatı
		return "style_yilan" if String(m.sage_kind) == "yılan" else "style_gama"
	for id in BUFF_STYLE:
		if Buffs.has(buff_of(id)):
			return String(BUFF_STYLE[id])
	return ""


static func npc_style(e) -> String:
	if e.arch.has("beast") and int(e.get_meta("jin_lvl", 0)) >= 1 and int(e.get_meta("jin_lvl", 0)) <= 5:
		return "style_jin_" + String(e.arch["beast"])
	if e.has_meta("biju_mode"):
		return "style_jin_" + String(e.get_meta("biju_mode")[0])
	for id in BUFF_STYLE:
		if e.buffs.has(buff_of(id)):
			return String(BUFF_STYLE[id])
	return ""


## Mod kapanınca bedel (kanon: Kyūbi örtüsü / Kapılar / Sennin sonrası Naruto, Gai, Lee yere çöker): kısa bitkinlik —
## yavaş, zayıf vuruş, zayıf jutsu. Mod değiştirmek (pelerinden Bağ Moduna geçmek) bitkinlik vermez; NPC aynı (Fighter.buff bitişi).
# 2026-12-09 kullanıcı: "mod bitkinliği çok az, en az 1 dk… 5 dk falan yap, debufflarını da arttır"
const TIRED_S := {"cloak": 180.0, "kurama_link": 240.0, "biju": 300.0, "gates": 300.0, "sage": 150.0, "barion_modo": 360.0, "biju_chakra": 180.0, "biju_link": 240.0, "biju_baryon": 360.0}
const TIRED_MODS := {"speed": 0.6, "melee": 0.65, "jutsu": 0.7}
static var _was := {}
static var _acc := 0.0


## Kapanınca yeniden açma beklemesi (2026-12-08 kullanıcı: "elle kapatınca geri açılabiliyor, cooldownu yok mu"): mod bitince
## (elle, süre dolunca ya da chakra bitince) bu kadar sn açılmaz. Oyuncu ve NPC aynı. Baryon'un ayrıca canavar uykusu var.
const REOPEN_S := {"cloak": 30.0, "gates": 45.0, "sage": 45.0, "biju": 90.0, "biju_chakra": 60.0, "biju_link": 90.0, "biju_baryon": 180.0,
	"kurama_link": 90.0, "kyubi_chakura_modo": 60.0, "barion_modo": 180.0, "rikudo_sennin_modo": 120.0, "rikudo_senjutsu": 120.0,
	"juin_ni_no_dankai": 90.0, "tenseigan_chakura_modo": 90.0}
const REOPEN_DEF := 60.0
static var _reopen := {}


## Kayıt değişince (başka yuva / ana menü): bir karakterin mod izleri ötekine taşınmasın
static func reset_state() -> void:
	_was.clear()
	_reopen.clear()
	_acc = 0.0
	LazyFx.g("BijuModes").tier = 0
	LazyFx.g("BijuModes").bid = ""
static func reopen_s(id: String) -> float:
	return float(REOPEN_S.get(id, REOPEN_DEF))


static func reopen_left(id: String) -> float:
	return maxf(0.0, float(_reopen.get(_kur(id), 0.0)) - Game.now())


static func tired_for(id: String) -> float:
	return float(TIRED_S.get(id, 180.0))


static func _fatigue_watch(dt: float) -> void:
	_acc += dt
	if _acc < 0.25:
		return
	_acc = 0.0
	var now := {}
	var any := false
	for id in all_ids():
		now[id] = is_on(id)
		any = any or bool(now[id])
	for id in now:
		if bool(_was.get(id, false)) and not bool(now[id]):
			var kid := _kur(id)
			_reopen[kid] = Game.now() + reopen_s(kid)
			if Data.jutsu.has(kid) and Game.player and Game.player.combat:
				var cdd: Dictionary = Game.player.combat.cooldowns
				cdd[kid] = maxf(float(cdd.get(kid, 0.0)), reopen_s(kid))
	for id in now:
		if bool(_was.get(id, false)) and not bool(now[id]) and not any:
			var d := tired_for(id)
			if id == "gates":
				d = 90.0 + 30.0 * float(_was.get("_gate_max", 1))   # 8. kapı ~5,5 dk
			Buffs.add("mode_tired", d, TIRED_MODS)
			Hud.msg(Lang.t("%s kapandı: beden bitkin (%d sn).") % [name_of(id), int(d)], Color(1, 0.7, 0.45), 4.0)
			break
	var m = _m()
	now["_gate_max"] = maxi(int(_was.get("_gate_max", 0)), m.gates) if m != null and m.gates > 0 else 0
	_was = now


## NPC: mod buff'ı bitince aynı bitkinlik (Fighter buff döngüsü çağırır)
static func npc_buff_ended(f, bname: String) -> void:
	if bname == "biju_mode":
		LazyFx.g("BijuModes").npc_end(f)
		f.add_buff("mode_tired", tired_for("biju"), TIRED_MODS)
		return
	for id in BUFF_OF:
		if String(BUFF_OF[id]) == bname:
			f.add_buff("mode_tired", tired_for(id), TIRED_MODS)
			var jc = f.get("jcd")
			if jc is Dictionary:   # yeniden açma beklemesi oyuncuyla aynı
				jc[id] = maxf(float(jc.get(id, 0.0)), Game.now() + reopen_s(id))
			return


## Kanon: Altı Yol gücü On Kuyruk'u bedenine alan (Obito, Madara) ya da canavarıyla tek olmuş bir Sennin'e (Naruto) gelir
static func rikudo_ok() -> bool:
	if bool(Game.profile.get("jubi_jinchuriki", false)):
		return true
	var jin: String = TailedBeasts.player_jinchuriki()
	if jin == "" or jin == "raiju" or not TailedBeasts.bound(jin):
		return false
	var m = _m()
	return "sennin_modo" in Game.profile.get("learned", []) or (m != null and not m.sage_contracts().is_empty())

