extends ScenePoser
## Klan kararlarının dünyadaki karşılığı (2026-11-30 kullanıcı: "klan sorunlarının haritada / animasyon olarak karşılığı olsun;
## Akimichi düğüne çağırıyor, gidelim, düğünde görünelim; hepsinde olsun, animasyonlu"). Bir klan konusunda (ClanTopics) ya da
## kanon derdinde (ClanIssues) verilen karar köyde bir sahne doğurur; sahne klanın mahallesinde (gerçek evlerinin ortası)
## oyuncu yaklaşınca kurulur, oyuncu yokken kurulmaz (dünya kayıtta yürür).
##  · toren   : düğün, cenaze, festival, bağış, barışma, ziyaret, onur, ilan, klan başı, mühür — haritada işaretli; gidersen tören
##              oynar (eğilme, alkış, dans, davul, ağıt), klan onurlanır; gitmezsen kırılır.
##  · takim   : klanın ninjaları toplanır, sen gelince lider selam verip yola çıkar (kurtarma, arama, eskort, cephe, sınır).
##  · devriye : ANBU / polis / klan muhafızı mahallede nöbet tutar, devriye gezer.
##  · teslim  : hazineden giden yardım (sandık, pirinç çuvalı, ilaç, silah) taşıyıcılarla mahalleye gelir, klan teslim alır.
##  · egitim  : usta klanın çocuklarına / gençlerine ders verir (mühür, nişan, yastık vuruşu).
##  · kutlama : kararı sevinçle karşılayan klan halkı (alkış, sevinç).
##  · protesto: ağır reddedilen istek için Kage kulesinin önünde kollarını kavuşturmuş, söylenen kalabalık.
##  · insaat  : okul, kuyu, nöbet kulesi, tapınak, yol... (KageInvest klan işi: iskele → yapı, kalıcı)
const MAP := {
	"okul.yap": ["insaat", "okul"], "hastane.yatak": ["teslim", "ilac"], "dul.maas": ["teslim", "pirinc"], "dul.tek": ["teslim", "sandik"],
	"bagis.kabul": ["toren", "bagis"], "borc.ode": ["teslim", "sandik"], "borc.faiz": ["teslim", "sandik"], "vergi.artir": ["protesto", ""],
	"vergi.indir": ["kutlama", ""], "gorev_az.ver": ["takim", "gorev"], "gorev_cok.izin": ["kutlama", ""],
	"dugun.git": ["toren", "dugun"], "cenaze.git": ["toren", "cenaze"], "cenaze.cicek": ["teslim", "cicek"],
	"su.kanal": ["insaat", "kanal"], "su.kuyu": ["insaat", "kuyu"], "yangin.yap": ["insaat", "ev"], "yangin.isci": ["insaat", "ev"],
	"hirsiz.anbu": ["devriye", "anbu"], "hirsiz.tazmin": ["teslim", "sandik"], "kacak_uye.izin": ["takim", "arama"],
	"festival.destek": ["toren", "festival"], "festival.izin": ["toren", "festival"], "ticaret_izni.izin": ["insaat", "dukkan"],
	"ticaret_izni.vergisiz": ["insaat", "dukkan"], "silah_isi.siparis": ["teslim", "silah"], "kavga.barisma": ["toren", "baris"],
	"rehin.kurtar": ["takim", "kurtarma"], "rehin.fidye": ["takim", "fidye"], "yasli_bakim.ev": ["insaat", "yasli"],
	"tapinak.onar": ["insaat", "tapinak"], "tapinak.yarisi": ["insaat", "tapinak"], "koy_savunma.kule": ["insaat", "kule"],
	"koy_savunma.devriye": ["devriye", "koy"], "yol.tas": ["insaat", "yol"], "hayvan.veteriner": ["teslim", "ilac"],
	"gizli_teknik.ara": ["devriye", "anbu"], "akademi_hoca.al": ["egitim", "hoca"], "kayip_cocuk.ara": ["takim", "arama"],
	"kayip_cocuk.inuzuka": ["takim", "arama"], "maske.temizle": ["takim", "eskort"], "maske.eskort": ["takim", "eskort"],
	"kitlik.ambar": ["teslim", "pirinc"], "kitlik.satin": ["teslim", "pirinc"], "bayram_ziyaret.ziyaret": ["toren", "ziyaret"],
	"savas_gonullu.kabul": ["takim", "cephe"], "akimichi_yemek.restoran": ["insaat", "restoran"], "akimichi_yemek.artir": ["teslim", "pirinc"],
	"hyuga_byakugan_kacirma.muhafiz": ["devriye", "anbu"], "uchiha_naka.ara": ["devriye", "anbu"], "inuzuka_kopek.vet": ["teslim", "ilac"],
	"aburame_bocek.arazi": ["insaat", "kovan"], "suna_kum.duvar": ["insaat", "duvar"], "suna_kukla.genislet": ["insaat", "atolye"],
	"suna_su.artir": ["teslim", "su"], "kumo_kaminari.yol": ["insaat", "yol"], "kumo_kan.ilan": ["toren", "ilan"],
	"iwa_maden.guvenli": ["insaat", "maden"], "kekkei_cocuk.usta": ["egitim", "kekkei"], "cocuk_yetenek.izin": ["egitim", "cocuk"],
	"uzumaki_muhur.birim": ["egitim", "muhur"], "kiri_kilic.ver": ["egitim", "kilic"], "kaguya_savas.sinir": ["takim", "sinir"],
	"buyuk_kalabalik.salon": ["insaat", "salon"], "kucuk_evlilik.yardim": ["insaat", "ev"], "sarutobi_onur.ver": ["toren", "onur"],
	"nara_strateji.uygula": ["takim", "gorev"], "teknik_ogret.satin": ["egitim", "teknik"], "doktor.al": ["egitim", "sifa"],
	"yabanci.kabul": ["kutlama", ""], "sefaat.af": ["kutlama", ""], "kucuk_klan.dinle": ["kutlama", ""], "buyuk_klan.ver": ["kutlama", ""],
	"anbu_alim.geri": ["kutlama", ""], "sinav_hile.tekrar": ["egitim", "sinav"], "hatake_kilic.ver": ["toren", "onur"],
	"yuki_saklanma.izin": ["kutlama", ""], "hozuki_su.ver": ["teslim", "su"], "nara_geyik.koru": ["devriye", "koy"],
	"uchiha_mahalle_disi.kaldir": ["kutlama", ""], "uchiha_mahalle_disi.surdur": ["devriye", "polis"], "iwa_maden.artir": ["takim", "gorev"],
	# kanon dertleri (ClanIssues)
	"sehit.toren": ["toren", "cenaze"], "bas.tani": ["toren", "bas"], "polis.ver": ["devriye", "polis"], "muhur.kaldir": ["toren", "muhur"],
	"kan_avi.koru": ["devriye", "anbu"], "cekisme.arabul": ["toren", "baris"], "yer.genislet": ["insaat", "ev"], "goz.anbu": ["devriye", "anbu"],
}
const TITLES := {"dugun": "%s düğünü", "cenaze": "%s cenaze töreni", "festival": "%s festivali", "bagis": "%s bağış töreni",
	"baris": "%s barışma töreni", "ziyaret": "%s mahallesi ziyareti", "onur": "%s onur töreni", "ilan": "Saygı ilanı (%s)",
	"bas": "%s klan başı töreni", "muhur": "Kafes mührünün kaldırılışı (%s)"}
const WAIT := {"toren": 200.0, "takim": 90.0, "devriye": 110.0, "teslim": 90.0, "egitim": 110.0, "kutlama": 70.0, "protesto": 80.0}

static var cur: Node = null
static var _t := 0.0

var rec: Dictionary = {}
var c := Vector3.ZERO
var yaw := 0.0
var people: Array = []
var props: Node3D
var started := false
var done := false
var _life := 0.0
var _say_t := 0.0
var drum: Node3D = null
var drum_on := false
var _beat := 0.0


static func L():
	return LazyFx.g("Lang")


static func CF():
	return LazyFx.g("ClanFolk")


static func CP():
	return LazyFx.g("ClanPolitics")


static func D() -> Array:
	if not Game.profile.has("cscene"):
		Game.profile["cscene"] = []
	return Game.profile["cscene"]


## Klan kararı verildi (ClanTopics.apply / ClanIssues.resolve): dünyada karşılığı
static func on_decision(vid: String, c0: String, topic: String, key: String, rel: int) -> void:
	if not CP().player_kage_of(vid):
		return
	var m: Array = MAP.get("%s.%s" % [topic, key], [])
	if m.is_empty():
		if rel <= -8:
			m = ["protesto", ""]
		elif rel >= 7:
			m = ["kutlama", ""]
		else:
			return
	if String(m[0]) == "insaat":
		LazyFx.g("KageInvest").add_work(vid, c0, String(m[1]))
		return
	add(vid, c0, String(m[0]), String(m[1]))


static var _dist_c := {}
static func district(vid: String, c0: String) -> Vector3:
	var ds: Array = CF().clan_doors(vid, c0)
	if ds.is_empty():
		var v: Dictionary = Game.village(vid)
		var p := Game.from_map(Vector2(float(v["x"]), float(v["y"]))) if not v.is_empty() else Vector3.ZERO
		return p
	# kapıların en sık toplandığı kapı (ortalama değil: kapılar köyün her yanına dağılınca ortalama boş araziye düşüyordu,
	# haritadaki mahalle işareti de, sakinlerin doğduğu yer de bu noktayı kullanır)
	var ck := "%s|%s|%d" % [vid, c0, ds.size()]
	if _dist_c.has(ck):
		return _dist_c[ck]
	var best: Vector3 = ds[0]
	var bn := -1
	var step := maxi(1, int(ds.size() / 80))
	for i in range(0, ds.size(), step):
		var a: Vector3 = ds[i]
		var k := 0
		for b in ds:
			if a.distance_squared_to(b) < 3600.0:
				k += 1
		if k > bn:
			bn = k
			best = a
	_dist_c[ck] = best
	return best


static func add(vid: String, c0: String, kind: String, sub: String) -> void:
	var p: Vector3
	if kind == "protesto":
		var op = LazyFx.g("ClanIssues").office_pos(vid)
		p = (op as Vector3) if op != null else district(vid, c0)
		p = Missions.ceremony_site(p + Vector3(9, 0, 9), 9.0, 200.0)
	else:
		p = Missions.ceremony_site(district(vid, c0), 10.0, 250.0)
	var mp := Game.to_map(p)
	var r := {"id": randi(), "vid": vid, "c": c0, "kind": kind, "sub": sub, "mp": [mp.x, mp.y], "until": Aging.clock() + float(WAIT.get(kind, 90.0)), "done": false}
	D().append(r)
	if kind == "toren":
		var tt: String = L().t(String(TITLES.get(sub, "%s töreni"))) % CP().cn(c0)
		Game.profile["waypoint"] = [p.x, Game.ground_height(p.x, p.z), p.z, tt]
		Game.profile["track"] = "waypoint"
		Hud.msg(L().t("%s haritada işaretlendi; klan seni bekliyor.") % tt, Color(1, 0.85, 0.55), 6.0)


## Köy çapında karar (Kage masası: festival, afet yardımı, iptale tepki): köyün en kalabalık klanının gerçek insanları meydanda
static func add_village(vid: String, kind: String, sub: String) -> void:
	if not CP().player_kage_of(vid):
		return
	var cs: Array = CP().clans_of(vid)
	if cs.is_empty():
		return
	cs.sort_custom(func(a, b): return CP().pop(vid, a) > CP().pop(vid, b))
	var v: Dictionary = Game.village(vid)
	var c := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
	var p: Vector3 = Missions.ceremony_site(c, 12.0, 300.0)
	var mp := Game.to_map(p)
	var r := {"id": randi(), "vid": vid, "c": String(cs[0]), "kind": kind, "sub": sub, "mp": [mp.x, mp.y], "until": Aging.clock() + float(WAIT.get(kind, 90.0)) * 1.5, "done": false, "koy": true}
	D().append(r)
	if kind == "toren":
		var tt: String = L().t("%s Bahar Festivali") % String(v.get("name", vid))
		Game.profile["waypoint"] = [p.x, Game.ground_height(p.x, p.z), p.z, tt]
		Game.profile["track"] = "waypoint"
		Hud.msg(L().t("%s haritada işaretlendi; halk seni bekliyor.") % tt, Color(1, 0.85, 0.55), 6.0)


static func pos_of(r: Dictionary) -> Vector3:
	var p := Game.from_map(Vector2(float(r["mp"][0]), float(r["mp"][1])))
	p.y = Game.ground_height(p.x, p.z)
	return p


## Kage._process: süresi dolanlar, yaklaşınca sahne
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or Game.profile.is_empty() or not Game.profile.has("cscene") or Game.player == null:
		return
	_t = 1.0
	for r in D().duplicate():
		if Aging.clock() > float(r["until"]) and not (cur != null and is_instance_valid(cur) and cur.rec == r):
			if String(r["kind"]) == "toren" and not bool(r["done"]) and not r.get("koy", false):
				CP().change(String(r["vid"]), String(r["c"]), -4)
				Kage.add_log(L().t("%s klanının törenine gitmedin; klan kırgın.") % CP().cn(String(r["c"])))
			D().erase(r)
	if cur != null and is_instance_valid(cur):
		return
	if Interiors.inst != null and Interiors.inst.inside != "":
		return
	var pp: Vector3 = Game.player.global_position
	for r in D():
		if bool(r["done"]) and String(r["kind"]) != "devriye":
			continue
		if pos_of(r).distance_to(pp) < 110.0:
			var s = load("res://scripts/core/clan_scene.gd").new()
			s.rec = r
			s.c = pos_of(r)
			cur = s
			Game.get_tree().current_scene.add_child(s)
			return


# ------------------------------------------------------------------ kurulum
func P(x: float, z: float, lift := 0.0) -> Vector3:
	var q = c + Vector3(x, 0, z).rotated(Vector3.UP, yaw)
	q.y = Game.ground_height(q.x, q.z) + lift
	return q


func _ready() -> void:
	var to = Game.player.global_position - c
	yaw = atan2(to.x, to.z)   # sahnenin önü oyuncunun geldiği yöne
	props = Node3D.new()
	add_child(props)
	match String(rec["kind"]):
		"toren": _build_toren()
		"takim": _build_takim()
		"devriye": _build_devriye()
		"teslim": _build_teslim()
		"egitim": _build_egitim()
		"kutlama": _build_kutlama()
		"protesto": _build_protesto()


func _exit_tree() -> void:
	if cur == self:
		cur = null
	for n in people:
		if is_instance_valid(n):
			n.queue_free()


func _pm(b: MB, at: Vector3, yaw_add := 0.0) -> MeshInstance3D:
	var m = MeshInstance3D.new()
	m.mesh = b.build(mat)
	props.add_child(m)
	m.global_position = at
	m.rotation.y = yaw + yaw_add
	return m


## Klanın kayıttaki gerçek insanları (sahnede olmayan, yaşayan, yetişkin önce)
func _folk(n: int, adults := true) -> Array:
	var vid := String(rec["vid"])
	var c0 := String(rec["c"])
	var ms: Array = CF().members(vid, c0).filter(func(p): return not p.get("d", false) and (not adults or CF().years(p) >= 16.0))
	ms.shuffle()
	var hd: Dictionary = CF().head(vid, c0)
	if not hd.is_empty():
		ms.erase(hd)
		ms.push_front(hd)
	return ms.slice(0, n)


func _look_of(p: Dictionary, rank := "") -> Dictionary:
	var vid := String(rec["vid"])
	var c0 := String(rec["c"])
	var rk: String = rank if rank != "" else ({3: "jonin", 2: "chunin", 1: "chunin"}.get(int(p.get("r", 0)), "civ"))
	var lk: Dictionary = ClanWorld.clan_look(c0, rk, vid, bool(p.get("f", false)), Aging.stage(CF().years(p)))
	lk = lk.duplicate()
	lk["whole"] = true
	return lk


func _person(nm: String, lk: Dictionary, at: Vector3, face_to: Vector3) -> Villager:
	var v = Villager.new()
	v.role = "guard"
	v.display_override = nm
	v.look_extra = lk
	v.lines_override = ["..."]
	get_parent().add_child(v)
	v.global_position = at
	v.home = at
	v.goal = at
	v.wander_r = 0.0
	v.fixed_face = true
	var to = face_to - at
	v.facing = atan2(-to.x, -to.z)
	v.stand_face = v.facing
	if v.model:
		v.model.rotation.y = v.facing
	people.append(v)
	return v


func _folk_person(p: Dictionary, at: Vector3, face_to: Vector3, rank := "") -> Villager:
	return _person(CF().pname(p, String(rec["c"])), _look_of(p, rank), at, face_to)


func _shout(n, t: String, col := Color(1.0, 0.92, 0.75)) -> void:
	if n != null and is_instance_valid(n):
		Combat.popup_text(n.global_position + Vector3.UP * 2.0, L().t(t), col)


# ------------------------------------------------------------------ süsler (MB parçaları)
func _lantern_line(x0: float, z0: float, x1: float, z1: float, col: Color, n := 6) -> void:
	for e in [[x0, z0], [x1, z1]]:
		var b = MB.new()
		b.add("box", Vector3(0, 1.5, 0), Vector3(0.12, 3.0, 0.12), Color(0.35, 0.24, 0.15))
		_pm(b, P(e[0], e[1]))
	for k in n:
		var f := (k + 0.5) / n
		var b2 = MB.new()
		b2.add("sphere", Vector3.ZERO, Vector3(0.34, 0.45, 0.34), col, Vector3.ZERO, 10)
		b2.add("box", Vector3(0, 0.26, 0), Vector3(0.12, 0.06, 0.12), Color(0.15, 0.12, 0.1))
		var sag := sin(f * PI) * 0.4
		_pm(b2, P(lerpf(x0, x1, f), lerpf(z0, z1, f), 2.75 - sag))


func _banner(x: float, z: float, col: Color, h := 3.4, face_add := 0.0) -> void:
	var b = MB.new()
	b.add("box", Vector3(0, h * 0.5, 0), Vector3(0.1, h, 0.1), Color(0.3, 0.22, 0.14))
	b.add("box", Vector3(0.35, h - 1.0, 0), Vector3(0.6, 1.8, 0.03), col)
	_pm(b, P(x, z), face_add)


func _curtain(x0: float, z0: float, x1: float, z1: float, a: Color, b2: Color) -> void:
	# kujira-maku / kōhaku-maku: dikey çizgili perde
	var len := Vector2(x1 - x0, z1 - z0).length()
	var n := maxi(2, int(len / 0.6))
	var ang := atan2(x1 - x0, z1 - z0)
	for k in n:
		var f := (k + 0.5) / n
		var b = MB.new()
		b.add("box", Vector3(0, 1.1, 0), Vector3(0.03, 1.6, len / n), a if k % 2 == 0 else b2)
		_pm(b, P(lerpf(x0, x1, f), lerpf(z0, z1, f)), ang)


func _crate(x: float, z: float, col := Color(0.55, 0.4, 0.25), sz := 0.6, h := 0.0) -> MeshInstance3D:
	var b = MB.new()
	b.add("box", Vector3(0, sz * 0.5, 0), Vector3(sz, sz, sz * 0.8), col)
	b.add("box", Vector3(0, sz * 0.5, 0), Vector3(sz + 0.02, sz * 0.12, sz * 0.82), col.darkened(0.3))
	return _pm(b, P(x, z, h))


func _sack(x: float, z: float) -> void:
	var b = MB.new()
	b.add("sphere", Vector3(0, 0.3, 0), Vector3(0.6, 0.6, 0.5), Color(0.86, 0.8, 0.62), Vector3.ZERO, 8)
	b.add("cyl", Vector3(0, 0.62, 0), Vector3(0.18, 0.12, 0.18), Color(0.7, 0.6, 0.4), Vector3.ZERO, 8)
	_pm(b, P(x, z))


func _table(x: float, z: float, w: float, d: float, col := Color(0.45, 0.3, 0.18)) -> void:
	var b = MB.new()
	b.add("box", Vector3(0, 0.75, 0), Vector3(w, 0.08, d), col)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.add("box", Vector3(sx * (w * 0.5 - 0.08), 0.37, sz * (d * 0.5 - 0.08)), Vector3(0.08, 0.74, 0.08), col.darkened(0.2))
	_pm(b, P(x, z))


# ------------------------------------------------------------------ tören
func _build_toren() -> void:
	var sub := String(rec["sub"])
	var red := Color(0.78, 0.16, 0.14)
	var white := Color(0.95, 0.94, 0.9)
	var black := Color(0.08, 0.08, 0.09)
	match sub:
		"cenaze":
			_curtain(-5.0, -6.0, 5.0, -6.0, black, white)
			var b = MB.new()   # sunak: basamaklı, beyaz örtü, çerçeve, tütsü kabı, çiçekler
			b.add("box", Vector3(0, 0.4, 0), Vector3(3.0, 0.8, 1.2), white)
			b.add("box", Vector3(0, 0.95, -0.25), Vector3(2.2, 0.3, 0.7), white.darkened(0.05))
			b.add("box", Vector3(0, 1.5, -0.35), Vector3(0.6, 0.8, 0.05), black)
			b.add("box", Vector3(0, 1.5, -0.33), Vector3(0.46, 0.64, 0.02), Color(0.55, 0.5, 0.45))
			b.add("cyl", Vector3(0, 0.9, 0.35), Vector3(0.3, 0.2, 0.3), Color(0.4, 0.35, 0.3), Vector3.ZERO, 10)
			for k in 6:
				b.add("sphere", Vector3(-1.2 + k * 0.48, 1.18, -0.05), Vector3(0.28, 0.28, 0.28), [white, Color(0.95, 0.9, 0.4)][k % 2], Vector3.ZERO, 8)
			_pm(b, P(0, -5.0))
		"festival":
			_lantern_line(-7, -4, 7, -4, Color(0.95, 0.45, 0.2), 8)
			_lantern_line(-7, 4, 7, 4, Color(0.95, 0.85, 0.4), 8)
			var yt := [Color(0.85, 0.25, 0.2), Color(0.25, 0.45, 0.8), Color(0.95, 0.7, 0.25)]
			for k in 3:   # yatai (seyyar tezgâh)
				var b2 = MB.new()
				b2.add("box", Vector3(0, 0.5, 0), Vector3(2.2, 1.0, 1.0), Color(0.5, 0.35, 0.2))
				for sx in [-1.0, 1.0]:
					b2.add("box", Vector3(sx * 1.0, 1.4, -0.4), Vector3(0.08, 2.0, 0.08), Color(0.4, 0.28, 0.16))
				b2.add("box", Vector3(0, 2.4, 0), Vector3(2.5, 0.1, 1.6), yt[k], Vector3(-10, 0, 0))
				_pm(b2, P(-6.5 + k * 6.5, -7.0))
			var bd = MB.new()   # taiko davulu ve kaidesi
			bd.add("cyl", Vector3(0, 1.0, 0), Vector3(1.1, 0.9, 1.1), Color(0.55, 0.3, 0.18), Vector3(90, 0, 0), 14)
			bd.add("cyl", Vector3(0, 1.0, 0), Vector3(1.0, 0.92, 1.0), Color(0.92, 0.86, 0.7), Vector3(90, 0, 0), 14)
			bd.add("box", Vector3(0, 0.35, 0), Vector3(1.2, 0.7, 0.6), Color(0.35, 0.22, 0.12))
			drum = _pm(bd, P(0, -3.0))
		_:
			# düğün / bağış / barış / ziyaret / onur / ilan / klan başı / mühür: kōhaku (kırmızı-beyaz) perde, sancaklar, fenerler
			_curtain(-5.5, -6.5, 5.5, -6.5, red, white)
			for sx in [-6.0, 6.0]:
				_banner(sx, -6.0, red if sub != "muhur" else Color(0.85, 0.85, 0.88))
			_lantern_line(-5.5, -1.0, -5.5, -6.0, white, 4)
			_lantern_line(5.5, -1.0, 5.5, -6.0, white, 4)
			if sub == "dugun":
				var b3 = MB.new()   # sake fıçısı + üçlü kase masası
				b3.add("cyl", Vector3(0, 0.45, 0), Vector3(0.8, 0.9, 0.8), Color(0.9, 0.85, 0.7), Vector3.ZERO, 12)
				b3.add("cyl", Vector3(0, 0.45, 0), Vector3(0.82, 0.2, 0.82), red, Vector3.ZERO, 12)
				_pm(b3, P(-2.2, -5.0))
				_table(0, -4.6, 1.6, 0.7, red.darkened(0.3))
			if sub == "bagis":
				_crate(0.6, -4.0, Color(0.6, 0.15, 0.12), 0.7)
				_crate(-0.4, -4.2, Color(0.6, 0.15, 0.12), 0.6)
	# insanlar: klan başı ortada, çevrede klan halkı yarım halka
	var folk := _folk(12)
	if folk.is_empty():
		return
	var head: Dictionary = folk[0]
	_folk_person(head, P(0, -3.2), P(0, 3.0))
	var i := 0
	for p in folk.slice(1):
		var a := lerpf(-1.2, 1.2, float(i) / maxf(1.0, folk.size() - 2.0))
		var at := P(sin(a) * 6.0, -1.0 - cos(a) * 3.5)
		if sub == "dugun" and i < 2:
			at = P(-0.7 + i * 1.4, -1.5)   # gelin ve damat ortada, yan yana
		_folk_person(p, at, P(0, -1.5) if not (sub == "dugun" and i < 2) else P(0, -5.0))
		i += 1


func _process(dt: float) -> void:
	_apply_poses(dt)
	_life += dt
	var pl = Game.player
	if pl == null or not is_instance_valid(pl):
		return
	var d = pl.global_position.distance_to(c)
	if d > 170.0 or (done and d > 120.0) or _life > 900.0:
		queue_free()
		return
	if drum_on and drum != null:
		_beat -= dt
		if _beat <= 0.0:
			_beat = 0.55
			Sfx.play("hit_staff", drum.global_position, 0.4)
	match String(rec["kind"]):
		"toren":
			if not started and d < 10.0 and (Interiors.inst == null or Interiors.inst.inside == ""):
				started = true
				_run_toren()
		"takim":
			if not started and d < 26.0:
				started = true
				_run_takim()
		"teslim":
			if not started and d < 18.0:
				started = true
				_run_teslim()
		"kutlama", "protesto":
			_say_t -= dt
			if d < 18.0 and _say_t <= 0.0 and not people.is_empty():
				_say_t = 3.2
				var n = people.pick_random()
				if String(rec["kind"]) == "kutlama":
					_shout(n, ["Kage-sama'ya şükran!", "Teşekkürler, Kage-sama!", "Kage-sama bizi unutmadı!", "Yaşasın!"].pick_random(), Color(0.7, 1.0, 0.7))
				else:
					_shout(n, ["Sözümüzü dinlemediniz!", "Klanımıza haksızlık bu!", "Bunu unutmayacağız, Kage-sama!", "Konsey hep aynı!"].pick_random(), Color(1.0, 0.55, 0.45))
				if not done and String(rec["kind"]) == "kutlama":
					done = true
					rec["done"] = true
		"devriye":
			_patrol(dt)


func _all(kind: String, extra := {}) -> void:
	for n in people:
		if is_instance_valid(n):
			_pose(n, kind, extra.duplicate())


func _run_toren() -> void:
	var sub := String(rec["sub"])
	var pl = Game.player
	var head = people[0] if not people.is_empty() else null
	var t: String = Progress.kage_title(Progress.home())
	_shout(head, "%s-sama geldi!" % t)
	for n in people:
		if is_instance_valid(n):
			_look_at(n, pl.global_position)
	await get_tree().create_timer(0.8).timeout
	_all("bow", {"len": 2.0})
	await get_tree().create_timer(2.3).timeout
	if not is_instance_valid(self):
		return
	for n in people:
		if is_instance_valid(n):
			_clear_pose(n)
	match sub:
		"dugun":
			var a = people[1] if people.size() > 1 else null
			var b = people[2] if people.size() > 2 else null
			_shout(head, "Kage-sama'nın huzurunda bu iki genci evlendiriyoruz.")
			if a != null and b != null:
				_look_at(a, b.global_position)
				_look_at(b, a.global_position)
				await get_tree().create_timer(1.6).timeout
				_pose(a, "bow", {"len": 1.8})
				_pose(b, "bow", {"len": 1.8})
				await get_tree().create_timer(2.0).timeout
			for n in people.slice(3):
				_pose(n, "clap")
			_shout(head, "Artık bir ailesiniz!")
			await get_tree().create_timer(2.6).timeout
			for n in people.slice(3):
				_pose(n, "cheer")
		"cenaze":
			_shout(head, "Kage-sama'nın gelişi ona son bir onur oldu.")
			for n in people:
				if is_instance_valid(n):
					_look_at(n, P(0, -5.0))
			await get_tree().create_timer(1.2).timeout
			_all("bow", {"len": 4.5})
			await get_tree().create_timer(4.8).timeout
			_shout(head, "Ruhu köyü korusun.")
		"festival":
			drum_on = true
			_shout(head, "Davullar çalsın! Kage-sama aramızda!")
			for k in people.size():
				var n = people[k]
				if not is_instance_valid(n) or k == 0:
					continue
				if k % 2 == 0:
					n.model.play("dance", 0.3)
				else:
					_pose(n, "clap")
			await get_tree().create_timer(7.0).timeout
			drum_on = false
		"bagis":
			_shout(head, "Klanımızın köye bağışı, Kage-sama. Adımız anılırsa onur duyarız.")
			if head != null:
				_pose(head, "bow", {"len": 1.8})
			await get_tree().create_timer(2.4).timeout
			for n in people.slice(1):
				_pose(n, "clap")
		"baris":
			var a2 = people[1] if people.size() > 2 else null
			var b2 = people[2] if people.size() > 2 else null
			_shout(head, "Kage-sama'nın önünde barışın.")
			if a2 != null and b2 != null:
				_look_at(a2, b2.global_position)
				_look_at(b2, a2.global_position)
				await get_tree().create_timer(1.4).timeout
				_pose(a2, "bow", {"len": 1.6})
				_pose(b2, "bow", {"len": 1.6})
				await get_tree().create_timer(1.8).timeout
			for n in people.slice(3):
				_pose(n, "clap")
		"muhur":
			_shout(head, "Yan kolun alnındaki kafes mührü bugün çözülüyor.")
			for n in people.slice(1, 5):
				_pose(n, "seal")
			await get_tree().create_timer(3.0).timeout
			for n in people.slice(1):
				_clear_pose(n)
				_pose(n, "cheer")
			_shout(people[1] if people.size() > 1 else head, "Özgürüz!", Color(0.7, 1.0, 0.7))
		_:
			_shout(head, {"ziyaret": "Mahallemize hoş geldiniz, Kage-sama!", "onur": "Klanımız bu onuru unutmayacak.", "ilan": "Kage-sama'nın sözü herkese duyuruldu.",
				"bas": "Klanın yeni başı Kage-sama'nın huzurunda tanındı."}.get(sub, "Kage-sama'ya şükranlarımızla."))
			await get_tree().create_timer(1.8).timeout
			for n in people.slice(1):
				_pose(n, "clap")
			await get_tree().create_timer(2.5).timeout
			for n in people.slice(1):
				_pose(n, "cheer")
	await get_tree().create_timer(2.5).timeout
	if not is_instance_valid(self):
		return
	# katıldın: klan onurlandı
	var vid := String(rec["vid"])
	var c0 := String(rec["c"])
	CP().change(vid, c0, 6)
	Missions._rep(vid, 2)
	Hud.banner(L().t("TÖRENE KATILDIN"), L().t("%s klanı onurlandı (bağlılık +6).") % CP().cn(c0), Color(1, 0.85, 0.5))
	Kage.add_log(L().t("%s'ne katıldın.") % (L().t(String(TITLES.get(sub, "%s töreni"))) % CP().cn(c0)))
	rec["done"] = true
	done = true
	var wp = Game.profile.get("waypoint")
	if wp is Array and wp.size() > 3 and Vector2(float(wp[0]) - c.x, float(wp[2]) - c.z).length() < 40.0:
		Game.profile.erase("waypoint")
	for n in people:
		if is_instance_valid(n):
			_clear_pose(n)
			if n.model:
				n.model.play("talk" if randf() < 0.4 else "idle", 0.3)


# ------------------------------------------------------------------ takım yola çıkar
func _build_takim() -> void:
	var folk: Array = CF().ninjas(String(rec["vid"]), String(rec["c"]))
	folk = folk.filter(func(p): return not p.get("d", false))
	if folk.size() < 3:
		folk = _folk(4)
	folk.shuffle()
	for k in mini(4, folk.size()):
		var at := P(-1.8 + k * 1.2, -1.0 - (0.0 if k == 0 else 0.8))
		_folk_person(folk[k], at, P(0, 4.0), "jonin" if k == 0 else "chunin")
	var b = MB.new()   # yol çantaları
	b.add("box", Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.4), Color(0.45, 0.4, 0.3))
	_pm(b, P(2.6, -1.6))


func _run_takim() -> void:
	if people.is_empty():
		return
	var lead = people[0]
	var t: String = Progress.kage_title(Progress.home())
	_look_at(lead, Game.player.global_position)
	_shout(lead, {"kurtarma": "Kurtarma takımı hazır, %s-sama. Onları geri getireceğiz!", "arama": "İzleri bulduk, %s-sama. Hemen arıyoruz!",
		"eskort": "Kervan yolunu temizlemeye gidiyoruz, %s-sama.", "cephe": "Gönüllüler cepheye hazır, %s-sama!", "sinir": "Sınır görevine çıkıyoruz, %s-sama.",
		"fidye": "Fidyeyi götürüyoruz, %s-sama. Rehine sağ dönecek."}.get(String(rec["sub"]), "Emredersiniz, %s-sama! Yola çıkıyoruz.") % t)
	_all("bow", {"len": 1.4})
	await get_tree().create_timer(1.8).timeout
	if not is_instance_valid(self):
		return
	rec["done"] = true
	done = true
	# köyün dışına doğru koşarak çıkar (oyuncudan uzağa), gözden kaybolunca kaybolur
	var away: Vector3 = (c - Game.player.global_position)
	away.y = 0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	for k in people.size():
		var n = people[k]
		if is_instance_valid(n):
			_clear_pose(n)
			_go_w(n, n.global_position + away * 45.0 + away.cross(Vector3.UP) * (k - 1.5) * 1.5, 6.0)
	await get_tree().create_timer(7.5).timeout
	for n in people:
		if is_instance_valid(n):
			n.vanish()


# ------------------------------------------------------------------ devriye
var _pat := 0.0
func _build_devriye() -> void:
	var sub := String(rec["sub"])
	var vid := String(rec["vid"])
	for k in 3:
		var lk: Dictionary
		var nm: String
		if sub == "anbu":
			lk = Interiors.anbu_look(["anbu_kedi", "anbu_kurt", "anbu_kus"][k], absi(int(rec["id"])) + k, vid)
			nm = L().t("ANBU Muhafız")
		elif sub == "polis":
			lk = ClanWorld.clan_look("uchiha", "chunin", vid, k == 1, "adult")
			lk = lk.duplicate()
			lk["whole"] = true
			nm = L().t("Keimu Butai")
		else:
			var f: Array = _folk(3)
			lk = _look_of(f[k % maxi(1, f.size())], "jonin") if not f.is_empty() else Interiors.envoy_look(vid)
			nm = CF().pname(f[k % f.size()], String(rec["c"])) if not f.is_empty() else L().t("Muhafız")
		var v := _person(nm, lk, P(-6.0 + k * 6.0, 0.0), P(0, 5.0))
		v.lines_override = [L().t("Mahalle Kage-sama'nın emriyle korunuyor."), L().t("Her şey yolunda.")]


func _patrol(dt: float) -> void:
	_pat -= dt
	if _pat > 0.0:
		return
	_pat = 7.0
	for k in people.size():
		var n = people[k]
		if is_instance_valid(n) and not st.has(n):
			var tgt := P(-8.0 + randf() * 16.0, -6.0 + randf() * 10.0)
			_go_w(n, tgt, 1.3)


# ------------------------------------------------------------------ teslim
var crate_m: MeshInstance3D = null
func _build_teslim() -> void:
	var sub := String(rec["sub"])
	match sub:
		"pirinc":
			for k in 6:
				_sack(-2.0 + (k % 3) * 0.7, -3.0 - int(k / 3) * 0.6)
		"ilac":
			for k in 3:
				_crate(-1.5 + k * 0.8, -3.0, Color(0.92, 0.92, 0.88), 0.5)
		"silah":
			for k in 3:
				_crate(-1.5 + k * 0.8, -3.0, Color(0.35, 0.3, 0.28), 0.6)
		"cicek":
			var b = MB.new()
			for k in 8:
				b.add("sphere", Vector3(-0.7 + (k % 4) * 0.45, 0.9 + int(k / 4) * 0.25, 0), Vector3(0.3, 0.3, 0.3), [Color(0.96, 0.96, 0.95), Color(0.95, 0.85, 0.35)][k % 2], Vector3.ZERO, 8)
			b.add("box", Vector3(0, 0.4, 0), Vector3(2.0, 0.8, 0.5), Color(0.3, 0.25, 0.2))
			_pm(b, P(0, -3.0))
		"su":
			for k in 4:
				var bw = MB.new()
				bw.add("cyl", Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 0.7), Color(0.5, 0.38, 0.25), Vector3.ZERO, 10)
				bw.add("cyl", Vector3(0, 0.91, 0), Vector3(0.6, 0.02, 0.6), Color(0.3, 0.55, 0.7), Vector3.ZERO, 10)
				_pm(bw, P(-1.8 + k * 0.9, -3.0))
		_:
			for k in 3:
				_crate(-1.5 + k * 0.8, -3.0, Color(0.55, 0.2, 0.15), 0.6)
	# el arabası
	var bc = MB.new()
	bc.add("box", Vector3(0, 0.7, 0), Vector3(1.4, 0.15, 2.2), Color(0.45, 0.3, 0.18))
	for sx in [-1.0, 1.0]:
		bc.add("cyl", Vector3(sx * 0.8, 0.45, 0.4), Vector3(0.9, 0.12, 0.9), Color(0.3, 0.2, 0.12), Vector3(0, 0, 90), 12)
	_pm(bc, P(3.0, -2.5))
	var folk := _folk(5)
	if folk.is_empty():
		return
	_folk_person(folk[0], P(0, -1.4), P(0, 4.0))
	for k in range(1, folk.size()):
		_folk_person(folk[k], P(-3.0 + k * 1.3, -4.6), P(0, -2.0))
	# hazinenin taşıyıcısı: sandığı kucağında tutar
	var porter := _person(L().t("Hazine Taşıyıcısı"), Interiors.envoy_look(String(rec["vid"])), P(2.2, -0.6), P(0, -2.0))
	var b2 = MB.new()
	b2.add("box", Vector3.ZERO, Vector3(0.55, 0.4, 0.4), Color(0.55, 0.35, 0.2))
	crate_m = _pm(b2, P(2.2, -0.6, 1.0))
	tray = crate_m
	_pose(porter, "carry")


func _run_teslim() -> void:
	var head = people[0] if not people.is_empty() else null
	var t: String = Progress.kage_title(Progress.home())
	_shout(head, {"pirinc": "Pirinç çuvalları geldi! Kış çıkacak, %s-sama.", "ilac": "İlaçlar ve şifacılar geldi, %s-sama. Sağ olun.", "silah": "Sipariş edilen silahlar teslim edildi, %s-sama.",
		"cicek": "Çiçekleriniz ve taziyeniz ulaştı, %s-sama.", "su": "Su fıçıları geldi! Çocuklar susuz kalmayacak, %s-sama.",
		"sandik": "Hazinenin yardımı ulaştı, %s-sama. Klan size minnettar."}.get(String(rec["sub"]), "Yardımınız ulaştı, %s-sama.") % t)
	for n in people.slice(1):
		if is_instance_valid(n) and n.display != L().t("Hazine Taşıyıcısı"):
			_pose(n, "bow", {"len": 1.6})
	await get_tree().create_timer(2.4).timeout
	if not is_instance_valid(self):
		return
	rec["done"] = true
	done = true
	for n in people.slice(1):
		if is_instance_valid(n) and not st.has(n):
			_pose(n, "clap")


# ------------------------------------------------------------------ eğitim
func _build_egitim() -> void:
	var sub := String(rec["sub"])
	var folk := _folk(1)
	var kids: Array = CF().members(String(rec["vid"]), String(rec["c"])).filter(func(p): return not p.get("d", false) and CF().years(p) >= 8.0 and CF().years(p) < 18.0)
	kids.shuffle()
	if folk.is_empty():
		return
	var master := _folk_person(folk[0], P(0, -4.5), P(0, 0.0), "jonin")
	master.lines_override = [L().t("Gardını al! Bir daha.")]
	var b = MB.new()   # eğitim kazıkları + hedef tahtası
	for k in 3:
		b.add("cyl", Vector3(-3.0 + k * 3.0, 0.75, -7.0), Vector3(0.3, 1.5, 0.3), Color(0.45, 0.32, 0.2), Vector3.ZERO, 8)
	b.add("cyl", Vector3(5.0, 1.4, -6.5), Vector3(1.0, 0.1, 1.0), Color(0.9, 0.85, 0.7), Vector3(90, 0, 0), 14)
	b.add("cyl", Vector3(5.0, 1.4, -6.45), Vector3(0.5, 0.11, 0.5), Color(0.8, 0.2, 0.15), Vector3(90, 0, 0), 14)
	_pm(b, P(0, 0))
	var kinds: Array = {"muhur": ["seal", "seal", "seal"], "kilic": ["aim", "pads", "aim"], "sifa": ["seal", "reach", "seal"]}.get(sub, ["seal", "aim", "pads"])
	for k in mini(4, maxi(2, kids.size())):
		var p: Dictionary = kids[k] if k < kids.size() else folk[0]
		var v := _folk_person(p, P(-2.4 + k * 1.6, -1.6), P(0, -4.5), "chunin" if CF().years(p) >= 13.0 else "civ")
		_pose(v, String(kinds[k % kinds.size()]))
	_pose(master, "wave")
	rec["done"] = true


# ------------------------------------------------------------------ kutlama / protesto
func _build_kutlama() -> void:
	var folk := _folk(7)
	for k in folk.size():
		var a := TAU * k / maxf(1.0, folk.size())
		var v := _folk_person(folk[k], P(cos(a) * 2.6, -3.0 + sin(a) * 2.0), P(0, -3.0))
		if k % 3 == 0:
			v.model.play("dance", 0.3)
		else:
			_pose(v, "cheer" if k % 2 == 0 else "clap")


func _build_protesto() -> void:
	var folk := _folk(7)
	for k in folk.size():
		var v := _folk_person(folk[k], P(-3.6 + k * 1.2, -1.0 - (k % 2) * 0.9), P(0, 6.0))
		v.model.play("fold" if k % 2 == 0 else "no", 0.3)
	_banner(-4.6, -2.0, Color(0.9, 0.88, 0.8), 2.8)
	_banner(4.6, -2.0, Color(0.9, 0.88, 0.8), 2.8)
	rec["done"] = true
