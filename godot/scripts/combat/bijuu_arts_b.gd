extends RefCounted
## KUYRUKLU CANAVARLARIN 6-10. TEKNİKLERİ (2026-12-10, kullanıcı: "bütün bijūlar 10 skill").
## Kaynak: Narutopedia canavar ve jinchūriki sayfaları (_tmp/biju10/p_*.txt): Fūton: Sasandan, Suna Shuriken, Sabaku Kyū,
## Tanuki Neiri, Daibyō Sōgeki (Storm 3), Nibi: Rengokuen, Nezumi Kedama, Hisō, Chōdan Kōro, Daikaisuidan, Kagenade,
## Kakazan, En'en Hōka, Shakugaryūgan, Tsunoori, Futton: Kairiki Musō, Jōki no Yoroi, Hiruma, Chirōkyū (Sansan),
## Mizuame Nabara, Shabondama, Hōmatsu, Mushikui, Gekitō Yōkaku, Kokūn, Chakura Kyūshū, Manjigatame, Kokuhō, Kyūbi Tatsumaki...
## Her teknik o canavarın KENDİ efekt kütüphanesinden (BijuShukakuFX, BijuMatatabiFX...) ve kendi mekaniğiyle; başka doğanın
## hazır çarpma / akış yapısı yok. BijuuArts.use() bilinmeyen anahtarı buraya yollar; oyuncu, jinchūriki NPC ve canavar aynı.

const BA := preload("res://scripts/combat/bijuu_arts.gd")


static func has(key: String) -> bool:
	return key in KEYS


const KEYS := ["suna_sasandan", "suna_shuriken", "sabaku_kyu", "tanuki_neiri", "suna_shigure",
	"daibyo_sogeki", "nibi_rengokuen", "nezumi_kedama", "hiso",
	"chodan_koro", "daikaisuidan", "kagenade", "daibakufu", "ko_bunshin",
	"kakazan", "enen_hoka", "shakugaryugan", "yoken_rengeki", "yoganryu",
	"tsunoori", "kairiki_muso", "joki_no_yoroi", "fungokyaku", "joki_ho",
	"hiruma", "chirokyu", "shabondama", "homatsu", "mizuame_nabara",
	"mushikui", "gekito_yokaku", "kokun", "chakra_kyushu", "hane_arashi",
	"manjigatame", "hachimaki", "sumi_bunshin", "tsuno_tsuki", "hachibi_kaiten",
	"kokuho", "kyubi_tatsumaki", "fu_kanchi", "kyubi_soga", "biju_rasenshuriken"]


static func use(user: Node3D, key: String, c: Dictionary) -> void:
	match key:
		"suna_sasandan": _suna_sasandan(user, c)
		"suna_shuriken": _suna_shuriken(user, c)
		"sabaku_kyu": _sabaku_kyu(user, c)
		"tanuki_neiri": _tanuki_neiri(user, c)
		"suna_shigure": _suna_shigure(user, c)
		"daibyo_sogeki": _daibyo_sogeki(user, c)
		"nibi_rengokuen": _nibi_rengokuen(user, c)
		"nezumi_kedama": _nezumi_kedama(user, c)
		"hiso": _hiso(user, c)
		"chodan_koro": _chodan_koro(user, c)
		"daikaisuidan": _daikaisuidan(user, c)
		"kagenade": _kagenade(user, c)
		"daibakufu": _daibakufu(user, c)
		"ko_bunshin": _ko_bunshin(user, c)
		"kakazan": _kakazan(user, c)
		"enen_hoka": _enen_hoka(user, c)
		"shakugaryugan": _shakugaryugan(user, c)
		"yoken_rengeki": _yoken_rengeki(user, c)
		"yoganryu": _yoganryu(user, c)
		"tsunoori": _tsunoori(user, c)
		"kairiki_muso": _kairiki_muso(user, c)
		"joki_no_yoroi": _joki_no_yoroi(user, c)
		"fungokyaku": _fungokyaku(user, c)
		"joki_ho": _joki_ho(user, c)
		"hiruma": _hiruma(user, c)
		"chirokyu": _chirokyu(user, c)
		"shabondama": _shabondama(user, c)
		"homatsu": _homatsu(user, c)
		"mizuame_nabara": _mizuame_nabara(user, c)
		"mushikui": _mushikui(user, c)
		"gekito_yokaku": _gekito_yokaku(user, c)
		"kokun": _kokun(user, c)
		"chakra_kyushu": _chakra_kyushu(user, c)
		"hane_arashi": _hane_arashi(user, c)
		"manjigatame": _manjigatame(user, c)
		"hachimaki": _hachimaki(user, c)
		"sumi_bunshin": _sumi_bunshin(user, c)
		"tsuno_tsuki": _tsuno_tsuki(user, c)
		"hachibi_kaiten": _hachibi_kaiten(user, c)
		"kokuho": _kokuho(user, c)
		"kyubi_tatsumaki": _kyubi_tatsumaki(user, c)
		"fu_kanchi": _fu_kanchi(user, c)
		"kyubi_soga": _kyubi_soga(user, c)
		"biju_rasenshuriken": _biju_rasenshuriken(user, c)


# ------------------------------------------------------------------ küçük yardımcılar
static func _fx(n: String):
	return LazyFx.g(n)


static func _dir(user: Node3D, c: Dictionary) -> Vector3:
	return BA._flat(c["aim"] - user.global_position)


static func _buff(user: Node3D, name: String, dur: float, mods: Dictionary) -> void:
	if user is Player:
		Buffs.add(name, dur, mods)
	elif user.has_method("add_buff"):
		user.add_buff(name, dur, mods)


static func _heal(user: Node3D, amt: float) -> void:
	if user.get("hp") != null and user.get("max_hp") != null:
		user.hp = minf(float(user.max_hp), float(user.hp) + amt)


static func _status(f: Node, n: String, t: float) -> void:
	if is_instance_valid(f) and f.has_method("apply_status"):
		f.apply_status(n, t)


static func _pop(user: Node3D, txt: String, col: Color) -> void:
	Combat.popup_text(user.global_position + Vector3.UP * 3.0, txt, col)


static func _ball(r: float, col: Color, seg = 12) -> MeshInstance3D:
	var m = BA._mi(BA._sph(0.5, seg, maxi(4, seg / 2)), BA._toon(col))
	m.scale = Vector3.ONE * r * 2.0
	return m


# ================================================================== SHUKAKU — kum + rüzgâr
## Fūton: Sasandan (kanon, Gaara): sıkıştırılmış rüzgârla saçma gibi kum taneleri; kanına giren kum hedefi ağırlaştırır
static func _suna_sasandan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dir: Vector3 = (c["aim"] - from).normalized()
	var side = dir.cross(Vector3.UP).normalized()
	var bl: bool = BA._bl_on("suna_sasandan")
	if bl:   # ağızdan kum saçması konisi (taneler, izler, yere çarpma tozları kendi glb'sinde)
		BA._blx("suna_sasandan", from, dir, s, clampf(80.0 / (75.0 * BA._blk(s)), 0.5, 2.0))
	else:
		_fx("BijuShukakuFX").air_launch(from, dir, s * 0.8)
	Sfx.play("wind", from, 1.1)
	var hitlist: Array = [user]
	for i in 16:
		var d2: Vector3 = (dir + side * randf_range(-0.28, 0.28) + Vector3.UP * randf_range(-0.08, 0.14)).normalized()
		var vis = null if bl else _ball(0.16 * s, BA.SAND.darkened(randf_range(0.0, 0.25)), 8)
		var info = {"dmg": c["dmg"] * 0.12, "element": "fuuton", "knock": 6.0, "kind": "light", "hitstop": 0.02}
		BA._later(0.012 * i, user, func():
			var pr = BA._shot(user, from + d2 * s, d2 * randf_range(60.0, 78.0), 0.35 * s, info, vis, func(pos: Vector3, t: Node3D) -> void:
				_fx("BijuShukakuFX").sand_fall(pos, 0.35 * s, 4)
				if t != null and not t in hitlist:
					hitlist.append(t)
					_status(t, "slow", 3.0)   # kanına karışan kum: ağırlaşır (Gaara sonra kumu oynatır)
			, 3.0, 1.2))


## Suna Shuriken: kumdan dört kollu dönen yıldızlar, hedefe doğru kıvrılarak uçar
static func _suna_shuriken(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var tgt = BA._pick(user, c, 45.0 * s)
	Sfx.play("whoosh", from, 0.8)
	var bl: bool = BA._bl_on("suna_shuriken")
	if bl:   # avuçta kum toplanıp yıldıza sıkışır
		BA._blx("suna_shuriken_launch", from, BA._fwd(user), s)
	for i in 6:
		var mb = MB.new()
		for k in 4:
			var a = k * 90.0
			mb.add("prism", Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a))) * 0.42, Vector3(0.36, 0.08, 0.5), BA.SAND.darkened(0.06 * k), Vector3(0, -a + 90.0, 90.0))
		mb.add("cyl", Vector3.ZERO, Vector3(0.3, 0.1, 0.3), BA.SAND.darkened(0.3), Vector3.ZERO, 10)
		var vis = MeshInstance3D.new()
		vis.mesh = mb.build(LazyFx.g("Props").toon())
		vis.scale = Vector3.ONE * 1.3 * s
		var ang = (i - 2.5) * 0.22
		var d0: Vector3 = BA._fwd(user).rotated(Vector3.UP, ang)
		var info = {"dmg": c["dmg"] * 0.3, "element": "doton", "knock": 10.0, "kind": "light", "hitstop": 0.04}
		BA._later(0.08 * i, user, func():
			var pr = BA._shot(user, from + d0 * 1.5 * s, d0 * 42.0, 0.7 * s, info, null if bl else vis, func(pos: Vector3, _t: Node3D) -> void:
				_fx("BijuShukakuFX").sand_fall(pos, 0.6 * s, 8))
			if bl:
				BA._blx("suna_shuriken", pr.global_position, d0, s, 0.9, pr, true)   # kendi dönüşüyle uçan kum yıldızı
			pr.on_tick = func(p: Projectile, dt: float) -> void:
				if is_instance_valid(vis):
					vis.rotate_y(dt * 18.0)
				if is_instance_valid(tgt) and not tgt.is_dead():   # hedefe kıvrılır
					var want: Vector3 = (tgt.global_position + Vector3.UP - p.global_position).normalized() * p.vel.length()
					p.vel = p.vel.lerp(want, clampf(dt * 2.4, 0.0, 1.0)))


## Sabaku Kyū (kanon: Gaara'nın kum kavrayışı, Shukaku boyunda): yerden dev kum eli fışkırır, hedefi avucuna alır, sonra sıkar
static func _sabaku_kyu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 40.0 * s)
	var at: Vector3 = BA._gp(tgt.global_position if tgt else c["aim"])
	var R = 3.2 * s
	Sfx.play("earth", at, 0.6)
	var root = Node3D.new()
	BA._scene().add_child(root)
	root.global_position = at
	var bl: bool = BA._bl_on("sabaku_kyu")
	if bl:   # yerden dev kum eli: avuç açık yükselir, kapanır, sıkar, dökülür (sıkma anı oyundaki ezmeye denk)
		BA._blx("sabaku_kyu", at, BA._flat(at - user.global_position), s, R / (9.0 * BA._blk(s)), null, false, 0.75)
	for k in (0 if bl else 5):
		var a = k * TAU / 5.0
		var pv = Node3D.new()   # parmak kökü: içe doğru kıvrılır (avuç kapanır)
		root.add_child(pv)
		pv.position = Vector3(cos(a), 0, sin(a)) * R
		var f = BA._mi(BA._cone(0.55, 0.18, 1.0, 9), BA._toon(BA.SAND.darkened(0.04 * k)))
		pv.add_child(f)
		f.scale = Vector3(s, 0.05, s)
		var tw = f.create_tween()
		tw.tween_property(f, "scale", Vector3(s * 1.1, 5.5 * s, s * 1.1), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(f, "position", Vector3.UP * 2.75 * s, 0.25)
		var axis = Vector3(-sin(a), 0, cos(a))   # teğet eksen: parmak merkeze doğru eğilir
		var tw2 = pv.create_tween()
		tw2.tween_interval(0.25)
		tw2.tween_method(func(v: float): if is_instance_valid(pv): pv.basis = Basis(axis, v), 0.0, 0.9, 0.35)
	var hitlist: Array = [user]
	BA._later(0.3, user, func():
		for f in BA._foes(user, at + Vector3.UP * 2.0 * s, R + 1.0):
			BA._sand_coffin(f, 3.0, true)
			hitlist.append(f))
	BA._later(2.6, user, func():
		_fx("BijuShukakuFX").crush(at + Vector3.UP * 2.0 * s, R, s)
		BA._hit(user, at + Vector3.UP * 2.0 * s, R + 0.8, {"dmg": c["dmg"] * 1.2, "element": "doton", "knock": 4.0, "kind": "heavy", "hitstop": 0.1})
		Sfx.play("boom", at, 0.7)
		BA._shake(0.4))
	BA._fade_free(root, 3.4)


## Tanuki Neiri no Jutsu (kanon, Gaara): jinchūriki bilerek uyur, Shukaku tamamen uyanır. Uyurken savunmasız, sonra canavar azgın
static func _tanuki_neiri(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	BA._bind(user, 1.4)
	_pop(user, "Tanuki Neiri...", BA.SAND)
	var h = BA._body_h(user, c)
	var bl: bool = BA._bl_on("tanuki_neiri")
	if bl:   # uyku mührü çözülür: yerde çatlak halka, lanet desenli kum-chakra şeritleri, uyanışta dışa dalga
		BA._blx("tanuki_neiri", BA._gp(user.global_position), BA._fwd(user), s, clampf(h / (47.3 * BA._blk(s)), 0.1, 2.0))
	BA._ticker(user.global_position, 1.4, 0.15, func(_n: Node3D, _e: float) -> void:
		if is_instance_valid(user):
			_fx("BijuShukakuFX").sand_fall(user.global_position + Vector3.UP * h * randf_range(0.3, 1.0), 0.5 * s, 5))
	BA._later(1.4, user, func():
		_pop(user, "SHUKAKU UYANDI!", Color(1.0, 0.8, 0.4))
		Sfx.play("roar", user.global_position, 0.9)
		if not bl:
			_fx("BijuShukakuFX").flood_ring(BA._gp(user.global_position), 6.0 * s, s)
		BA._shake(0.5)
		_buff(user, "tanuki_neiri", 14.0, {"melee": 1.35, "jutsu": 1.3})
		BA._ticker(user.global_position, 14.0, 1.0, func(_n: Node3D, _e: float) -> void:
			if is_instance_valid(user):
				_heal(user, float(user.max_hp) * 0.02)   # kum yaraları kapatır
				_fx("BijuShukakuFX").sand_fall(user.global_position + Vector3.UP * h, 0.4 * s, 4)))


## Suna Shigure (kanon, Gaara): hedefin üstüne kum yağmuru; taneler çiviler gibi iner, alan kumla kaplanıp yavaşlatır
static func _suna_shigure(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var at = BA._center(user, c, 45.0 * s)
	var R = 9.0 * s
	Sfx.play("wind", at, 0.5)
	var bl: bool = BA._bl_on("suna_shigure_rain")
	if bl:   # kum sütunu göğe püskürür, hedefin üstüne sert kum taneleri yağar
		BA._blx("suna_shigure_launch", BA._gp(user.global_position), BA._fwd(user), s)
		BA._blx("suna_shigure_rain", at, BA._flat(at - user.global_position), s, R / (25.0 * BA._blk(s)))
	BA._ticker(at, 3.0, 0.1, func(_n: Node3D, _e: float) -> void:
		for k in (0 if bl else 6):
			var q = at + Vector3(randf_range(-R, R), 0, randf_range(-R, R))
			if q.distance_to(at) > R:
				continue
			var g = _ball(0.12 * s, BA.SAND.darkened(randf_range(0.0, 0.3)), 6)
			BA._scene().add_child(g)
			g.global_position = q + Vector3.UP * 14.0 * s
			var tw = g.create_tween()
			tw.tween_property(g, "global_position", BA._gp(q), 0.35).set_ease(Tween.EASE_IN)
			tw.tween_callback(g.queue_free)
		for f in BA._hit(user, at + Vector3.UP * s, R, {"dmg": c["dmg"] * 0.06, "element": "doton", "knock": 0.0, "kind": "light", "no_blood": true}):
			_status(f, "slow", 1.2))
	if not bl:
		_fx("BijuShukakuFX").flood_ring(at, R, s)


# ================================================================== MATATABI — mavi alev kedi
## Daibyō Sōgeki (Storm 3 adı, kanonda Matatabi'nin "sağlam vuruşu"): iki dev pençe çapraz iner (X), hedef havaya savrulur
static func _daibyo_sogeki(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _dir(user, c)
	var p0: Vector3 = user.global_position + d * 2.4 * s + Vector3.UP * 1.2 * s
	var bl: bool = BA._mo("daibyo_sogeki")
	if bl:
		# iki pençenin çapraz hilal izleri; temas model karesi 10 sonrası (0.33 sn) = oyunda ilk vuruş 0.12 sn
		BA._mx("daibyo_sogeki", BA._gp(user.global_position), d, s, 1.0, null, false, 0.33 / 0.18)
	for k in 2:
		BA._later(0.12 + 0.16 * k, user, func():
			var cd: Vector3 = d.rotated(Vector3.UP, 0.6 if k == 0 else -0.6)
			if not bl:
				BA._claw_marks(p0, cd, s * 1.4)
				_fx("BijuMatatabiFX").wisp(p0, s)
			BA._hit(user, p0, 3.6 * s, {"dmg": c["dmg"] * 0.6, "element": "katon", "burn": 2.0, "knock": 8.0 + k * 10.0, "launch": 2.0 + k * 7.0, "kind": "heavy", "dir": d, "hitstop": 0.08})
			Sfx.play("swing_heavy", p0, 0.8))
	BA._shake(0.3)


## Nibi: Rengokuen (Storm 3 adı; kanon: Matatabi'nin büyük ateşi): hedefin altından sarmal mavi alev hortumu yükselir, içe çeker, yakar
static func _nibi_rengokuen(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var at = BA._center(user, c, 45.0 * s)
	var R = 7.5 * s
	Sfx.play("fire", at, 0.5)
	var bl: bool = BA._mo("nibi_rengokuen")
	if bl:
		# sarmal hortum (16 m model yanık daire); tepe patlaması model karesi 70 = oyunda 4 sn
		BA._mx("nibi_rengokuen", BA._gp(at), BA._flat(at - user.global_position), s, R / (16.0 * BA._mk(s)), null, false, (70.0 / 30.0) / 4.0)
	BA._ticker(at, 4.0, 0.2, func(_n: Node3D, el: float) -> void:
		var a = el * 7.0
		for k in (0 if bl else 3):
			var q = at + Vector3(cos(a + k * TAU / 3.0), 0, sin(a + k * TAU / 3.0)) * R * (1.0 - el / 5.0)
			_fx("BijuMatatabiFX").pillar(q, s * 0.8)
		for f in BA._foes(user, at + Vector3.UP * s, R + 2.0):
			var v: Vector3 = BA._flat(at - f.global_position) * 6.0
			if f is CharacterBody3D and not BA._is_giant(f):
				f.velocity += v * 0.5   # sarmal içe çeker
		BA._hit(user, at + Vector3.UP * 2.0 * s, R, {"dmg": c["dmg"] * 0.07, "element": "katon", "burn": 3.0, "knock": 0.0, "kind": "light", "no_blood": true}))
	BA._later(4.0, user, func():
		if not bl:
			_fx("BijuMatatabiFX").blast(at, s, R)
		BA._hit(user, at + Vector3.UP * s, R, {"dmg": c["dmg"] * 0.9, "element": "katon", "burn": 4.0, "knock": 18.0, "launch": 9.0, "kind": "heavy"})
		BA._shake(0.5))


## Nezumi Kedama (kanon, Yugito'nun fare tekniği): mavi alevli kıl yumağı fareler yerde zikzak koşup hedefe yapışır, patlar
static func _nezumi_kedama(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 40.0 * s)
	Sfx.play("fire", user.global_position, 1.3)
	for i in 5:
		var mb = MB.new()
		mb.add("sphere", Vector3.ZERO, Vector3(0.9, 0.7, 1.1), Color(0.25, 0.4, 1.0), Vector3.ZERO, 10)
		for k in 9:   # kıl tutamları
			var a = k * TAU / 9.0
			mb.add("cone", Vector3(cos(a) * 0.35, 0.25, sin(a) * 0.4), Vector3(0.12, 0.4, 0.12), Color(0.55, 0.7, 1.0), Vector3(rad_to_deg(sin(a)) * 0.6, 0, -rad_to_deg(cos(a)) * 0.6), 5)
		mb.add("cone", Vector3(0, 0.05, -0.75), Vector3(0.06, 0.7, 0.06), Color(0.2, 0.3, 0.9), Vector3(-80, 0, 0), 5)   # kuyruk
		var m = MeshInstance3D.new()
		m.mesh = mb.build(_fx("BijuMatatabiFX").mat(3.0))
		BA._scene().add_child(m)
		m.scale = Vector3.ONE * 0.8 * s
		var start: Vector3 = BA._gp(user.global_position + BA._fwd(user).rotated(Vector3.UP, (i - 2) * 0.4) * 2.0 * s) + Vector3.UP * 0.4 * s
		m.global_position = start
		var st = {"t": 0.0, "z": randf() * TAU}
		var tm = Timer.new()
		tm.wait_time = 0.03
		tm.autostart = true
		m.add_child(tm)
		tm.timeout.connect(func():
			st["t"] += 0.03
			var goal: Vector3 = tgt.global_position if is_instance_valid(tgt) and not tgt.is_dead() else c["aim"]
			var to: Vector3 = BA._flat(goal - m.global_position)
			var zig: Vector3 = to.cross(Vector3.UP) * sin(st["t"] * 14.0 + st["z"]) * 0.7
			var np: Vector3 = m.global_position + (to + zig).normalized() * 0.03 * 26.0 * s
			np.y = Game.ground_height(np.x, np.z) + 0.4 * s
			m.look_at(np + to, Vector3.UP)
			m.global_position = np
			if st["t"] > 0.2 and int(st["t"] * 33.0) % 4 == 0:
				_fx("BijuMatatabiFX").wisp(np, s * 0.5)
			if m.global_position.distance_to(goal) < 1.4 * s or st["t"] > 3.5:
				_fx("BijuMatatabiFX").pop(np, s)
				BA._hit(user, np + Vector3.UP * 0.6 * s, 2.6 * s, {"dmg": c["dmg"] * 0.3, "element": "katon", "burn": 3.0, "knock": 9.0, "launch": 3.0, "kind": "heavy"})
				Sfx.play("boom", np, 1.3)
				m.queue_free())


## Hisō (kanon, Yugito'nun "uçan pençesi"): yüksek sıçrayış, pençeler açık dalış; yere inişte halka, havadakiler aşağı çarpılır
static func _hiso(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 34.0 * s)
	var to: Vector3 = BA._gp(tgt.global_position if tgt else c["aim"])
	var d = BA._flat(to - user.global_position)
	Sfx.play("whoosh", user.global_position, 0.6)
	BA._move(user, to - d * 1.0 * s, 0.7, 12.0 * s, func(_k: float, p: Vector3) -> void:
		if randf() < 0.5:
			_fx("BijuMatatabiFX").wisp(p, s * 0.7)
	, func(p: Vector3) -> void:
		BA._claw_marks(p + d * 1.2 * s + Vector3.UP * 0.4 * s, d, s * 1.2)
		BA._claw_marks(p + d * 1.2 * s + Vector3.UP * 0.4 * s, d.rotated(Vector3.UP, 0.5), s)
		_fx("BijuMatatabiFX").land_ring(p, s * 1.3)
		_fx("BijuMatatabiFX").burn_patch(p, s, 4.0)
		BA._hit(user, p + Vector3.UP * s, 4.8 * s, {"dmg": c["dmg"] * 1.1, "element": "katon", "burn": 3.0, "knock": 14.0, "launch": -6.0, "kind": "heavy", "hard_down": true, "hitstop": 0.1})
		Sfx.play("hit_heavy", p, 0.8)
		BA._shake(0.5))


# ================================================================== ISOBU — su + mercan + kabuk
## Chōdan Kōro (Storm 3 adı; kanon: kabuk kulesi düşüşü): yükseğe sıçrar, kabuğuna kapanıp hedefe çakılır; dikenli dalga
static func _chodan_koro(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var to = BA._center(user, c, 36.0 * s)
	Sfx.play("whoosh", user.global_position, 0.5)
	var bl: bool = BA._xo("isobu", "chodan_koro_impact")
	BA._move(user, to, 0.85, 18.0 * s, func(_k: float, _p: Vector3) -> void: pass, func(p: Vector3) -> void:
		if bl:
			# kabuk yere çarpar: şok halkası + iki halka mercan dikeni (model r 46 m)
			BA._xx("isobu", "chodan_koro_impact", BA._gp(p), BA._fwd(user), s, 7.0 * s / (46.0 * BA._xk("isobu", s)))
			for k in 8:
				var a2 = k * TAU / 8.0
				BA._coral_body(p + Vector3(cos(a2), 0, sin(a2)) * 4.5 * s, 2.4 * s, 2.0)
		else:
			_fx("BijuIsobuFX").splash(p, s * 1.6)
			_fx("BijuIsobuFX").sango_burst(p, 6.0 * s, s)
		for k in (0 if bl else 8):
			var a = k * TAU / 8.0
			BA._coral(p + Vector3(cos(a), 0, sin(a)) * 4.5 * s, 2.4 * s, 4.0, BA.CORAL)
		BA._hit(user, p + Vector3.UP * s, 7.0 * s, {"dmg": c["dmg"] * 1.3, "element": "suiton", "knock": 26.0, "launch": 8.0, "kind": "heavy", "hitstop": 0.12})
		Sfx.play("boom", p, 0.6)
		BA._shake(0.8))


## Suiton: Daikaisuidan (Storm 3 adı): ağızdan dev su kütlesi mermisi; çarpınca dalga olup her şeyi geri iter, ıslatır
static func _daikaisuidan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dir = (c["aim"] - from).normalized()
	var bl: bool = BA._xo("isobu", "daikaisuidan_shot")
	var vis = null
	if not bl:
		vis = BA._mi(BA._sph(0.5, 20, 10), BA._glass(Color(0.35, 0.65, 0.95), 0.6, 0.3))
		vis.scale = Vector3.ONE * 3.2 * s
	Sfx.play("water", from, 0.6)
	var info = {"dmg": c["dmg"] * 0.8, "element": "suiton", "knock": 34.0, "launch": 6.0, "kind": "heavy", "hitstop": 0.08, "wet": 4.0}
	var pr = BA._shot(user, from + dir * 2.0 * s, dir * 38.0, 1.6 * s, info, vis, func(pos: Vector3, _t: Node3D) -> void:
		if bl:
			# kütle yere yayılıp hilal dalgaya döner (model 70 m)
			BA._xx("isobu", "daikaisuidan_wave", BA._gp(pos), BA._flat(dir), s, 16.0 * s / (70.0 * BA._xk("isobu", s)))
		else:
			_fx("BijuIsobuFX").splash(pos, s * 2.2)
		for f in BA._hit(user, pos, 8.0 * s, {"dmg": c["dmg"] * 0.4, "element": "suiton", "knock": 28.0, "kind": "heavy"}):
			_status(f, "wet", 6.0)
		Sfx.play("water", pos, 0.5))
	if bl:
		if pr:
			BA._xx("isobu", "daikaisuidan_shot", pr.global_position, dir, s, 1.8 * s / (8.0 * BA._xk("isobu", s)), pr, true)
		return
	pr.on_tick = func(p: Projectile, _dt: float) -> void:
		if randf() < 0.4:
			_fx("BijuIsobuFX").splash(p.global_position - p.vel.normalized() * 1.4 * s, s * 0.4)


## Kagenade (kanon adı; Shadow Stroke): kuyrukla yeri süpüren yarım daire; yerdekileri biçer, yere düşürür
static func _kagenade(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = BA._gp(user.global_position)
	var d = _dir(user, c)
	var hitlist: Array = [user]
	var bl: bool = BA._xo("isobu", "kagenade")
	if bl:
		BA._xx("isobu", "kagenade", o, d, s)   # kuyruk uçlarının ölçülen yolu: canavar boyunda kendi ölçüsü
	for i in 9:
		BA._later(0.035 * i, user, func():
			var a = -PI * 0.5 + PI * float(i) / 8.0
			var q = o + d.rotated(Vector3.UP, a) * 6.5 * s
			if not bl:
				_fx("BijuIsobuFX").splash(q, s * 0.8)
			for f in BA._hit(user, q + Vector3.UP * 0.6 * s, 2.4 * s, {"dmg": c["dmg"] * 0.5, "element": "suiton", "knock": 12.0, "kind": "heavy", "hard_down": true}, hitlist):
				hitlist.append(f))
	Sfx.play("swing_heavy", o, 0.6)


## Suiton: Daibakufu (kanon su tekniği, Sanbi boyunda): önüne dev şelale dalgası kopar, yolundakileri sürükler
static func _daibakufu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = BA._gp(user.global_position)
	var d = _dir(user, c)
	var side = d.cross(Vector3.UP)
	var hitlist: Array = [user]
	Sfx.play("water", o, 0.5)
	var bl: bool = BA._xo("isobu", "daibakufu")
	if bl:
		# su duvarı yükselir ve 200 m (model) ileri yürür: oyundaki 33 s'lik şeride uydurulur
		BA._xx("isobu", "daibakufu", o, d, s, 32.6 * s / (200.0 * BA._xk("isobu", s)), null, false, 2.5)
	for i in 12:
		BA._later(0.07 * i, user, func():
			var q = o + d * (4.0 + i * 2.6) * s
			for k in (0 if bl else 3):
				var w = BA._mi(BA._sph(0.5, 14, 7), BA._glass(Color(0.3, 0.6, 0.92), 0.55, 0.2))
				BA._scene().add_child(w)
				w.global_position = q + side * (k - 1) * 3.0 * s
				w.scale = Vector3(3.4, 0.2, 2.2) * s
				var tw = w.create_tween()
				tw.tween_property(w, "scale", Vector3(3.6, 5.0 - i * 0.2, 2.6) * s, 0.18)
				tw.tween_property(w, "scale", Vector3(3.6, 0.3, 2.6) * s, 0.5)
				tw.tween_callback(w.queue_free)
			if not bl:
				_fx("BijuIsobuFX").splash(q + Vector3.UP * 3.0 * s, s)
			for f in BA._hit(user, q + Vector3.UP * 1.5 * s, 4.4 * s, {"dmg": c["dmg"] * 0.18, "element": "suiton", "knock": 22.0, "dir": d, "kind": "heavy"}, hitlist):
				hitlist.append(f)
				_status(f, "wet", 6.0))
	BA._shake(0.4)


## Sanbi Ko-Bunshin (kanon: Sanbi'nin minik klonları — Guren'in kristaline dayanır): dört küçük dikenli kaplumbağa koşup ısırır
static func _ko_bunshin(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	Sfx.play("water", user.global_position, 1.4)
	if BA._xo("isobu", "ko_bunshin"):
		# dört minik kopya yakadan çıkıp koşar, ısırma karesi 78 (model 115 m ileri)
		var tg0 = BA._pick(user, c, 40.0 * s)
		var goal0: Vector3 = tg0.global_position if tg0 else c["aim"]
		var o0: Vector3 = BA._gp(user.global_position)
		var dist0: float = Vector2(goal0.x - o0.x, goal0.z - o0.z).length()
		BA._xx("isobu", "ko_bunshin", o0, BA._flat(goal0 - o0), s, clampf(dist0 / (115.0 * BA._xk("isobu", s)), 0.3, 1.6))
		BA._later(78.0 / 30.0, user, func():
			for f in BA._hit(user, goal0 + Vector3.UP * 0.6 * s, 4.0 * s, {"dmg": c["dmg"] * 1.0, "element": "suiton", "knock": 6.0, "kind": "light"}):
				_status(f, "slow", 2.0))
		return
	for i in 4:
		var tgt = BA._pick(user, c, 40.0 * s)
		var mb = MB.new()
		mb.add("hemi", Vector3.ZERO, Vector3(1.0, 1.0, 1.15), Color(0.42, 0.5, 0.38), Vector3.ZERO, 12)
		for k in 6:
			var a = k * TAU / 6.0
			mb.add("cone", Vector3(cos(a) * 0.32, 0.28, sin(a) * 0.36), Vector3(0.12, 0.3, 0.12), Color(0.85, 0.82, 0.7), Vector3(rad_to_deg(sin(a)) * 0.5, 0, -rad_to_deg(cos(a)) * 0.5), 5)
		mb.add("sphere", Vector3(0, 0.08, 0.62), Vector3(0.32, 0.26, 0.3), Color(0.5, 0.58, 0.44), Vector3.ZERO, 8)
		mb.add("sphere", Vector3(0.09, 0.14, 0.74), Vector3(0.06, 0.06, 0.04), Color(0.9, 0.2, 0.15), Vector3.ZERO, 6)
		mb.add("sphere", Vector3(-0.09, 0.14, 0.74), Vector3(0.06, 0.06, 0.04), Color(0.9, 0.2, 0.15), Vector3.ZERO, 6)
		var m = MeshInstance3D.new()
		m.mesh = mb.build(LazyFx.g("Props").toon())
		BA._scene().add_child(m)
		m.scale = Vector3.ONE * 1.1 * s
		m.global_position = BA._gp(user.global_position + BA._fwd(user).rotated(Vector3.UP, (i - 1.5) * 0.7) * 3.0 * s)
		_fx("BijuIsobuFX").splash(m.global_position, s * 0.6)
		var st = {"t": 0.0}
		var tm = Timer.new()
		tm.wait_time = 0.04
		tm.autostart = true
		m.add_child(tm)
		tm.timeout.connect(func():
			st["t"] += 0.04
			var goal: Vector3 = tgt.global_position if is_instance_valid(tgt) and not tgt.is_dead() else c["aim"]
			var to: Vector3 = BA._flat(goal - m.global_position)
			var np: Vector3 = m.global_position + to * 0.04 * 14.0 * s
			np.y = Game.ground_height(np.x, np.z) + absf(sin(st["t"] * 16.0)) * 0.3 * s
			m.look_at(np + to, Vector3.UP)
			m.global_position = np
			if m.global_position.distance_to(goal) < 1.5 * s or st["t"] > 4.0:
				_fx("BijuIsobuFX").splash(np, s)
				for f in BA._hit(user, np + Vector3.UP * 0.6 * s, 2.2 * s, {"dmg": c["dmg"] * 0.3, "element": "suiton", "knock": 6.0, "kind": "light"}):
					_status(f, "slow", 2.0)
				m.queue_free())


# ================================================================== SON GOKŪ — lav
## Yōton: Kakazan (kanon adı: Kakazan, Çiçek–Meyve Dağı): canavarın kendisi yanardağ olur; çevresine yay çizen lav bombaları yağar
static func _kakazan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = BA._gp(user.global_position)
	var h = BA._body_h(user, c)
	Sfx.play("boom", o, 0.5)
	var bl: bool = BA._xo("son_goku", "kakazan")
	if bl:
		# beden yanardağ: sırttan fışkırık + her yöne lav bombaları (model 40-120 m)
		BA._xx("son_goku", "kakazan", o, BA._fwd(user), s, 16.0 * s / (120.0 * BA._xk("son_goku", s)))
	else:
		_fx("BijuSonGokuFX").heat_ring(o, 6.0 * s)
	for i in 12:
		BA._later(0.08 * i, user, func():
			var a = randf() * TAU
			var q = o + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 16.0) * s
			var rock = null if bl else _fx("BijuSonGokuFX").lava_rock(1.1 * s)
			var from = user.global_position + Vector3.UP * h
			var vel = BA._flat(q - o) * (q.distance_to(o) / 1.2) + Vector3.UP * 14.0
			BA._shot(user, from, vel, 0.8 * s, {"dmg": c["dmg"] * 0.22, "element": "yoton", "burn": 3.0, "knock": 12.0, "kind": "heavy"}, rock, func(pos: Vector3, _t: Node3D) -> void:
				if not bl:
					_fx("BijuSonGokuFX").splash(pos, s)
				BA._lava_pool(user, BA._gp(pos), s * 0.7, c["dmg"] * 0.05, 5.0, not bl)
			, 24.0, 3.0))
	BA._shake(0.6)


## En'en Hōka (kanon adı; Monkey Flame Arson): ağızdan lavlı alev seli; yere düştüğü çizgi boyunca yarıklar tutuşur
static func _enen_hoka(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var d = _dir(user, c)
	Sfx.play("fire", from, 0.5)
	var hitlist: Array = [user]
	var bl: bool = BA._xo("son_goku", "enen_hoka_stream")
	if bl:
		# ağızdan yapışkan lav seli, düştüğü çizgide yer yarılıp tutuşur (model 140 m)
		var km: float = 23.0 * s / (140.0 * BA._xk("son_goku", s))
		BA._xx("son_goku", "enen_hoka_stream", from, d, s, km)
		BA._later(0.2, user, func():
			BA._xx("son_goku", "enen_hoka_ground", BA._gp(user.global_position), d, s, km))
	for i in 10:
		BA._later(0.06 * i, user, func():
			var q = BA._gp(user.global_position + d * (3.0 + i * 2.2) * s)
			if not bl:
				_fx("BijuSonGokuFX").spew(from, s * 0.6, 3)
				_fx("BijuSonGokuFX").fissure(q, s, 4.0)
			for f in BA._hit(user, q + Vector3.UP * s, 2.8 * s, {"dmg": c["dmg"] * 0.12, "element": "yoton", "burn": 4.0, "knock": 4.0, "kind": "light"}, hitlist):
				hitlist.append(f))


## Yōton: Shakugaryūgan (kanon, Rōshi): ağızdan art arda kızgın lav kayaları; yay çizip hedefin çevresine düşer
static func _shakugaryugan(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var aim = BA._center(user, c, 45.0 * s)
	Sfx.play("earth", from, 0.7)
	var bl: bool = BA._xo("son_goku", "shakugaryugan_rock")
	var kk: float = BA._xk("son_goku", s)
	for i in 7:
		BA._later(0.12 * i, user, func():
			var q = aim + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)) * s
			var flight = 0.7
			var vel = (q - from) / flight + Vector3.UP * 9.8 * flight * 0.5 * 2.0
			var rock = null if bl else _fx("BijuSonGokuFX").lava_rock(0.9 * s)
			var pr = BA._shot(user, from, vel, 0.7 * s, {"dmg": c["dmg"] * 0.28, "element": "yoton", "burn": 3.0, "knock": 14.0, "launch": 4.0, "kind": "heavy"}, rock, func(pos: Vector3, _t: Node3D) -> void:
				if bl:
					BA._xx("son_goku", "shakugaryugan_impact", BA._gp(pos), BA._flat(vel), s, 2.0 * s / (10.0 * kk))
				else:
					_fx("BijuSonGokuFX").splash(pos, s * 0.8)
			, 19.6, 3.0)
			if bl and pr:
				BA._xx("son_goku", "shakugaryugan_rock", pr.global_position, vel.normalized(), s, 0.9 * s / (3.0 * kk), pr, true))


## Yōken Rengeki (Rōshi'nin lav chakra modu yumrukları): lavla kaplı yumruklarla dört darbe; her darbe yanık bırakır
static func _yoken_rengeki(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _dir(user, c)
	var bl: bool = BA._xo("son_goku", "yoken_impact")
	var kk: float = BA._xk("son_goku", s)
	if bl:
		# lav kaplı yumruklar: kemiğe iliştirilmiş lav kılıfı iki elde
		var rg = user.get("rig")
		if rg != null and is_instance_valid(rg):
			for a in rg.arms:
				if a.has("hand") and is_instance_valid(a["hand"]):
					BA._free_after(BA._xx("son_goku", "yoken_fist", a["hand"].global_position, d, s, 1.0, a["hand"], true), 0.75)
	for k in 4:
		BA._later(0.14 * k, user, func():
			var p = user.global_position + d * 2.0 * s + Vector3.UP * 1.2 * s
			user.global_position += d * 0.5 * s
			if bl:
				# görüntü vuran elin önünde (dev bedende yumruk gövdeden çok ileride)
				var rg2 = user.get("rig")
				if rg2 != null and is_instance_valid(rg2) and rg2.arms.size() == 2 and is_instance_valid(rg2.arms[k % 2]["hand"]):
					p = rg2.arms[k % 2]["hand"].global_position + d * 0.6 * s
				if k < 3:
					BA._xx("son_goku", "yoken_impact", p, d, s, 2.6 * s / (8.0 * kk))
				else:
					BA._xx("son_goku", "yoken_launch", BA._gp(p), d, s, 2.6 * s / (8.0 * kk))
			else:
				_fx("BijuSonGokuFX").splash(p, s * 0.6)
				_fx("BijuSonGokuFX").heat_ring(BA._gp(p), 2.0 * s)
			BA._hit(user, p, 2.6 * s, {"dmg": c["dmg"] * (0.25 if k < 3 else 0.6), "element": "yoton", "burn": 2.0, "knock": 4.0 if k < 3 else 24.0, "launch": 0.0 if k < 3 else 8.0, "kind": "light" if k < 3 else "heavy", "dir": d, "hitstop": 0.05})
			Sfx.play("hit_heavy" if k == 3 else "punch", p, 0.9))


## Yōton: Yōganryū (Son Gokū'nun lav seli): önündeki yer yarılır, lav nehri ileri akar; içinde kalan yanar ve yavaşlar
static func _yoganryu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = BA._gp(user.global_position)
	var d = _dir(user, c)
	Sfx.play("earth", o, 0.5)
	var bl: bool = BA._xo("son_goku", "yoganryu")
	if bl:
		# yer yarılır, lav nehri ileri akar (model 22 + 130 m)
		BA._xx("son_goku", "yoganryu", o, d, s, 28.0 * s / (152.0 * BA._xk("son_goku", s)))
	for i in 9:
		BA._later(0.12 * i, user, func():
			var q = BA._gp(o + d * (4.0 + i * 3.0) * s)
			if not bl:
				_fx("BijuSonGokuFX").fissure(q, s * 1.2, 6.0)
			BA._lava_pool(user, q, s * 0.8, c["dmg"] * 0.06, 6.0, not bl)
			for f in BA._hit(user, q + Vector3.UP * 0.5 * s, 3.0 * s, {"dmg": c["dmg"] * 0.12, "element": "yoton", "burn": 3.0, "knock": 2.0, "kind": "light"}):
				_status(f, "slow", 2.0))


# ================================================================== KOKUŌ — buhar, boynuz
## Tsunoori (kanon adı; Horn Breaking): boynuzla yukarı savurma — korumayı kırar, hedef sersemler
static func _tsunoori(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _dir(user, c)
	var p = user.global_position + d * 2.4 * s + Vector3.UP * s
	if BA._xo("kokuo", "tsunoori"):
		# boynuz yolunu izleyen hilal buhar şeridi + yelpaze toprak çatlakları ve fırlayan parçalar (Blender)
		BA._xx("kokuo", "tsunoori", BA._gp(user.global_position), d, s, 1.0)
	else:
		_fx("BijuKokuoFX").flash(p, 2.0 * s)
	for f in BA._hit(user, p, 3.2 * s, {"dmg": c["dmg"] * 0.9, "element": "futton", "knock": 10.0, "launch": 12.0, "kind": "heavy", "dir": d, "unblockable": true, "hitstop": 0.1}):
		_status(f, "stun", 1.0)
		if f.get("guarding") != null:
			f.guarding = false   # boynuz korumayı kırar
	Sfx.play("hit_heavy", p, 0.7)
	BA._shake(0.35)


## Futton: Kairiki Musō (kanon, Han): chakra kaynama noktasına çıkar; buhar bedeni iter, yumruklar ve tekmeler ağırlaşır
static func _kairiki_muso(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var h = BA._body_h(user, c)
	_buff(user, "kairiki_muso", 10.0, {"melee": 1.45, "speed": 1.1})
	_pop(user, "KAIRIKI MUSŌ", BA.STEAM)
	Sfx.play("th_steam", user.global_position, 0.7)
	var bl: bool = BA._xo("kokuo", "kairiki_muso")
	if bl:
		# sırt çizgisi ve bacaklardan kıvrılarak yükselen kalın buhar halatları (Blender), 10 sn
		var rg = user.get("rig")
		var hp: Node3D = rg.hips if rg != null and is_instance_valid(rg) and rg.get("hips") != null else user
		BA._free_after(BA._xx("kokuo", "kairiki_muso", hp.global_position, BA._fwd(user), s, 1.0, hp, true), 10.0)
	BA._ticker(user.global_position, 10.0, 0.3, func(_n: Node3D, _e: float) -> void:
		if not bl and is_instance_valid(user):
			_fx("BijuKokuoFX").cloud(user.global_position + Vector3.UP * h * randf_range(0.3, 0.9), s * 0.4, 1.0, 0.8))


## Jōki no Yoroi (kanon, Han'ın buhar zırhı): sırttaki buhar kazanından çevreye fışkırma; yakına gelen her saldırgan haşlanıp savrulur
static func _joki_no_yoroi(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var h = BA._body_h(user, c)
	_pop(user, "JŌKI NO YOROI", BA.STEAM)
	var bl: bool = BA._xo("kokuo", "joki_no_yoroi")
	if bl:
		# bedenin çevresinde dönen buhar akıntıları + menfezlerden fışkırma (Blender), 9 sn
		var rg = user.get("rig")
		var hp: Node3D = rg.hips if rg != null and is_instance_valid(rg) and rg.get("hips") != null else user
		BA._free_after(BA._xx("kokuo", "joki_no_yoroi", hp.global_position, BA._fwd(user), s, 1.0, hp, true), 9.0)
	BA._ticker(user.global_position, 9.0, 0.6, func(_n: Node3D, _e: float) -> void:
		if not is_instance_valid(user):
			return
		var near = BA._foes(user, user.global_position + Vector3.UP * h * 0.5, 3.4 * s)
		if near.is_empty():
			if not bl:
				_fx("BijuKokuoFX").cloud(user.global_position + Vector3.UP * h * 0.8, s * 0.3, 0.8, 0.6)
			return
		if bl and BA._xo("kokuo", "joki_no_yoroi_burst"):
			# saldıranın değdiği yerden dışa kaynar jet (model r 10 m)
			var fp: Vector3 = near[0].global_position + Vector3.UP * h * 0.3
			BA._xx("kokuo", "joki_no_yoroi_burst", fp, BA._flat(fp - user.global_position), s, 3.0 * s / (10.0 * BA._xk("kokuo", s)))
		else:
			_fx("BijuKokuoFX").ring(user.global_position + Vector3.UP * h * 0.5, 4.0 * s, 0.4)
		BA._hit(user, user.global_position + Vector3.UP * h * 0.5, 3.6 * s, {"dmg": c["dmg"] * 0.15, "element": "futton", "knock": 16.0, "kind": "heavy", "no_blood": true})
		Sfx.play("th_steam", user.global_position, 1.1))


## Fungōkyaku (Han'ın buharla itilen tekmesi): buhar püskürtüp ileri atılır, tek tekmeyle hedefi uzağa uçurur
static func _fungokyaku(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 20.0 * s)
	var to: Vector3 = BA._gp(tgt.global_position if tgt else c["aim"])
	var d = BA._flat(to - user.global_position)
	var bl: bool = BA._xo("kokuo", "fungokyaku_thrust")
	if bl:
		# arka toynakların altından geriye-aşağı fışkıran iki buhar patlaması (Blender)
		BA._xx("kokuo", "fungokyaku_thrust", BA._gp(user.global_position), d, s, 1.0)
	else:
		_fx("BijuKokuoFX").cloud(user.global_position + Vector3.UP * s - d * s, s * 0.6, 2.0, 0.8)
	BA._move(user, to - d * 1.4 * s, 0.3, 1.0, func(_k: float, p: Vector3) -> void:
		if not bl and randf() < 0.5:
			_fx("BijuKokuoFX").cloud(p + Vector3.UP * s, s * 0.3, 1.0, 0.5)
	, func(p: Vector3) -> void:
		if bl and BA._xo("kokuo", "fungokyaku_impact"):
			# iki toynak izi parlaması + savurma yönünde koni buhar patlaması (Blender)
			BA._xx("kokuo", "fungokyaku_impact", BA._gp(p), d, s, 1.0)
		else:
			_fx("BijuKokuoFX").flash(p + d * 1.4 * s + Vector3.UP * s, 2.5 * s)
		BA._hit(user, p + d * 1.6 * s + Vector3.UP * s, 3.0 * s, {"dmg": c["dmg"] * 1.0, "element": "futton", "knock": 40.0, "launch": 9.0, "kind": "heavy", "dir": d, "hitstop": 0.12})
		Sfx.play("hit_heavy", p, 0.7)
		BA._shake(0.45))


## Futton: Jōki Hō (Kokuō'nun basınçlı buhar topu): ağızda sıkışan buhar tek bir haşlayan sütun olarak fırlar
static func _joki_ho(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	var dir = (c["aim"] - from).normalized()
	var vis = Node3D.new()
	var st = {"r": 0.0}
	Sfx.play("th_steam", from, 0.6)
	var bl: bool = BA._xo("kokuo", "joki_ho_ball")
	var pr = BA._shot(user, from + dir * 1.5 * s, dir * 55.0, 1.0 * s, {"dmg": c["dmg"] * 0.8, "element": "futton", "knock": 22.0, "launch": 4.0, "kind": "heavy"}, vis, func(pos: Vector3, _t: Node3D) -> void:
		if bl and BA._xo("kokuo", "joki_ho_burst"):
			# basınçlı top patlar: yarım küre kaynar yumrular, haşlayan alçak bulut (model r 14 m)
			BA._xx("kokuo", "joki_ho_burst", BA._gp(pos), dir, s, 4.0 * s / (14.0 * BA._xk("kokuo", s)))
		else:
			_fx("BijuKokuoFX").cloud(pos, s, 4.0 * s, 2.0)
		BA._hit(user, pos, 4.0 * s, {"dmg": c["dmg"] * 0.3, "element": "futton", "knock": 10.0, "kind": "light", "no_blood": true}))
	if bl:
		# sıkıştırılmış buhar topu: içe dönen yumrular + nabız atan basınç halkaları (Blender; model r 5 m)
		BA._xx("kokuo", "joki_ho_ball", vis.global_position if vis.is_inside_tree() else from, dir, s, 1.0 * s / (5.0 * BA._xk("kokuo", s)), vis, true)
		return
	pr.on_tick = func(p: Projectile, dt: float) -> void:
		st["r"] += dt
		if st["r"] > 0.04:
			st["r"] = 0.0
			_fx("BijuKokuoFX").cloud(p.global_position, s * 0.5, 1.2 * s, 0.5)


# ================================================================== SAIKEN — sümük, asit, baloncuk
## Hiruma (kanon adı; Leech Gap): sülük gibi sümük iplikleri hedefe yapışır, chakrasını ve canını emer
static func _hiruma(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 30.0 * s)
	if tgt == null:
		_fx("BijuSaikenFX").splash(c["aim"], s)
		return
	var mat: Material = BA._glass(BA.SLIME, 0.75, 0.2)
	if BA._xo("saiken", "hiruma"):
		# Saiken'in kendi sülük ipleri (Blender; model hedef 50 m önde): ip görüntüsü efektten, tutuş eski erişimle
		var o: Vector3 = BA._gp(user.global_position)
		var dist: float = maxf(1.0, (tgt.global_position - o).length())
		BA._xx("saiken", "hiruma", o, BA._flat(tgt.global_position - o), c["s"], dist / (50.0 * BA._xk("saiken", c["s"])))
		var inv := StandardMaterial3D.new()
		inv.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		inv.albedo_color = Color(1, 1, 1, 0)
		mat = inv
	BA._reach(user, func() -> Vector3: return c["from"] if not is_instance_valid(user) else user.global_position + Vector3.UP * BA._body_h(user, c) * 0.6, tgt, Vector3.ZERO, 0.35 * s, mat, func(_tip: Vector3) -> void:
		BA._bind(tgt, 2.5)
		BA._ticker(tgt.global_position, 2.5, 0.25, func(_n: Node3D, _e: float) -> void:
			if not is_instance_valid(tgt) or not is_instance_valid(user):
				return
			_fx("BijuSaikenFX").fizz(tgt.global_position + Vector3.UP, BA.SLIME)
			BA._hit(user, tgt.global_position + Vector3.UP, 1.2, {"dmg": c["dmg"] * 0.06, "element": "suiton", "knock": 0.0, "kind": "light", "chakra_drain": 6.0, "no_blood": true})
			_heal(user, c["dmg"] * 0.04))
	, func(_g) -> void: pass)


## Chirōkyū (kanon adı; Sansan — asit saçma): ağızdan yoğun asit gazı koni hâlinde fışkırır; ağacı anında çürütür, zırhı eritir
static func _chirokyu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o: Vector3 = c["from"]
	var d = _dir(user, c)
	Sfx.play("th_steam", o, 0.5)
	var hitlist: Array = [user]
	var bl: bool = BA._xo("saiken", "chirokyu")
	if bl:
		# ağızdan pembe asit gazı konisi + yerde kabaran bulut (Blender)
		BA._xx("saiken", "chirokyu", BA._gp(user.global_position), d, s)
	for i in 7:
		BA._later(0.05 * i, user, func():
			var q = o + d * (3.0 + i * 2.4) * s
			if not bl:
				_fx("BijuSaikenFX").acid_mist(q, (1.5 + i * 0.5) * s, s * 0.5, 1.6)
			for f in BA._foes(user, q, (1.6 + i * 0.5) * s):
				if f in hitlist:
					continue
				hitlist.append(f)
				BA._corrode(f, 5.0, c["dmg"] * 0.06, BA.ACID))


## Suiton: Mizuame Nabara (kanon adı): ağızdan koyu şeker şurubu akar, yere yayılır; basan saplanır, tek tek kopar
static func _mizuame_nabara(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var at = BA._center(user, c, 30.0 * s)
	var R = 6.0 * s
	var pool = null
	if BA._xo("saiken", "mizuame_nabara"):
		# şurup tarlası (Blender; model 20-68 m önde ±46° yelpaze): alan yelpazenin ortasına oturur
		var kk: float = BA._xk("saiken", s)
		var dd: Vector3 = BA._fwd(user)
		at = BA._gp(user.global_position + dd * 44.0 * kk)
		R = 26.0 * kk
		BA._xx("saiken", "mizuame_nabara", BA._gp(user.global_position), dd, s)
	else:
		pool = BA._mi(BA._draped_pool(at, R, 0.12 * s), BA._glass(Color(0.95, 0.78, 0.35), 0.8, 0.15))
		BA._scene().add_child(pool)
		_fx("BijuSaikenFX").splash(at, s)
	BA._ticker(at, 7.0, 0.3, func(_n: Node3D, _e: float) -> void:
		for f in BA._foes(user, at + Vector3.UP * 0.5, R):
			_status(f, "bind", 0.45)   # şurupta yapışık kalır
	)
	if pool != null:
		BA._fade_free(pool, 7.0, false)


## Shabondama no Ninjutsu (kanon, Utakata): hedefi içine alan dev sabun köpüğü; yukarı süzülür, sonra patlayıp düşürür
static func _shabondama(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 32.0 * s)
	if tgt == null or BA._is_giant(tgt):
		_fx("BijuSaikenFX").bubble(c["aim"], s)
		return
	var b = BA._mi(BA._sph(0.5, 22, 11), BA._glass(Color(0.85, 0.95, 1.0), 0.28, 0.25))
	BA._scene().add_child(b)
	var hh = float(tgt.get("height")) if tgt.get("height") != null else 1.8
	b.scale = Vector3.ONE * hh * 1.5
	if BA._xo("saiken", "shabondama_trap"):
		# ağızda şişen köpük, hedefi içine alıp yükselen dev köpük (Blender); hedef köpüğün merkezine kilitli kalır
		b.visible = false
		BA._xx("saiken", "shabondama_blow", c["from"], BA._flat(tgt.global_position - user.global_position), s, 0.5)
		var kk: float = BA._xk("saiken", s)
		BA._xx("saiken", "shabondama_trap", BA._gp(tgt.global_position), BA._flat(tgt.global_position - user.global_position), s, hh * 0.75 / (6.5 * kk), null, false, 1.1)
	b.global_position = tgt.global_position + Vector3.UP * hh * 0.5
	BA._bind(tgt, 3.0)
	Combat.popup_text(tgt.global_position + Vector3.UP * (hh + 1.0), "KÖPÜĞE HAPSOLDU!", Color(0.8, 0.95, 1.0))
	var base: Vector3 = tgt.global_position
	BA._ticker(base, 3.0, 0.05, func(_n: Node3D, el: float) -> void:
		if not is_instance_valid(tgt) or not is_instance_valid(b):
			return
		var up = base + Vector3.UP * minf(el, 2.4) * 2.2
		tgt.global_position = up
		if tgt is CharacterBody3D:
			tgt.velocity = Vector3.ZERO
		b.global_position = up + Vector3.UP * hh * 0.5)
	BA._later(3.0, user, func():
		if is_instance_valid(b):
			_fx("BijuSaikenFX").acid_pop(b.global_position, s)
			b.queue_free()
		if is_instance_valid(tgt):
			BA._hit(user, tgt.global_position + Vector3.UP, 1.5, {"dmg": c["dmg"] * 0.7, "element": "suiton", "knock": 2.0, "launch": -8.0, "kind": "heavy", "hard_down": true, "sure": true}))


## Suiton: Hōmatsu no Jutsu (kanon, Fū / Utakata): ağızdan yüzlerce küçük köpük; görüşü kapatır (körlük), içinden geçen yavaşlar
static func _homatsu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o: Vector3 = c["from"]
	var d = _dir(user, c)
	if BA._xo("saiken", "homatsu"):
		# ağızdan ve kuyruk uçlarından yüzlerce köpük (Blender; model bulut r 60 m)
		BA._xx("saiken", "homatsu", BA._gp(user.global_position), d, s, 0.8)
	for i in (0 if BA._xo("saiken", "homatsu") else 24):
		BA._later(0.03 * i, user, func():
			_fx("BijuSaikenFX").bubble(o + d * randf_range(3.0, 16.0) * s + Vector3(randf_range(-3, 3), randf_range(-1, 2), randf_range(-3, 3)) * s, s * 0.7))
	BA._later(0.5, user, func():
		for f in BA._foes(user, o + d * 9.0 * s, 8.0 * s):
			BA._blind(f, 3.0, Color(0.85, 0.95, 1.0, 0.6))
			_status(f, "slow", 3.0))


# ================================================================== CHŌMEI — böcek, pul, kanat
## Mushikui (kanon adı; Bug Bite): çenelerle hızla atılıp ısırır; yara kanar (zamanla can kaybı)
static func _mushikui(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 22.0 * s)
	var to: Vector3 = BA._gp(tgt.global_position if tgt else c["aim"])
	var d = BA._flat(to - user.global_position)
	BA._move(user, to - d * 1.6 * s, 0.25, 1.5 * s, Callable(), func(p: Vector3) -> void:
		var q = p + d * 1.6 * s + Vector3.UP * s
		if BA._xo("chomei", "mushikui"):
			# iki dev chakra çenesi kapanır (Blender; ısırık noktası ağzın 7 m önü)
			BA._xx("chomei", "mushikui", c["from"] if not is_instance_valid(user) else BA._live_from(user, c, s), d, s)
		else:
			_fx("BijuChomeiFX").bite(q)
		for f in BA._hit(user, q, 2.6 * s, {"dmg": c["dmg"] * 0.9, "element": "", "knock": 6.0, "kind": "heavy", "dir": d, "hitstop": 0.1}):
			BA._corrode(f, 4.0, c["dmg"] * 0.05, Color(0.75, 0.1, 0.1), "KANIYOR!")
		Sfx.play("hit_heavy", q, 1.2))


## Gekitō Yōkaku (Storm 3 adı; kanon boynuz hücumu): başındaki boynuz parlar, düz bir çizgide delip geçer
static func _gekito_yokaku(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _dir(user, c)
	var to = BA._gp(user.global_position + d * 22.0 * s)
	var hitlist: Array = [user]
	var bl: bool = BA._xo("chomei", "gekito_pierce")
	if bl:
		# boynuz yüksekliğinde düz delici hücum izi (Blender; model 96 m)
		BA._xx("chomei", "gekito_pierce", BA._gp(user.global_position), d, s, 22.0 * s / (96.0 * BA._xk("chomei", s)))
	else:
		_fx("BijuChomeiFX").blind_flash(user.global_position + Vector3.UP * 2.0 * s + d * s, s * 0.5)
	BA._move(user, to, 0.45, 0.8, func(_k: float, p: Vector3) -> void:
		if not bl:
			_fx("BijuChomeiFX").wing_gust(p + Vector3.UP * s, s * 0.6, -d)
		for f in BA._hit(user, p + d * 1.5 * s + Vector3.UP * s, 2.4 * s, {"dmg": c["dmg"] * 0.9, "element": "fuuton", "knock": 18.0, "launch": 6.0, "kind": "heavy", "dir": d}, hitlist):
			hitlist.append(f)
	, func(p: Vector3) -> void:
		if not bl:
			_fx("BijuChomeiFX").landing(p, s))
	Sfx.play("whoosh", user.global_position, 1.2)


## Kokūn (kanon adı; Cocoon): ipek kozaya kapanır — içindeyken vurulamaz (kalkan), çıkınca yaraları kapanmış
static func _kokun(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var h = BA._body_h(user, c)
	var mb = MB.new()
	for k in 7:   # ipek sargı katmanları
		mb.add("sphere", Vector3(0, h * (0.2 + k * 0.1), 0), Vector3(h * 0.62 - absf(k - 3) * h * 0.05, h * 0.16, h * 0.62 - absf(k - 3) * h * 0.05), Color(0.94, 0.92, 0.8).darkened(0.03 * (k % 2)), Vector3(0, k * 25.0, (k % 2) * 6.0), 14)
	var m = MeshInstance3D.new()
	m.mesh = mb.build(LazyFx.g("Props").toon())
	user.add_child(m)
	if BA._xo("chomei", "kokun"):
		# yerden ipek bantlar, kabak biçimli koza örülür (Blender)
		m.visible = false
		BA._xx("chomei", "kokun", BA._gp(user.global_position), BA._fwd(user), s, 1.0, user, false, 3.2 / 2.9)
	m.scale = Vector3(1, 0.05, 1)
	var tw = m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE, 0.3)
	BA._bind(user, 2.6)
	if user is Player and user.combat:
		user.combat.invuln = maxf(float(user.combat.invuln), 2.6)
	else:
		user.set_meta("kokun_until", Game.now() + 2.6)
	BA._later(2.6, user, func():
		_heal(user, float(user.max_hp) * 0.18)
		_fx("BijuChomeiFX").scale_spray(user.global_position + Vector3.UP * h * 0.6, Vector3.UP, s)
		if user.get("statuses") is Dictionary:
			for k2 in ["burn", "bind", "slow", "stun", "wet", "mud"]:
				(user.statuses as Dictionary).erase(k2)   # kozadan çıkan beden temizlenmiş
		if is_instance_valid(m):
			m.queue_free())


## Chakura Kyūshū (kanon: Chōmei / Fū'nun chakra emme teknikleri): çevredeki düşmanların chakrası ışık zerreleri olarak akar
static func _chakra_kyushu(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var h = BA._body_h(user, c)
	var R = 12.0 * s
	Sfx.play("chakra", user.global_position, 0.8)
	var bl: bool = BA._xo("chomei", "chakra_kyushu")
	if bl:
		# çevreden göğse sarmal akan ışık zerreleri (Blender; model r 80 m)
		var rg = user.get("rig")
		var par: Node3D = rg.chest if rg != null and is_instance_valid(rg) and rg.get("chest") != null else user
		BA._xx("chomei", "chakra_kyushu", par.global_position, BA._fwd(user), s, R / (80.0 * BA._xk("chomei", s)), par)
	BA._ticker(user.global_position, 3.0, 0.2, func(_n: Node3D, _e: float) -> void:
		if not is_instance_valid(user):
			return
		for f in BA._foes(user, user.global_position, R):
			if not bl:
				var mote = _ball(0.12 * s, BA.SCALE.lightened(0.3), 6)
				BA._scene().add_child(mote)
				mote.global_position = f.global_position + Vector3.UP
				var tw = mote.create_tween()
				tw.tween_property(mote, "global_position", user.global_position + Vector3.UP * h * 0.6, 0.35).set_ease(Tween.EASE_IN)
				tw.tween_callback(mote.queue_free)
			BA._hit(user, f.global_position + Vector3.UP, 0.8, {"dmg": c["dmg"] * 0.02, "knock": 0.0, "kind": "light", "chakra_drain": 5.0, "no_blood": true})
			if user.get("chakra") != null and user.get("max_chakra") != null:
				user.chakra = minf(float(user.max_chakra), float(user.chakra) + 3.0))


## Fūton: Hane Arashi (Fū rüzgâr doğalı + Chōmei kanatları): altı kanat bir kez çırpılır, önündeki her şey savrulur
static func _hane_arashi(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _dir(user, c)
	var o = user.global_position
	Sfx.play("wind", o, 0.5)
	var hitlist: Array = [user]
	var bl: bool = BA._xo("chomei", "hane_arashi")
	if bl:
		# tek dev çırpış: öne akan rüzgâr çizgileri, savrulan toprak ve yaprak (Blender; model 190 m)
		BA._xx("chomei", "hane_arashi", BA._gp(o), d, s, 21.0 * s / (190.0 * BA._xk("chomei", s)))
	for i in 8:
		BA._later(0.04 * i, user, func():
			var q = o + d * (3.0 + i * 2.5) * s + Vector3.UP * s
			if not bl:
				_fx("BijuChomeiFX").wing_gust(q, s * (0.8 + i * 0.1), d)
			for f in BA._hit(user, q, (2.0 + i * 0.35) * s, {"dmg": c["dmg"] * 0.15, "element": "fuuton", "knock": 30.0, "launch": 5.0, "dir": d, "kind": "heavy", "no_blood": true}, hitlist):
				hitlist.append(f))
	BA._shake(0.3)


# ================================================================== GYŪKI — mürekkep, dokunaç, boynuz
## Fūinjutsu: Manjigatame (kanon, Killer B): mürekkep klonları hedefe sarılır, üç saniyede beden mürekkeple boyanır — mühürlenir
static func _manjigatame(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 30.0 * s)
	if tgt == null:
		_fx("BijuGyukiFX").ink_cloud(c["aim"], s)
		return
	_fx("BijuGyukiFX").ink_spray(c["from"], BA._flat(tgt.global_position - user.global_position), s)
	var big = BA._is_giant(tgt)
	BA._bind(tgt, 1.5 if big else 3.0)
	var hh = float(tgt.get("height")) if tgt.get("height") != null else 1.8
	var bl: bool = BA._xo("gyuki", "manjigatame_seal")
	if bl:
		# hedefi helezonla saran üç kat mürekkep fūin yazısı + yerde mühür dairesi (Blender; 2 m'lik ninjaya göre)
		BA._xx("gyuki", "manjigatame_seal", tgt.global_position, BA._flat(tgt.global_position - user.global_position), s, (hh / 2.0) / BA._xk("gyuki", s), tgt)
	for k in (0 if bl else 3):
		var m = BA._mi(BA._sph(0.5, 12, 6), _fx("BijuGyukiFX").ink_mat())
		tgt.add_child(m)
		m.position = Vector3(cos(k * TAU / 3.0) * 0.5, hh * (0.3 + 0.25 * k), sin(k * TAU / 3.0) * 0.5)
		m.scale = Vector3(0.1, 0.1, 0.1)
		var tw = m.create_tween()
		tw.tween_property(m, "scale", Vector3(hh * 0.6, hh * 0.35, hh * 0.6), 0.9 + k * 0.5)
		BA._fade_free(m, 3.2, false)
	Combat.popup_text(tgt.global_position + Vector3.UP * (hh + 1.0), "MÜHÜRLENİYOR!", Color(0.6, 0.6, 0.7))
	BA._later(3.0, user, func():
		if is_instance_valid(tgt) and not tgt.is_dead():
			BA._hit(user, tgt.global_position + Vector3.UP, 1.5, {"dmg": c["dmg"] * 0.8, "knock": 0.0, "kind": "heavy", "chakra_drain": 40.0, "sure": true, "no_blood": true})
			_status(tgt, "sealed", 2.0 if big else 6.0)   # mühür: teknik yapamaz (oyunun "sealed" durumu)
			_fx("BijuGyukiFX").ink_splash(tgt.global_position, s, Vector3.UP))


## Bijū Hachimaki (kanon adı: Tailed Beast Eight Twists): sekiz kuyruk hedefi sarıp düğümler, sıkıştırıp ezer
static func _hachimaki(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 26.0 * s)
	if tgt == null:
		return
	var mat = BA._toon(BA.TENTACLE)
	for k in 4:
		BA._later(0.08 * k, user, func():
			var off = Vector3(cos(k * TAU / 4.0), 0, sin(k * TAU / 4.0)) * 1.4 * s
			BA._reach(user, func() -> Vector3: return user.global_position + Vector3.UP * BA._body_h(user, c) * 0.4 - BA._fwd(user) * s, tgt, tgt.global_position + off, 0.4 * s, mat, func(_tip: Vector3) -> void:
				_fx("BijuGyukiFX").grab_hit(tgt.global_position + Vector3.UP, s * 0.6)
			, func(_g) -> void: pass))
	BA._bind(tgt, 2.2)
	var bl: bool = BA._xo("gyuki", "hachimaki_crush")
	if bl:
		# sarılan hedefin çevresinde üç kez çöküp kapanan sıkma halkaları (Blender; model 12 m)
		BA._xx("gyuki", "hachimaki_crush", tgt.global_position + Vector3.UP * s, BA._flat(tgt.global_position - user.global_position), s, 2.5 * s / (12.0 * BA._xk("gyuki", s)), null, false, 0.6)
	BA._later(1.8, user, func():
		if is_instance_valid(tgt):
			if not bl:
				_fx("BijuGyukiFX").slam(BA._gp(tgt.global_position), s)
			BA._hit(user, tgt.global_position + Vector3.UP, 2.5 * s, {"dmg": c["dmg"] * 1.3, "knock": 6.0, "kind": "heavy", "sure": true, "hitstop": 0.12})
			BA._shake(0.4))


## Sumi Bunshin no Jutsu (kanon, Killer B): mürekkepten üç klon hedefe koşup vurur, değince mürekkep olup dağılır
static func _sumi_bunshin(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var tgt = BA._pick(user, c, 30.0 * s)
	var bl: bool = BA._xo("gyuki", "sumi_bunshin")
	if bl:
		# ağızdan üç mürekkep topu yay çizip düşer, kaba mürekkep klonlarına dönüşüp koşar (Blender)
		var gl: Vector3 = tgt.global_position if tgt else c["aim"]
		BA._xx("gyuki", "sumi_bunshin", c["from"], BA._flat(gl - user.global_position), s, 1.0)
	for i in 3:
		var m = BA._mi(BA._sph(0.5, 12, 6), _fx("BijuGyukiFX").ink_mat())
		BA._scene().add_child(m)
		m.scale = Vector3(0.7, 1.9, 0.6) * s
		m.visible = not bl
		m.global_position = BA._gp(user.global_position + BA._fwd(user).rotated(Vector3.UP, (i - 1) * 0.8) * 2.0 * s) + Vector3.UP * s
		if not bl:
			_fx("BijuGyukiFX").ink_cloud(m.global_position, s * 0.5, 0.6)
		var st = {"t": 0.0}
		var tm = Timer.new()
		tm.wait_time = 0.04
		tm.autostart = true
		m.add_child(tm)
		tm.timeout.connect(func():
			st["t"] += 0.04
			var goal: Vector3 = tgt.global_position if is_instance_valid(tgt) and not tgt.is_dead() else c["aim"]
			var to: Vector3 = BA._flat(goal - m.global_position)
			m.global_position += to * 0.04 * 16.0 * s
			m.global_position.y = Game.ground_height(m.global_position.x, m.global_position.z) + s * (1.0 + absf(sin(st["t"] * 12.0)) * 0.15)
			if m.global_position.distance_to(goal + Vector3.UP * s) < 1.8 * s or st["t"] > 3.5:
				if not bl:
					_fx("BijuGyukiFX").ink_splash(m.global_position, s * 0.7, to)
				for f in BA._hit(user, m.global_position, 2.2 * s, {"dmg": c["dmg"] * 0.35, "knock": 12.0, "kind": "heavy", "dir": to}):
					BA._blind(f, 1.2, Color(0.05, 0.05, 0.08, 0.7))
				m.queue_free())


## Tsuno Tsuki (Gyūki'nin boğa boynuzları): başını eğip boynuzlarla toslar; önündekini havaya fırlatır
static func _tsuno_tsuki(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _dir(user, c)
	var to = BA._gp(user.global_position + d * 10.0 * s)
	var hitlist: Array = [user]
	BA._move(user, to, 0.3, 0.6, func(_k: float, p: Vector3) -> void:
		for f in BA._hit(user, p + d * 2.0 * s + Vector3.UP * s, 2.8 * s, {"dmg": c["dmg"] * 1.0, "knock": 22.0, "launch": 14.0, "kind": "heavy", "dir": d, "hitstop": 0.1}, hitlist):
			hitlist.append(f)
	, func(p: Vector3) -> void:
		if BA._xo("gyuki", "tsuno_impact"):
			# boynuz uçlarından raiton zikzakları + şok halkası (Blender), başın tepesinde
			var rg = user.get("rig")
			var hp: Vector3 = rg.head.global_position if rg != null and is_instance_valid(rg) and rg.get("head") != null else p + Vector3.UP * 3.0 * s
			BA._xx("gyuki", "tsuno_impact", hp, d, s, 1.0)
		else:
			_fx("BijuGyukiFX").slam(p + d * 2.0 * s, s * 0.7)
		BA._shake(0.4))
	Sfx.play("whoosh", user.global_position, 0.6)


## Hachibi Kaiten (Gyūki'nin sekiz kuyrukla dönüşü): kuyruklar açılıp çevresinde bir tur döner; yakındaki herkes savrulur
static func _hachibi_kaiten(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var o = BA._gp(user.global_position)
	var hitlist: Array = [user]
	var bl: bool = BA._xo("gyuki", "kaiten_wake")
	if bl:
		# dönüşte sekiz kol ucundan savrulan mürekkep izleri + yerde helezon halka (Blender; model r 44 m)
		BA._xx("gyuki", "kaiten_wake", o, BA._fwd(user), s, 5.5 * s / (44.0 * BA._xk("gyuki", s)))
	for i in 8:
		BA._later(0.05 * i, user, func():
			var a = i * TAU / 8.0
			var q = o + Vector3(cos(a), 0, sin(a)) * 5.5 * s + Vector3.UP * s
			if not bl:
				_fx("BijuGyukiFX").ink_splash(q, s * 0.5, Vector3(cos(a), 0, sin(a)))
			for f in BA._hit(user, q, 2.6 * s, {"dmg": c["dmg"] * 0.35, "knock": 24.0, "launch": 6.0, "kind": "heavy", "dir": Vector3(cos(a), 0, sin(a))}, hitlist):
				hitlist.append(f))
	Sfx.play("swing_heavy", o, 0.5)
	BA._shake(0.35)


# ================================================================== KURAMA — chakra, pençe, his
## Kokuhō (kanon adı; Tailed Beast Heavy Cannon / Fake Fox Blast): ağızdan art arda üç hızlı sıkıştırılmış chakra mermisi
static func _kokuho(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"]
	for i in 3:
		BA._later(0.18 * i, user, func():
			var dir = (c["aim"] - from).normalized()
			var bk: bool = BA._kb(user, "kokuho_bullet")
			var vis: Node3D
			if bk:
				vis = Node3D.new()
				if BA._xo("kurama", "kokuho_muzzle"):
					BA._xx("kurama", "kokuho_muzzle", from, dir, s, 1.0)
			else:
				vis = _ball(0.5 * s, BA.FOX, 14)
				vis.material_override = BA._glass(BA.FOX, 0.9, 1.2)
			BA._shot(user, from + dir * s, dir * 85.0, 0.6 * s, {"dmg": c["dmg"] * 0.45, "knock": 20.0, "launch": 3.0, "kind": "heavy", "hitstop": 0.06}, vis, func(pos: Vector3, _t: Node3D) -> void:
				if bk and BA._xo("kurama", "kokuho_impact"):
					BA._xx("kurama", "kokuho_impact", pos, dir, s, 3.0 * s / (12.0 * BA._xk("kurama", s)))
				else:
					_fx("BijuKuramaFX").grab_flash(pos, BA.FOX, s * 0.8)
				Sfx.play("boom", pos, 1.1))
			if bk:
				# sıkıştırılmış iğne-yumurta mermi + dönen burgu şeritler (Blender; model 6 m)
				BA._xx("kurama", "kokuho_bullet", vis.global_position if vis.is_inside_tree() else from, dir, s, 1.2 * s / (6.0 * BA._xk("kurama", s)), vis, true)
			Sfx.play("chakra", from, 1.2))


## Kyūbi no Tatsumaki (kanon: Nine-Tails Twister): dokuz kuyruk hızla döner, hedefin yerinde chakra hortumu doğar; çeker, savurur
static func _kyubi_tatsumaki(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var at = BA._center(user, c, 40.0 * s)
	var R = 6.0 * s
	Sfx.play("wind", at, 0.4)
	var bk: bool = BA._kb(user, "kyubi_tatsumaki")
	if bk:
		# hedefte yükselen burgulu chakra hortumu: toprağı içe çeker, sonra savurur (Blender; model taban r 10 m)
		BA._xx("kurama", "kyubi_tatsumaki", at, BA._flat(at - user.global_position), s, R / (10.0 * BA._xk("kurama", s)), null, false, 70.0 / 30.0 / 3.2)
	BA._ticker(at, 3.0, 0.12, func(_n: Node3D, el: float) -> void:
		var a = el * 9.0
		for k in (0 if bk else 3):
			var q = at + Vector3(cos(a + k * TAU / 3.0), 0, sin(a + k * TAU / 3.0)) * R * 0.6 + Vector3.UP * fmod(el * 4.0, 8.0) * s
			_fx("BijuKuramaFX").roar_wave(q, BA.FOX, s * 1.0, Vector3(-sin(a + k * TAU / 3.0), 0.3, cos(a + k * TAU / 3.0)))
		for f in BA._foes(user, at + Vector3.UP * s, R + 3.0):
			if f is CharacterBody3D and not BA._is_giant(f):
				f.velocity += BA._flat(at - f.global_position) * 3.0 + Vector3.UP * 1.5
		BA._hit(user, at + Vector3.UP * 2.0 * s, R, {"dmg": c["dmg"] * 0.06, "knock": 0.0, "kind": "light", "no_blood": true}))
	BA._later(3.0, user, func():
		BA._hit(user, at + Vector3.UP * 2.0 * s, R + 1.0, {"dmg": c["dmg"] * 0.8, "knock": 30.0, "launch": 12.0, "kind": "heavy"})
		if not bk:
			_fx("BijuKuramaFX").slam(at, BA.FOX, s, R))


## Fu no Kanjō Kanchi (kanon: Negative Emotions Sensing): Kurama düşmanlık ve öldürme niyetini sezer — saklanan düşmanlar
## açığa çıkar, gizlenme / Lay Low bozulur, sezilenlerin başında 10 sn kızıl işaret durur
static func _fu_kanchi(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var R = 80.0
	if BA._kb(user, "fu_kanchi"):
		# kötü niyet sezisi: yerde dışa yayılan ince titrek kızıl dalgalar (Blender; model r 150 m)
		BA._xx("kurama", "fu_kanchi", BA._gp(user.global_position), BA._fwd(user), s, R / (150.0 * BA._xk("kurama", s)))
	else:
		_fx("BijuKuramaFX").roar_wave(user.global_position + Vector3.UP * s, BA.FOX.darkened(0.3), s * 2.0, Vector3.UP)
	var n = 0
	for f in BA._tree().get_nodes_in_group("fighters"):
		if not Combat.hostile(user, f) or f.is_dead() or (f as Node3D).global_position.distance_to(user.global_position) > R:
			continue
		n += 1
		f.set_meta("kanchi_mark", Game.now() + 10.0)
		if f is Player:
			f.lay_low = false
			Hud.msg("Kurama'nın sezisi seni buldu: gizlenmen bozuldu!", Color(1, 0.5, 0.3), 2.5)
		if f.has_method("remove_meta") and f.has_meta("invisible"):
			f.remove_meta("invisible")
		var mk = _ball(0.35, Color(1.0, 0.25, 0.1), 8)
		mk.material_override = BA._glass(Color(1.0, 0.3, 0.1), 0.9, 1.5)
		f.add_child(mk)
		mk.position = Vector3.UP * (float(f.get("height")) + 0.7 if f.get("height") != null else 2.5)
		BA._fade_free(mk, 10.0, false)
	_pop(user, "%d DÜŞMANLIK SEZİLDİ" % n, BA.FOX)


## Kyūbi Sōga (Kurama'nın pençeleri): iki pençe art arda biçer, ikincisi yere çakılır
static func _kyubi_soga(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var d = _dir(user, c)
	for k in 2:
		BA._later(0.15 * k, user, func():
			var p = user.global_position + d * 3.0 * s + Vector3.UP * (1.4 - k * 0.8) * s
			var bk: bool = BA._kb(user, "kyubi_soga_slash")
			if bk:
				# pençe savurması: dört paralel alev şeridi yay çizer (Blender; model 50 m); ikincisi yere çatlak
				BA._xx("kurama", "kyubi_soga_slash", BA._gp(user.global_position), d.rotated(Vector3.UP, 0.25 - k * 0.5), s, 8.0 * s / (50.0 * BA._xk("kurama", s)))
				if k == 1 and BA._xo("kurama", "kyubi_soga_crack"):
					BA._xx("kurama", "kyubi_soga_crack", BA._gp(user.global_position), d, s, 10.0 * s / (60.0 * BA._xk("kurama", s)))
			else:
				_fx("BijuKuramaFX").claw_marks(p, d.rotated(Vector3.UP, 0.5 - k), s * 1.3, BA.FOX)
			BA._hit(user, p, 3.6 * s, {"dmg": c["dmg"] * (0.5 if k == 0 else 0.8), "knock": 10.0 + k * 14.0, "launch": 4.0 if k == 0 else -6.0, "kind": "heavy", "dir": d, "hard_down": k == 1, "hitstop": 0.08})
			if k == 1 and not bk:
				_fx("BijuKuramaFX").slam(BA._gp(p), BA.FOX, s * 0.6, 4.0 * s)
			Sfx.play("swing_heavy", p, 0.8))


## Bijū Rasenshuriken (kanon, Kurama modu Naruto): kuyruklu canavar chakrasıyla dev Rasenshuriken — atılır, hedefte rüzgâr bıçaklı kubbe
static func _biju_rasenshuriken(user: Node3D, c: Dictionary) -> void:
	var s: float = c["s"]
	var from: Vector3 = c["from"] + Vector3.UP * s
	var dir = (c["aim"] - from).normalized()
	var root = Node3D.new()
	var bk: bool = BA._xo("kurama", "biju_rasenshuriken")   # Kurama'nın tekniği: pelerin seviyesinde de kendi Blender efekti (eski halka yok)
	var ring: Node3D = null
	if not bk:
		var core = _ball(0.6 * s, BA.FOX.lightened(0.4), 16)
		core.material_override = BA._glass(BA.FOX.lightened(0.3), 0.95, 2.0)
		root.add_child(core)
		ring = _fx("BijuKuramaFX").rasen_ring(2.6 * s, BA.FOX)
		root.add_child(ring)
	Sfx.play("wind", from, 1.2)
	var pr = BA._shot(user, from + dir * 2.0 * s, dir * 90.0, 1.6 * s, {"dmg": c["dmg"] * 0.5, "element": "fuuton", "knock": 8.0, "kind": "heavy"}, root, func(pos: Vector3, _t: Node3D) -> void:
		if bk and BA._xo("kurama", "biju_rasenshuriken_storm"):
			# hedefte rüzgâr bıçağı fırtınası (Blender; model r 55 m)
			BA._xx("kurama", "biju_rasenshuriken_storm", BA._gp(pos), BA._flat(dir), s, 7.5 * s / (55.0 * BA._xk("kurama", s)))
		BA._ticker(pos, 1.6, 0.1, func(_n: Node3D, _e: float) -> void:
			if not bk:
				_fx("BijuKuramaFX").roar_wave(pos + Vector3(randf_range(-3, 3), randf_range(0, 3), randf_range(-3, 3)) * s, BA.FOX.lightened(0.2), s * 0.5, Vector3(randf_range(-1, 1), 0.2, randf_range(-1, 1)).normalized())
			BA._hit(user, pos, 6.5 * s, {"dmg": c["dmg"] * 0.1, "element": "fuuton", "knock": 0.0, "kind": "light", "chakra_drain": 2.0}))
		BA._later(1.6, user, func():
			if not bk:
				_fx("BijuKuramaFX").slam(BA._gp(pos), BA.FOX, s, 8.0 * s)
			BA._hit(user, pos, 7.5 * s, {"dmg": c["dmg"] * 1.2, "element": "fuuton", "knock": 34.0, "launch": 10.0, "kind": "heavy"})
			BA._shake(0.8)))
	if bk:
		# dev Rasenshuriken: dönen kanatlar + spiral çekirdek (Blender; model R 22 m)
		BA._xx("kurama", "biju_rasenshuriken", root.global_position if root.is_inside_tree() else from, dir, s, 4.5 * s / (22.0 * BA._xk("kurama", s)), root, true)   # anime: Kurama'nın gövdesine yakın dev disk (eskiden 2.6, toplu iğne gibiydi)
	pr.on_tick = func(_p: Projectile, dt: float) -> void:
		if ring != null and is_instance_valid(ring):
			ring.rotate_y(dt * 22.0)
