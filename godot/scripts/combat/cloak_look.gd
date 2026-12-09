extends RefCounted
## Jinchūriki pelerini görünüşü (oyuncu BeastCloak + NPC EnemyJin + zihin dünyası ORTAK): her canavar kanondaki kendi pelerini.
##   Kurama  : kaynayan kızıl-turuncu kabarcık örtü, tilki kulakları, gür tilki kuyrukları; Sürüm 2 kara-kızıl, beyaz göz ve ağız
##   Shukaku : örtü yok — Gaara'nın yarım dönüşümü: sağ kolda lacivert desenli kum zırh + dev pençe, kum kuyruk; Sürüm 2'de kum kulak, iki kol
##   Matatabi: mavi alev örtü (Yugito), kedi kulakları, alev kuyruklar
##   Isobu   : soluk mercan örtü, dikenli başlık, sırtta kabuk dikenleri, dikenli kuyruklar
##   Son Gokū: lav kabuk örtü (Rōshi), kaba taç boynuzlar, maymun kuyrukları
##   Kokuō   : buhar örtü (Han), beş kısa boynuz, yunus kuyrukları
##   Saiken  : süt beyazı sümük örtü (Utakata), iki göz sapı, kalın sümüklü dokunaçlar
##   Chōmei  : zümrüt ışıltı örtü (Fū), antenler, sırtta altı böcek kanadı (çırpar), tek kuyruk
##   Gyūki   : koyu mor-kızıl mürekkep örtü (Bee), kıvrık boğa boynuzları, emicili ahtapot kolları
##   Kurama Bağ Modu (gold): altın alev örtü, altın kuyruklar
## Kuyruk / kanat salınımı gölgelendiricide (cloak_part): kare başı betik işi yok.

const SH_SHROUD := "res://shaders/cloak_shroud.gdshader"
const SH_PART := "res://shaders/cloak_part.gdshader"
const SH_SOLID := "res://shaders/cloak_shroud_solid.gdshader"   # Sürüm 2: derinlik yazan opak örtü
const SH_AVATAR := "res://shaders/cloak_avatar.gdshader"
const SH_HAORI := "res://shaders/cloak_haori.gdshader"   # Bağ Modu ceketi   # tam bağda tam dönüşüm: canavarın chakra avatarı

## canavar -> [stil, baş, kuyruk, renk geçersiz kılma (alfa 0 = chakra rengi)]
const DEF := {
	"kurama": [0, "fox", "fox", Color(0, 0, 0, 0)],
	"shukaku": [8, "sand", "sand", Color(0.8, 0.68, 0.46)],
	"matatabi": [1, "cat", "flame", Color(0.25, 0.55, 1.0)],
	"isobu": [7, "spikes", "spike", Color(0.38, 0.55, 0.72)],
	"son_goku": [3, "crown", "monkey", Color(0.95, 0.45, 0.12)],
	"kokuo": [2, "horns5", "dolphin", Color(0.95, 0.9, 0.82)],
	"saiken": [4, "stalks", "slug", Color(0.78, 0.84, 0.5)],
	"chomei": [5, "antenna", "bug", Color(0.35, 0.85, 0.45)],
	"gyuki": [6, "bull", "tentacle", Color(0.5, 0.08, 0.22)],
	"raiju": [5, "fox", "fox", Color(0.5, 0.8, 1.0)],
	"jubi": [10, "jubi", "gudo", Color(0.95, 0.94, 0.9)],   # yalnız kuyruklu chakra modunda (On Kuyruk'un jinchūriki'si; ref _tmp/ref/jubi_jin)
}


static func _mat(sh: String, sty: int, col: Color, dk: Color, dark: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(sh)
	m.set_shader_parameter("style", sty)
	m.set_shader_parameter("col", col)
	m.set_shader_parameter("dark_col", dk)
	m.set_shader_parameter("dark", dark)
	return m


## Pelerini kur / güncelle. st: sahibin sakladığı durum sözlüğü (aynı canavar + seviye ise dokunmaz).
## gold: Kurama Bağ Modu. Döner: st
static func apply(m: CharacterModel, st: Dictionary, bid: String, lvl: int, gold := false) -> Dictionary:
	if m == null or not is_instance_valid(m) or m.skel == null:
		return st
	var key := "%s/%d/%s" % [bid, lvl, gold]
	if String(st.get("key", "")) == key and _alive(st):
		return st
	clear(st)
	st["key"] = key
	var d: Array = DEF.get(bid, DEF["kurama"])
	# KANON (anime ref'leri _tmp/ref/cloak/refsheet.jpg, 2026-12-07): bütün jinchūriki örtüleri AYNI kızıl-turuncu kaynayan chakra;
	# Sürüm 2'de hepsi kara-kızıl gövde + kızıl kenar + beyaz göz ve dişli ağız. Canavarı ayıran renk değil BİÇİM: kuyruk sayısı / biçimi,
	# kulak-boynuz, Fū'nun belden açılan altı kanadı, Bee'nin boynuzları ve dokunaçları. Yalnız Gaara kum zırhla yarım dönüşür.
	var sty: int = 9 if gold else (8 if bid == "shukaku" else 0)
	var oc: Color = d[3]
	# 2026-12-08 kullanıcı: "hepsini turuncu yapmışsın, kendi renklerine çek, daha güzel görünüyordu" — biçim kanon, renk canavarın
	var col: Color = Color(1.0, 0.8, 0.3) if gold else (Color(1.0, 0.4, 0.1) if bid == "kurama" else oc)
	var v2 := lvl >= 5
	var dk: Color = Color(0.35, 0.02, 0.02) if bid == "kurama" else col.darkened(0.8)
	if bid == "shukaku":
		dk = Color(0.55, 0.45, 0.3)
	var dark := 0.85 if (v2 and not gold and bid != "shukaku") else 0.0
	var nodes: Array = []
	st["nodes"] = nodes
	if gold and bid == "kurama":
		_strip_outfit(m, st)   # Bağ Modu: giysi chakra bedenine döner
		_link_body(m, nodes)
		_particles(m, nodes, 9, col, false)
		return st
	# gövde örtüsü (Shukaku hariç: o kum zırhla yarım dönüşüm)
	if bid != "shukaku":
		var sm := _mat(SH_SOLID if dark > 0.5 else SH_SHROUD, sty, col, dk, dark)
		# ince örtü (2026-12-07 kullanıcı: "balon gibi karakter"; anime ref'inde beden zayıf, örtü tene yapışık ince katman)
		sm.set_shader_parameter("grow", (0.012 + lvl * 0.003) if not v2 else 0.018)
		sm.set_shader_parameter("boil", 0.7 if sty in [0, 9, 4] else 0.4)
		# bedenin ve kıyafetin derili örgülerinin hepsi örtülür (kıyafet örtünün üstünden taşmasın)
		var skinned: Array = []
		for c in m.skel.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).skin != null and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh != null:
				skinned.append(c)
		for src in skinned:
			var cm := MeshInstance3D.new()
			cm.mesh = src.mesh
			m.skel.add_child(cm)
			cm.skin = src.skin
			cm.skeleton = cm.get_path_to(m.skel)
			cm.material_override = sm
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodes.append(cm)
		# baş + saç: kafayı saran chakra başlığı (kulaklar / boynuzlar bunun üstünden çıkar)
		var hm := SphereMesh.new()
		var skull_v2 := v2 and not gold and bid == "kurama"   # kafatası başın önünü kaplar: küre yalnız arka kafayı / saçı örter
		# saç örtünün altında kalır (animede pelerinli jinchūriki'nin saçı görünmez): saçı gizle, başlık kafaya yapışık küçük kalsın
		if not gold:
			_hide_hair(m, st)
		hm.radius = 0.145
		hm.height = 0.31
		var hc0: Vector3 = m._head_center()
		_on(m, nodes, "Head", hm, Transform3D(Basis().scaled(Vector3(1.0, 1.0, 1.12)), hc0 + Vector3(0, 0.0, -0.03 if skull_v2 else 0.02)), sm)
		st["mat"] = sm
	var pm := _mat(SH_PART, sty, col, dk, dark)
	st["pmat"] = pm
	var n_tails := BeastCloak.beast_tails(bid)
	var nt := mini(lvl, n_tails) if lvl <= 4 else n_tails
	_head(m, nodes, String(d[1]), v2, pm, bid)
	_tails(m, nodes, String(d[2]), nt, v2, sty, col, dk, dark)
	if bid == "chomei":
		_wings(m, nodes, v2, col, dk, dark)
	if bid == "isobu":
		_shell(m, nodes, v2, pm)
	if bid == "shukaku":
		_sand_arm(m, nodes, "Right", v2, pm)
		if v2:
			_sand_arm(m, nodes, "Left", true, pm)
	if v2 and not gold and bid == "kurama":
		_skeleton(m, nodes)   # Kurama Sürüm 2: kafatası yüzün yerini alır
	elif v2 and not gold and bid != "shukaku":
		_v2_face(m, nodes)
		_body_bones(m, nodes)
	_particles(m, nodes, sty, col, v2)
	return st


# ------------------------------------------------------------------ kuyruklu chakra modları (BijuModes; 2026-12-08 kullanıcı kararı)
## Kurama'nın üç modunun biçim dili (ref _tmp/ref/bmode/sheet.jpg) her canavarın KENDİ chakra dokusu ve parçalarıyla:
##   tier 1 Chakra Modu (KCM): bedeni saran ince parlak örtü (canavarın dokusu: kum, mavi alev, mercan, lav, buhar, sümük, böcek
##          ışıltısı, mürekkep) + kara mühür işaretleri (karında halka, boyunda kuyruk sayısı kadar magatama, bacak çizgileri) + baş
##          parçaları alev boynuz gibi; saç görünür
##   tier 2 Bağ Modu (KCM2): daha yoğun örtü + canavarın kuyrukları ve kendi parçaları (kanat, kabuk, kum kol)
##   tier 3 Baryon Modu: örtü yok, kıyafet görünür; sırtta yarı saydam canavar pelerini + arkadan yükselen kuyruk sayısı kadar
##          canavarın kendi kuyruk biçiminde dikenler (Naruto'nun Baryon'undaki dokuz kulak gibi)
static func apply_mode(m: CharacterModel, st: Dictionary, bid: String, tier: int) -> Dictionary:
	if m == null or not is_instance_valid(m) or m.skel == null:
		return st
	var key := "mode/%s/%d" % [bid, tier]
	if String(st.get("key", "")) == key and _alive(st):
		return st
	clear(st)
	st["key"] = key
	var d: Array = DEF.get(bid, DEF["kurama"])
	var sty: int = d[0]
	var col: Color = d[3]
	if col.a < 0.05:   # Kurama: tabloda renk yok (pelerin kendi paletinden) -> mod bedeni gri/hardal çıkıyordu; Kyūbi chakrası parlak sarı-turuncu
		col = Color(1.0, 0.62, 0.12)
	var dk: Color = col.darkened(0.55)
	var nodes: Array = []
	st["nodes"] = nodes
	var tails := BeastCloak.beast_tails(bid)
	if tier <= 2:   # Baryon: kanonda giysi kalır (alev bedeni üstünde); Chakra / Bağ: giysi chakra bedenine döner
		_strip_outfit(m, st)
	if tier <= 2:
		var sm := _mat(SH_SHROUD, sty, col.lightened(0.15) if tier == 1 else col, dk, 0.0)
		sm.set_shader_parameter("grow", 0.008 if tier == 1 else 0.014)
		sm.set_shader_parameter("boil", 0.5)
		sm.set_shader_parameter("strength", 1.0)   # giysi çıkarıldı: örtü opak (yarı saydamda çıplak beden seçiliyordu)
		sm.set_shader_parameter("solid", 1.0)
		sm.set_shader_parameter("bright", 1.55 if col.get_luminance() < 0.5 else 1.0)   # açık renkliler beyaza kaçmasın
		sm.set_shader_parameter("marks", tails)
		sm.set_shader_parameter("hip_y", _rest(m, "Hips").origin.y)
		sm.set_shader_parameter("chest_y", _rest(m, "UpperChest").origin.y)
		sm.set_shader_parameter("neck_y", _rest(m, "Neck").origin.y)
		sm.set_shader_parameter("mark_col", col.lightened(0.7) if sty == 6 else Color(0.05, 0.02, 0.02))
		sm.set_shader_parameter("mark_tier", tier)
		sm.set_shader_parameter("head_cut", _rest(m, "Neck").origin.y + 0.06)   # On Kuyruk tarzı: baş kendi teninde
		for c in m.skel.get_children():
			if c is MeshInstance3D and (c as MeshInstance3D).skin != null and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh != null and c != m.get("face_mi"):   # yüz ayrı (gözü delik yüz örtüsü)
				var cm := MeshInstance3D.new()
				cm.mesh = _rest_mesh(c.mesh)
				m.skel.add_child(cm)
				cm.skin = c.skin
				cm.skeleton = cm.get_path_to(m.skel)
				cm.material_override = sm
				cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				nodes.append(cm)
		st["mat"] = sm
		# 2026-12-08 kullanıcı: "10 kuyruk mis gibi, diğerlerinde yüzü kaplıyon" -> On Kuyruk tarzı hepsinde: yüz kendi teninde açık
		# (canavar gözü + yanak çizgileri BijuModes.eyes_apply ile), beden ve saç modun chakrasına döner
		if bid != "jubi":
			# saç da chakraya döner (KCM / Gyūki Chakra Modu: saç canavar chakrasıyla kaynar, rengi örtüyle aynı)
			var hmat: ShaderMaterial = sm.duplicate()
			hmat.set_shader_parameter("marks", 0)
			hmat.set_shader_parameter("grow", 0.005)
			hmat.set_shader_parameter("solid", 0.8)
			_tint_hair(m, st, hmat)
	var pm := _mat(SH_PART, sty, col, dk, 0.0)
	st["pmat"] = pm
	if bid == "jubi":
		# 2026-12-08 kullanıcı: "On Kuyruk modları pembemsi, hiç havalı değil". Anime (Obito / Madara): beyaz beden, kara boynuzlar,
		# sırtta kara Gudōdama halkası, beyaz Altı Yol ceketi (etekte magatama, yırtık uç), yakada sivri omuz çıkıntıları. Kuyruk yok.
		_jubi_mode(m, nodes, tier, sty, col)
		_tint_hair(m, st, _mat(SH_PART, sty, col, col.darkened(0.3), 0.0))   # Altı Yol: saç bembeyaz (Obito / Madara)
		_particles(m, nodes, sty, col, tier >= 2)
		return st
	_head(m, nodes, String(d[1]), tier >= 2, pm, bid)
	if tier == 2:
		_haori(m, nodes, bid, sty, col)   # Bağ Modu ceketi (canavarın kendi dokusu)
		_tails(m, nodes, String(d[2]), tails, false, sty, col, dk, 0.0)
		if bid == "chomei":
			_wings(m, nodes, false, col, dk, 0.0)
		if bid == "isobu":
			_shell(m, nodes, false, pm)
		if bid == "shukaku":
			_sand_arm(m, nodes, "Right", false, pm)
	if tier == 3:
		_baryon(m, nodes, bid, tails, sty, col, dk, String(d[2]))
	_particles(m, nodes, sty, col, tier >= 2)
	if tier <= 2:   # On Kuyruk tarzı: kulak / boynuz / kuyruk / ceket dolu, cam gibi saydam değil
		for n in nodes:
			if n is MeshInstance3D and (n as MeshInstance3D).material_override is ShaderMaterial:
				var mo: ShaderMaterial = (n as MeshInstance3D).material_override
				if mo.shader != null and mo.shader.resource_path == SH_PART:
					mo.set_shader_parameter("solid", 0.95)
	return st


static func _jubi_mode(m: CharacterModel, nodes: Array, tier: int, sty: int, col: Color) -> void:
	var ink := _mat(SH_PART, sty, col, Color(0.02, 0.02, 0.025), 1.0)
	var bone := _mat(SH_PART, sty, col, col.darkened(0.4), 0.0)
	var hc: Vector3 = m._head_center()
	var s := 1.0 + 0.15 * float(tier - 1)
	# alından yukarı-geriye kıvrılan iki kara boynuz (Obito'nun ikinci dönüşümü)
	for sx in [-1.0, 1.0]:
		var b := Basis(Vector3(0, 0, 1), -0.3 * sx) * Basis(Vector3(1, 0, 0), -0.2)
		_on(m, nodes, "Head", horn(0.2 * s, 0.032, Vector3(0.03 * sx, 0.0, -0.11)), Transform3D(b, hc + Vector3(0.055 * sx, 0.11, 0.07)), ink)
	var uc: Vector3 = _rest(m, "UpperChest").origin
	if tier >= 2:
		var hm := _mat(SH_HAORI, sty, col, col.darkened(0.6), 0.0)
		hm.set_shader_parameter("tomoe_n", 0)
		hm.set_shader_parameter("six_paths", 1.0)
		hm.set_shader_parameter("rikudo", 1.0)
		hm.set_shader_parameter("hem_col", Color(0.04, 0.04, 0.05))
		var hp: Vector3 = _rest(m, "Hips").origin
		var drop: float = maxf(0.6, uc.y + 0.14 - hp.y * 0.2) if tier == 2 else uc.y - 0.12
		_skin_on(m, nodes, _cape_sheet(uc + Vector3(0, 0.14, 0.02), drop, 2.45 if tier == 2 else 1.4, 0.2, 0.34, 0.155), hm)
		# yakada yukarı-dışa sivri omuz çıkıntıları (Obito ref: ceketin yaka kenarı boynuz gibi kalkar)
		for sx in [-1.0, 1.0]:
			for k in 2:
				var b := Basis(Vector3(0, 0, 1), -(0.35 + 0.45 * k) * sx) * Basis(Vector3(1, 0, 0), 0.15)
				_on(m, nodes, "UpperChest", horn(0.2 - 0.06 * k, 0.045, Vector3(0.04 * sx, 0, 0.02), 1.0, 0.45), Transform3D(b, uc + Vector3((0.11 + 0.08 * k) * sx, 0.16 - 0.03 * k, 0.02)), bone)
	# sırtta Gudōdama: dokuz kara arayış topu halka çizer (Altı Yol; Bağ Modunda büyük, Baryon'da başın üstünde taç)
	if tier >= 2:
		var c0: Vector3 = uc + (Vector3(0, 0.3, -0.5) if tier == 2 else Vector3(0, 0.55, -0.35))
		var rr := 0.55 if tier == 2 else 0.42
		for k in 9:
			var an := TAU * float(k) / 9.0
			var sp := SphereMesh.new()
			sp.radius = 0.08
			sp.height = 0.16
			sp.radial_segments = 16
			sp.rings = 8
			var at := c0 + (Vector3(cos(an), sin(an), 0) * rr if tier == 2 else Vector3(cos(an) * rr, 0.0, sin(an) * rr * 0.8))
			_on(m, nodes, "UpperChest", sp, Transform3D(Basis(), at), ink)
	if tier == 3:
		# Baryon: sırttan yükselen on kara kuyruk (On Kuyruk'un gövde kökleri gibi kalın, düzgün, ucu yuvarlak)
		var L := 1.35
		var mesh := _tail_mesh("gudo", L)
		for i in 10:
			var u := float(i) / 9.0
			var roll := lerpf(-1.0, 1.0, u) * 1.15
			var b := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.35)
			var tm := _mat(SH_PART, sty, col, Color(0.02, 0.02, 0.025), 1.0)
			tm.set_shader_parameter("sway", L * 0.07)
			tm.set_shader_parameter("len", L)
			tm.set_shader_parameter("phase", float(i) * 1.3)
			tm.set_shader_parameter("speed", 1.3)
			_on(m, nodes, "UpperChest", mesh, Transform3D(b, uc + Vector3(sin(roll) * 0.1, 0.0, -0.2)), tm)


## Rikudō Sennin Mōdo kıyafeti (2026-12-08 Discord ref: Naruto'nun Altı Yol Bilge Modu + Hagoromo'nun cübbesi): giysi gider, Bağ
## Modunun parlak altın chakra bedeni + önü açık Altı Yol cübbesi (alev etek yok, etekte dokuz magatama, sırtta magatama halkası).
## Arayış topları jutsunun kendi kodunda (SenjutsuFXA). Döner: clear() ile geri alınacak durum.
static func rikudo_look(m: CharacterModel) -> Dictionary:
	var st := {}
	if m == null or not is_instance_valid(m) or m.skel == null:
		return st
	st["key"] = "rikudo"
	var nodes: Array = []
	st["nodes"] = nodes
	_strip_outfit(m, st)
	# beden (kaynak refs/rikudo r01-r03, 2026-12-09 kullanıcı: "kollar koyu, uyum yok"): kollar / bacaklar dahil açık krem-sarı
	# parlak chakra bedeni, desenler KARA: yaka magatamaları, yakadan inen çizgi, omuz halkaları, karında iç içe iki halka + nokta,
	# bacak çizgileri. Yüz kendi teninde.
	var gold := Color(1.0, 0.8, 0.3)
	var cream := Color(1.0, 0.95, 0.72)
	var sm := _mat(SH_SHROUD, 0, cream, Color(1.0, 0.82, 0.45), 0.0)
	sm.set_shader_parameter("grow", 0.008)
	sm.set_shader_parameter("boil", 0.3)
	sm.set_shader_parameter("strength", 1.0)
	sm.set_shader_parameter("solid", 1.0)
	sm.set_shader_parameter("marks", 9)
	sm.set_shader_parameter("hip_y", _rest(m, "Hips").origin.y)
	sm.set_shader_parameter("chest_y", _rest(m, "UpperChest").origin.y)
	sm.set_shader_parameter("neck_y", _rest(m, "Neck").origin.y)
	sm.set_shader_parameter("mark_col", Color(0.07, 0.05, 0.04))
	sm.set_shader_parameter("mark_tier", 3)
	sm.set_shader_parameter("head_cut", _rest(m, "Neck").origin.y + 0.06)   # yüz kendi teninde (kararmasın)
	for c in m.skel.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).skin != null and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh != null and not nodes.has(c) and c != m.get("face_mi"):
			var cm := MeshInstance3D.new()
			cm.mesh = _rest_mesh(c.mesh)
			m.skel.add_child(cm)
			cm.skin = c.skin
			cm.skeleton = cm.get_path_to(m.skel)
			cm.material_override = sm
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodes.append(cm)
	# ceket: önü açık altın Altı Yol cübbesi (alev etek yok, etekte dokuz magatama, sırtta magatama halkası)
	var n0 := nodes.size()
	_haori(m, nodes, "kurama", 9, cream)
	for k in range(n0, nodes.size()):
		var mt = nodes[k].material_override if nodes[k] is MeshInstance3D else null
		if mt is ShaderMaterial:
			mt.set_shader_parameter("six_paths", 1.0)
			mt.set_shader_parameter("rikudo", 1.0)
			mt.set_shader_parameter("tomoe_n", 0)
			mt.set_shader_parameter("hem_col", Color(0.05, 0.04, 0.03))
	_particles(m, nodes, 9, gold, true)
	return st


## Kurama Bağ Modu (ref refs/fx/kurama_link): Kyūbi Chakra Modu'nun parlak altın bedeni + Bağ Modu desenleri (yaka magatamaları,
## bacaklara inen iki çizgi, karında halka, omuz halkaları) + alev kenar + saçtan yükselen iki alev tutam; baş balonu / kuyruk yok
static func _link_body(m: CharacterModel, nodes: Array) -> void:
	var X = LazyFx.g("NinjutsuFXC")
	var cm := ShaderMaterial.new()
	cm.shader = X._sh("kcm", X.KCM_SH % X.NOISE)
	cm.set_shader_parameter("reveal", 3.0)
	cm.set_shader_parameter("amount", 1.0)
	cm.set_shader_parameter("link", 1)
	cm.set_shader_parameter("gold", Color(1.0, 0.82, 0.25))
	var fm := ShaderMaterial.new()
	fm.shader = X._sh("kcm_flame", X.KCM_FLAME_SH % X.NOISE)
	fm.set_shader_parameter("amount", 1.0)
	var plain: ShaderMaterial = cm.duplicate()
	plain.set_shader_parameter("marks_on", 0.0)
	var hcut: float = _rest(m, "Neck").origin.y + 0.06   # yüz / baş kendi teninde (2026-12-09)
	cm.set_shader_parameter("head_cut", hcut)
	fm.set_shader_parameter("head_cut", hcut)
	var skinned: Array = []
	for c in m.skel.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).skin != null and (c as MeshInstance3D).visible and (c as MeshInstance3D).mesh != null and c != m.get("face_mi"):   # yüz ayrı (gözü delik yüz örtüsü)
			skinned.append(c)
	for src in skinned:
		for mat in [cm, fm]:
			var sk := MeshInstance3D.new()
			sk.mesh = src.mesh
			m.skel.add_child(sk)
			sk.skin = src.skin
			sk.skeleton = sk.get_path_to(m.skel)
			sk.material_override = mat
			sk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodes.append(sk)
	_haori(m, nodes, "kurama", 9, Color(1.0, 0.8, 0.28))
	var hb := _rest(m, "Head")
	for sx in [-1.0, 1.0]:
		var b := Basis.from_euler(Vector3(-0.35, 0, -0.35 * sx)) * Basis().scaled(Vector3(0.26, 0.26, 0.26))
		var at: Vector3 = hb.origin + hb.basis * Vector3(0.065 * sx, 0.16, -0.02)
		_on(m, nodes, "Head", X._tongue_mesh(), Transform3D(hb.basis * b, at), plain)
		_on(m, nodes, "Head", X._tongue_mesh(), Transform3D(hb.basis * b, at), fm)


## Bağ Modu ceketi (haori): omuzlardan dizlere inen, önü açık, gövdeyi saran ceket; canavarın dokusu + kara alev etek + yaka
## magatamaları (kuyruk sayısı kadar). Kurama: altın (ref refs/fx/kurama_link), diğerleri kendi renk ve dokusuyla
static func _haori(m: CharacterModel, nodes: Array, bid: String, sty: int, col: Color) -> void:
	var uc: Vector3 = _rest(m, "UpperChest").origin
	var hp: Vector3 = _rest(m, "Hips").origin
	var drop: float = maxf(0.6, uc.y + 0.14 - hp.y * 0.45)   # dizlere kadar
	var hm := _mat(SH_HAORI, sty, col, col.darkened(0.8), 0.0)
	hm.set_shader_parameter("tomoe_n", mini(10, maxi(2, BeastCloak.beast_tails(bid))))
	hm.set_shader_parameter("hem_col", Color(0.95, 0.92, 1.0) if sty == 6 else Color(0.05, 0.03, 0.02))
	m.set_meta("haori_mat", hm)   # BijuModes.eyes_tick_player Altı Yol halkasını açar / kapar
	hm.render_priority = 2   # chakra bedeni örtüsünün (saydam sıralama) üstünde çizilsin: önden ceket kayboluyordu
	# 2026-12-08 kullanıcı: "pelerin belirgin değil, üstüne giymiş gibi sarmıyor; yürürken öne geliyor" → gövde kısmı bedenin
	# kendi örgüsünden (kollar / baş / bacaklar ayıklanmış, önü açık, hafif şişirilmiş kabuk: bedene oturur), belden aşağısı etek
	var top: float = uc.y + 0.14
	var hem: float = top - drop
	if _haori_body(m, nodes, hm, top, hem, hp.y, 2.8):   # ön açıklık ~40°: ön paneller göğsün yanlarını örter
		return
	_skin_on(m, nodes, _cape_sheet(uc + Vector3(0, 0.14, 0.02), drop, 2.45, 0.2, 0.3, 0.155), hm)


## Ceketin gövdesi bedenin kopyası + belden dizlere etek levhası (aynı UV: x sırt ortası 0.5, ön kenarlar 0 / 1; y yakadan eteğe)
static var _shell_cache := {}
const SHELL_BAD := ["Arm", "Hand", "Thumb", "Index", "Middle", "Ring", "Little", "Leg", "Foot", "Toe", "Head", "Neck", "Eye", "Jaw"]
static func _haori_body(m: CharacterModel, nodes: Array, mat: Material, top: float, hem: float, hip_y: float, wrap: float) -> bool:
	var bmi = m.get("body_mesh")
	if not (bmi is MeshInstance3D) or not is_instance_valid(bmi) or not ((bmi as MeshInstance3D).mesh is ArrayMesh) or (bmi as MeshInstance3D).skin == null:
		return false
	var src: ArrayMesh = (bmi as MeshInstance3D).mesh
	var key := "%d_%.3f_%.3f" % [src.get_instance_id(), top, hem]
	var pack: Array = _shell_cache.get(key, [])
	if pack.is_empty() or (pack[0] as WeakRef).get_ref() == null:
		pack = _build_shell(m, src, top, hem, hip_y, wrap)
		if pack.is_empty():
			return false
		_shell_cache[key] = pack
	var cm := MeshInstance3D.new()
	cm.mesh = pack[1]
	m.skel.add_child(cm)
	cm.skin = (bmi as MeshInstance3D).skin
	cm.skeleton = cm.get_path_to(m.skel)
	cm.material_override = mat
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodes.append(cm)
	# etek: kalça kesitinin ölçüsünde, belden dizlere; UV y kabuğun devamı
	var hs: Dictionary = pack[2]
	var v_hip: float = (top - float(hs["y"])) / maxf(0.01, top - hem)
	var sk := _cape_sheet(Vector3(0, float(hs["y"]), float(hs["cz"]) + 0.04), float(hs["y"]) - hem, wrap, float(hs["w"]), float(hs["w"]) + 0.08, float(hs["d"]))
	var arr: Array = sk.surface_get_arrays(0)
	var uv: PackedVector2Array = (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).duplicate()
	for i in uv.size():
		uv[i].y = v_hip + uv[i].y * (1.0 - v_hip)
	arr[Mesh.ARRAY_TEX_UV] = uv
	var sk2 := ArrayMesh.new()
	sk2.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_skin_on(m, nodes, sk2, mat)
	return true


static func _build_shell(m: CharacterModel, src: ArrayMesh, top: float, hem: float, hip_y: float, wrap: float) -> Array:
	var bad := {}
	for bi in m.skel.get_bone_count():
		var bn: String = m.skel.get_bone_name(bi)
		if SHELL_BAD.any(func(k): return k in bn):
			bad[bi] = true
	var am := ArrayMesh.new()
	var hs := {"y": hip_y, "w": 0.17, "d": 0.13, "cz": 0.0}
	var xmax := 0.0
	var zmin := 9.0
	var zmax := -9.0
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var vv: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
		var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var bb: PackedInt32Array = arr[Mesh.ARRAY_BONES] if arr[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var ww: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS] if arr[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		if bb.is_empty() or vv.is_empty():
			continue
		var per: int = bb.size() / vv.size()
		var keep := PackedByteArray()
		keep.resize(vv.size())
		var uv := PackedVector2Array()
		uv.resize(vv.size())
		for i in vv.size():
			var v: Vector3 = vv[i]
			var best := 0
			var bw := -1.0
			for k in per:
				if ww[i * per + k] > bw:
					bw = ww[i * per + k]
					best = bb[i * per + k]
			var ang := atan2(v.x, -v.z)   # sırt ortası 0, ön ±PI
			var ok: bool = not bad.has(best) and v.y <= top + 0.02 and v.y >= hip_y - 0.04 and absf(ang) <= wrap
			keep[i] = 1 if ok else 0
			uv[i] = Vector2(0.5 + ang / (2.0 * wrap), (top - v.y) / maxf(0.01, top - hem))
			if ok and absf(v.y - hip_y) < 0.05:
				xmax = maxf(xmax, absf(v.x))
				zmin = minf(zmin, v.z)
				zmax = maxf(zmax, v.z)
			if not nn.is_empty():
				vv[i] = v + nn[i] * 0.022   # giysi kalınlığı: bedenden dışa
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(vv.size())
			for i in vv.size():
				idx[i] = i
		var out := PackedInt32Array()
		for t in range(0, idx.size() - 2, 3):
			if keep[idx[t]] == 1 and keep[idx[t + 1]] == 1 and keep[idx[t + 2]] == 1:
				out.append(idx[t])
				out.append(idx[t + 1])
				out.append(idx[t + 2])
		if out.is_empty():
			continue
		arr[Mesh.ARRAY_VERTEX] = vv
		arr[Mesh.ARRAY_INDEX] = out
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TANGENT] = null
		arr[Mesh.ARRAY_TEX_UV2] = null
		arr[Mesh.ARRAY_COLOR] = null
		for ck in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arr[ck] = null
		var fl := 0
		if per == 8:
			fl |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fl)
	if am.get_surface_count() == 0:
		return []
	if xmax > 0.05 and zmax > zmin:
		hs["w"] = xmax + 0.03
		hs["d"] = (zmax - zmin) * 0.5 + 0.03
		hs["cz"] = (zmax + zmin) * 0.5
	return [weakref(src), am, hs]


## Chakra avatarı malzemesi (BeastCloak._full_transform, tam bağ): canavarın kendi dokusu + rengi; Kurama altın (Bağ Modu)
static func avatar_mat(bid: String, h: float) -> ShaderMaterial:
	var d: Array = DEF.get(bid, DEF["kurama"])
	var sty: int = 9 if bid == "kurama" else int(d[0])
	var col: Color = Color(1.0, 0.68, 0.12) if bid == "kurama" else Color(d[3])
	if col.a < 0.01:
		col = Color(1.0, 0.5, 0.15)
	var m := _mat(SH_AVATAR, sty, col, col.darkened(0.8), 0.0)
	m.set_shader_parameter("band_scale", 6.0 / maxf(h, 1.0))
	m.set_shader_parameter("mark_col", Color(0.05, 0.03, 0.02) if sty != 6 else Color(0.95, 0.9, 1.0))
	m.set_shader_parameter("near_fade", h * 1.1)
	return m


## Yüz ayrı (derisiz) parça: örtü yüzü de kaplar (mühür işaretsiz kopya: yüz örgüsünün yerel uzayında işaretler yanlış yere düşer)
## Mod süresince giysi çıkar (2026-12-08 Discord + kullanıcı "kesinlikle lazım, hepsine"): giysi / zırh / sırt eşyası gizlenir,
## beden + yüz + saç + silah kalır; mod örtüsü (chakra bedeni, Bağ ceketi, Altı Yol cübbesi) bedenin kendisine oturur. clear() geri açar.
const KEEP_PARTS := ["Body", "Face", "Hair", "Eye", "Brow", "Teeth", "Tongue", "Lash", "Mouth", "Iris", "Head"]
static func _strip_outfit(m: CharacterModel, st: Dictionary) -> void:
	var hid: Array = st.get("hid", [])
	var keep_n: Array = [m.get("face_mi")]
	for w in m.get("weapons") if m.get("weapons") is Array else []:
		if w is Dictionary and w.get("node") is Node:
			keep_n.append(w["node"])
		if w is Dictionary and w.get("sheath") is Node:
			keep_n.append(w["sheath"])
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.visible or mi in hid:
			continue
		var nm := String(mi.name)
		if mi in keep_n or KEEP_PARTS.any(func(k): return k in nm):
			continue
		var keep := false
		var n: Node = mi.get_parent()
		while n != null and n != m:
			var pn := String(n.name)
			if n in keep_n or "eapon" in pn or "Hair" in pn or "Face" in pn or "Eye" in pn:
				keep = true
				break
			n = n.get_parent()
		if keep:
			continue
		mi.visible = false
		hid.append(mi)
	st["hid"] = hid


static func _face_cover(m: CharacterModel, nodes: Array, sm: ShaderMaterial) -> void:
	var fmi = m.get("face_mi")
	if not (fmi is MeshInstance3D) or not is_instance_valid(fmi) or (fmi as MeshInstance3D).mesh == null:
		return
	var fm: ShaderMaterial = sm.duplicate()
	fm.set_shader_parameter("marks", 0)
	var fo := MeshInstance3D.new()
	fo.mesh = fmi.mesh
	fmi.add_child(fo)
	if (fmi as MeshInstance3D).skin != null:   # yüz derili: örtü de aynı kemiklerle (yoksa dinlenme pozunda kalır, baş eğik + göz kapalı görünür)
		fo.skin = (fmi as MeshInstance3D).skin
		fo.skeleton = fo.get_path_to(fmi.get_node((fmi as MeshInstance3D).skeleton))
	fo.material_override = fm
	# göz açıklığı: yüzün göz malzemesinin kendi göz merkezlerinden (çizilmiş anime göz: eye_c_r / eye_c_l yüz örgüsü uzayında);
	# göz / göz akı yüzeyleri hiç örtülmez (canavar gözü BijuModes.eyes_apply ile görünür)
	var em = m.get("eye_mat")
	if em is ShaderMaterial:
		var ca = (em as ShaderMaterial).get_shader_parameter("eye_c_r")
		var cb = (em as ShaderMaterial).get_shader_parameter("eye_c_l")
		var ed = (em as ShaderMaterial).get_shader_parameter("eye_d")
		if ca is Vector3 and cb is Vector3:
			fm.set_shader_parameter("eye_a", ca)
			fm.set_shader_parameter("eye_b", cb)
			fm.set_shader_parameter("eye_r", clampf((float(ed) if ed != null else 0.08) * 0.42, 0.018, 0.04))
	for si in (fmi as MeshInstance3D).mesh.get_surface_count():
		var am = (fmi as MeshInstance3D).get_active_material(si)
		if am != null and (am == em or am == m.get("sclera_mat")):
			fo.set_surface_override_material(si, _skip_mat())
	fo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodes.append(fo)


static var _skip: ShaderMaterial
static func _skip_mat() -> ShaderMaterial:
	if _skip == null:
		var sh := Shader.new()
		sh.code = "shader_type spatial;
render_mode unshaded;
void fragment() { discard; }
"
		_skip = ShaderMaterial.new()
		_skip.shader = sh
	return _skip


## sırtı saran pelerin örtüsü: omuzlardan (yarım silindir gibi sırta sarılı) aşağı genişleyerek sarkar, iki yüzlü
static func _cape_sheet(top: Vector3, drop: float, wrap := 1.25, w0 := 0.2, w1 := 0.36, back := 0.13) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var R := 12
	var C := 12
	var pts: Array = []
	for i in R + 1:
		var t := float(i) / R
		var w := w0 + t * (w1 - w0)
		var row: Array = []
		for j in C + 1:
			var a := float(j) / C * 2.0 - 1.0
			var ang := a * wrap
			var x := sin(ang) * w
			var z := -0.04 - cos(ang) * (back + t * 0.06) - t * t * 0.08
			row.append(top + Vector3(x, -t * drop + sin(a * 5.0 + t * 3.0) * 0.012 * t, z))
		pts.append(row)
	for i in R:
		for j in C:
			var q := [pts[i][j], pts[i][j + 1], pts[i + 1][j + 1], pts[i + 1][j]]
			var uv := [Vector2(float(j) / C, float(i) / R), Vector2(float(j + 1) / C, float(i) / R), Vector2(float(j + 1) / C, float(i + 1) / R), Vector2(float(j) / C, float(i + 1) / R)]
			for tri in [[0, 1, 2], [0, 2, 3], [0, 2, 1], [0, 3, 2]]:
				for k in tri:
					st.set_uv(uv[k])
					st.add_vertex(q[k])
	st.generate_normals()
	return st.commit()


## Baryon: omuzlardan sarkan yarı saydam canavar pelerini + sırttan yükselen canavarın kuyruk biçiminde dikenler
static func _baryon(m: CharacterModel, nodes: Array, bid: String, n: int, sty: int, col: Color, dk: Color, kind: String) -> void:
	var uc: Vector3 = _rest(m, "UpperChest").origin
	var hp: Vector3 = _rest(m, "Hips").origin
	var drop: float = uc.y - 0.12
	var cape := _cape_sheet(uc + Vector3(0, 0.1, 0), drop)
	var cm := _mat(SH_PART, sty, col, dk, 0.0)
	cm.set_shader_parameter("strength", 0.7)
	_skin_on(m, nodes, cape, cm)
	# yakada düğüm (Baryon pelerininin göğüs bağı)
	var knot := SphereMesh.new()
	knot.radius = 0.05
	knot.height = 0.09
	_on(m, nodes, "UpperChest", knot, Transform3D(Basis(), uc + Vector3(0, 0.1, 0.13)), cm)
	var L := 1.25 * (1.25 if kind in ["tentacle", "monkey"] else 1.0) * (0.75 if kind == "bug" else 1.0)
	var mesh := _tail_mesh(kind, L)
	for i in n:
		var u := 0.5 if n == 1 else float(i) / float(n - 1)
		var roll := lerpf(-1.0, 1.0, u) * minf(1.1, 0.2 + 0.12 * n)
		# kuyruk örgüsü +Z boyunca: önce yukarı dikilir (X ekseninde -90°), sonra yelpaze gibi açılır, hafif geriye yaslanır
		var b := Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.25)
		var tm := _mat(SH_PART, sty, col, dk, 0.0)
		tm.set_shader_parameter("sway", L * 0.08)
		tm.set_shader_parameter("len", L)
		tm.set_shader_parameter("phase", float(i) * 1.3)
		tm.set_shader_parameter("speed", 1.6)
		tm.set_shader_parameter("strength", 0.8)
		_on(m, nodes, "UpperChest", mesh, Transform3D(b, uc + Vector3(sin(roll) * 0.1, 0.02, -0.2)), tm)


## Pelerin / ceket levhasını iskelete DERİLER (2026-12-08 kullanıcı: "pelerin arkada kalıyor"): tek kemiğe katı bağlı levha
## koşarken öne eğilen gövdeyle dönüp eteği geride / havada kalıyordu. Model uzayındaki örgünün her köşesi yüksekliğine göre
## göğüs → bel → kalça kemiklerine, kalçanın altı da yanındaki uyluğa karışık bağlanır: etek bacakla birlikte açılır.
static func _skin_on(m: CharacterModel, nodes: Array, mesh: ArrayMesh, mat: Material) -> MeshInstance3D:
	var chain := ["UpperChest", "Chest", "Spine", "Hips"]
	var ids: Array = []
	var ys: Array = []
	for b in chain:
		var bi: int = m.skel.find_bone(b)
		if bi >= 0:
			ids.append(bi)
			ys.append(_rest(m, b).origin.y)
	var legs := [m.skel.find_bone("LeftUpperLeg"), m.skel.find_bone("RightUpperLeg")]
	if ids.size() < 2 or legs.has(-1):
		return _on(m, nodes, "UpperChest", mesh, Transform3D.IDENTITY, mat)
	var lx: float = _rest(m, "LeftUpperLeg").origin.x
	var skin := Skin.new()
	var all_b: Array = ids + legs
	for bi in all_b:
		skin.add_bind(bi, m.skel.get_bone_global_rest(bi).affine_inverse())
	var nb := ids.size()
	var hip_y: float = ys[nb - 1]
	var arr: Array = mesh.surface_get_arrays(0)
	var vin: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var vout := PackedVector3Array()
	var bo := PackedInt32Array()
	var wo := PackedFloat32Array()
	var fi: Transform3D = CharacterModel.FLIP.affine_inverse()
	for v in vin:
		vout.append(fi * v)
		var b4 := [0, 0, 0, 0]
		var w4 := [0.0, 0.0, 0.0, 0.0]
		if v.y >= ys[0]:
			w4[0] = 1.0
		elif v.y <= hip_y:
			# kalçanın altı: arkanın ortası kalçada kalır, yanlar / ön kanatlar uyluğu izler
			var sd: int = nb if (v.x * lx) > 0.0 else nb + 1
			var lw: float = clampf((hip_y - v.y) / 0.4, 0.0, 1.0) * clampf(absf(v.x) / 0.14, 0.25, 1.0) * 0.35   # 0.7: yürürken etek öne savruluyordu
			b4 = [nb - 1, sd, 0, 0]
			w4 = [1.0 - lw, lw, 0.0, 0.0]
		else:
			for k in nb - 1:
				if v.y <= ys[k] and v.y >= ys[k + 1]:
					var u: float = (ys[k] - v.y) / maxf(0.001, ys[k] - ys[k + 1])
					b4 = [k, k + 1, 0, 0]
					w4 = [1.0 - u, u, 0.0, 0.0]
					break
		bo.append_array(PackedInt32Array(b4))
		wo.append_array(PackedFloat32Array(w4))
	arr[Mesh.ARRAY_VERTEX] = vout
	if arr[Mesh.ARRAY_NORMAL] != null:
		var nin: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var nout := PackedVector3Array()
		for n in nin:
			nout.append(fi.basis * n)
		arr[Mesh.ARRAY_NORMAL] = nout
	arr[Mesh.ARRAY_TANGENT] = null
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = wo
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	m.skel.add_child(mi)
	mi.skin = skin
	mi.skeleton = mi.get_path_to(m.skel)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodes.append(mi)
	return mi


static var _rest_cache := {}


## Derili örgünün kopyası: her köşeye dinlenme konumu CUSTOM0 olarak yazılır (mod mühür işaretleri bedene sabit kalsın;
## pozlanmış konumdan çizilince bacak açılınca çizgi bacağı çaprazlama kesip kayıyordu). Örgü başına bir kez kurulur.
static func _rest_mesh(src: Mesh) -> Mesh:
	if not (src is ArrayMesh):
		return src
	var key := src.get_instance_id()
	if _rest_cache.has(key):
		var wr: WeakRef = _rest_cache[key][0]
		if wr.get_ref() != null:
			return _rest_cache[key][1]
	var am := ArrayMesh.new()
	for si in src.get_surface_count():
		var arr: Array = src.surface_get_arrays(si)
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cu := PackedFloat32Array()
		cu.resize(vv.size() * 4)
		for i in vv.size():
			cu[i * 4] = vv[i].x
			cu[i * 4 + 1] = vv[i].y
			cu[i * 4 + 2] = vv[i].z
			cu[i * 4 + 3] = 1.0
		arr[Mesh.ARRAY_CUSTOM0] = cu
		var fl: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if arr[Mesh.ARRAY_BONES] != null and (arr[Mesh.ARRAY_BONES] as PackedInt32Array).size() == vv.size() * 8:
			fl |= Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		am.add_surface_from_arrays(src.surface_get_primitive_type(si), arr, [], {}, fl)
	_rest_cache[key] = [weakref(src), am]
	return am


static func _alive(st: Dictionary) -> bool:
	for n in st.get("nodes", []):
		if not is_instance_valid(n):
			return false
	return not (st.get("nodes", []) as Array).is_empty()


static func _hide_hair(m: CharacterModel, st: Dictionary) -> void:
	var hid: Array = st.get("hid", [])
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D and n.visible and ((n as MeshInstance3D).material_override in m.hair_mats or String(n.name).to_lower().contains("hair")):
			n.visible = false
			hid.append(n)
	st["hid"] = hid


## Kısmi dönüşüm (Bubun Bijūka): kemiğe iliştirilmiş canavar parçaları (baş, kulak / boynuz, kuyruklar, kanatlar, kum kolu, kabuk)
## dur saniye içinde iriye büyüyüp geri döner; bedeni saran derili örtü olduğu gibi kalır
static func partial(st: Dictionary, dur: float) -> void:
	for n in st.get("nodes", []):
		if not is_instance_valid(n) or not (n is Node3D) or n.get_parent() == null or not (n.get_parent().get_parent() is BoneAttachment3D):
			continue
		var nd := n as Node3D
		var s0: Vector3 = nd.get_meta("s0", nd.scale)
		nd.set_meta("s0", s0)
		var tw := nd.create_tween()
		tw.tween_property(nd, "scale", s0 * 1.55, dur * 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(dur * 0.5)
		tw.tween_property(nd, "scale", s0, dur * 0.32).set_trans(Tween.TRANS_SINE)


## Saçı silmeden rengini değiştir (üst katman malzemesi); clear geri alır
static func _tint_hair(m: CharacterModel, st: Dictionary, mat: Material) -> void:
	var tl: Array = st.get("tint", [])
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D and n.visible and ((n as MeshInstance3D).material_override in m.hair_mats or String(n.name).to_lower().contains("hair")):
			(n as MeshInstance3D).material_overlay = mat
			tl.append(n)
	st["tint"] = tl


static func clear(st: Dictionary) -> void:
	for h in st.get("tint", []):
		if is_instance_valid(h):
			(h as MeshInstance3D).material_overlay = null
	st["tint"] = []
	for n in st.get("nodes", []):
		if is_instance_valid(n):
			var pa = n.get_parent()
			# kemiğe iliştirilen parçalar BoneAttachment3D > holder > mesh: eki komple sil
			if pa != null and pa.get_parent() is BoneAttachment3D:
				pa.get_parent().queue_free()
			elif n.get_parent() is BoneAttachment3D:
				n.get_parent().queue_free()
			else:
				n.queue_free()
	st["nodes"] = []
	st["key"] = ""
	for h in st.get("hid", []):
		if is_instance_valid(h):
			h.visible = true
	st["hid"] = []


static func _rest(m: CharacterModel, bone: String) -> Transform3D:
	var bi: int = m.skel.find_bone(bone)
	return m._grest(bi) if bi >= 0 else Transform3D.IDENTITY


static func _on(m: CharacterModel, nodes: Array, bone: String, mesh: Mesh, xf: Transform3D, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = m._mesh_on(bone, mesh, xf)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodes.append(mi)
	return mi


# ------------------------------------------------------------------ örgü üreticileri
## Boru: path(t) yerel eksen, rad(t, a) yarıçap; ring halka köşe sayısı; sx/sy kesit basıklığı
static func tube(n: int, ring: int, path: Callable, rad: Callable, sx := 1.0, sy := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var prev_n := Vector3.UP
	for i in n + 1:
		var t := float(i) / float(n)
		var p: Vector3 = path.call(t)
		var tg: Vector3 = (path.call(minf(1.0, t + 0.01)) - path.call(maxf(0.0, t - 0.01))).normalized()
		var nn: Vector3 = (prev_n - tg * prev_n.dot(tg)).normalized()
		if nn.length() < 0.5:
			nn = Vector3.RIGHT
		prev_n = nn
		var bb: Vector3 = tg.cross(nn).normalized()
		var row: Array = []
		for k in ring + 1:
			var a := TAU * float(k) / float(ring)
			var r: float = rad.call(t, a)
			var dir: Vector3 = nn * cos(a) * sy + bb * sin(a) * sx
			row.append([p + dir * r, dir.normalized(), Vector2(float(k) / ring, t)])
		rows.append(row)
	for i in n:
		for k in ring:
			var q = [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[idx][1])
				st.set_uv(q[idx][2])
				st.add_vertex(q[idx][0])
	return st.commit()


## Kıvrık sivri boynuz / kulak: kökten uca daralan, yol boyunca bükülen koni
static func horn(length: float, r0: float, bend: Vector3, sx := 1.0, sy := 1.0) -> ArrayMesh:
	return tube(10, 10, func(t): return Vector3(0, t * length, 0) + bend * (t * t),
		func(t, _a): return r0 * pow(1.0 - t, 0.85) + 0.002, sx, sy)


# ------------------------------------------------------------------ baş
static func _head(m: CharacterModel, nodes: Array, kind: String, v2: bool, pm: Material, bid: String) -> void:
	var hc: Vector3 = m._head_center()
	var s := 1.25 if v2 else 1.0
	match kind:
		"fox":   # uzun, geriye yatık, basık tilki kulakları
			for sx in [-1.0, 1.0]:
				var b := Basis(Vector3(0, 0, 1), -0.32 * sx) * Basis(Vector3(1, 0, 0), -0.35)
				_on(m, nodes, "Head", horn(0.26 * s, 0.075 * s, Vector3(0.03 * sx, 0, -0.07), 1.0, 0.45), Transform3D(b, hc + Vector3(0.085 * sx, 0.1, -0.02)), pm)
		"cat":   # kısa, geniş üçgen kedi kulakları
			for sx in [-1.0, 1.0]:
				var b := Basis(Vector3(0, 0, 1), -0.42 * sx)
				_on(m, nodes, "Head", horn(0.15 * s, 0.07 * s, Vector3(0.0, 0, 0.01), 1.0, 0.4), Transform3D(b, hc + Vector3(0.08 * sx, 0.11, 0.0)), pm)
		"bull":  # Gyūki: yana çıkıp öne-yukarı kıvrılan kalın boğa boynuzları
			for sx in [-1.0, 1.0]:
				var b := Basis(Vector3(0, 0, 1), -1.25 * sx)
				_on(m, nodes, "Head", horn(0.34 * s, 0.055 * s, Vector3(-0.12 * sx, 0.06, 0.12)), Transform3D(b, hc + Vector3(0.09 * sx, 0.08, -0.01)), pm)
		"horns5":   # Kokuō: tepede beş kısa boynuz
			for i in 5:
				var a := lerpf(-0.7, 0.7, float(i) / 4.0)
				var b := Basis(Vector3(0, 0, 1), -a) * Basis(Vector3(1, 0, 0), -0.25)
				_on(m, nodes, "Head", horn((0.12 if i != 2 else 0.17) * s, 0.03 * s, Vector3(0, 0, -0.02)), Transform3D(b, hc + Vector3(sin(a) * 0.08, 0.12, -0.01)), pm)
		"stalks":   # Saiken: iki ince göz sapı, uçta yuvarlak
			for sx in [-1.0, 1.0]:
				var b := Basis(Vector3(0, 0, 1), -0.25 * sx)
				_on(m, nodes, "Head", horn(0.24 * s, 0.022, Vector3(0, 0, 0.06)), Transform3D(b, hc + Vector3(0.05 * sx, 0.12, 0.0)), pm)
				var sp := SphereMesh.new()
				sp.radius = 0.035 * s
				sp.height = 0.07 * s
				_on(m, nodes, "Head", sp, Transform3D(Basis(), hc + Vector3(0.05 * sx + sin(0.25 * sx) * 0.24 * s, 0.12 + 0.235 * s, 0.06)), pm)
		"antenna":   # Chōmei: uzun ince öne kıvrık antenler
			for sx in [-1.0, 1.0]:
				var b := Basis(Vector3(0, 0, 1), -0.35 * sx)
				_on(m, nodes, "Head", horn(0.34 * s, 0.012, Vector3(0.04 * sx, 0, 0.18)), Transform3D(b, hc + Vector3(0.04 * sx, 0.12, 0.04)), pm)
		"crown":   # Son Gokū: kaba, kısa, geriye eğik taç boynuzlar
			for i in 4:
				var a := lerpf(-0.9, 0.9, float(i) / 3.0)
				var b := Basis(Vector3(0, 0, 1), -a * 0.8) * Basis(Vector3(1, 0, 0), -0.5)
				_on(m, nodes, "Head", horn(0.11 * s, 0.035 * s, Vector3(0, 0.0, -0.04)), Transform3D(b, hc + Vector3(sin(a) * 0.09, 0.1, -0.03)), pm)
		"spikes":   # Isobu: başın tepesinden enseye dikenli sırt
			for i in 5:
				var u := float(i) / 4.0
				var b := Basis(Vector3(1, 0, 0), lerpf(-0.2, -1.2, u))
				_on(m, nodes, "Head", horn(lerpf(0.14, 0.09, u) * s, 0.035 * s, Vector3.ZERO), Transform3D(b, hc + Vector3(0, lerpf(0.12, -0.04, u), lerpf(0.02, -0.12, u))), pm)
		"sand":   # Shukaku: yalnız Sürüm 2'de sağda tek büyük kum kulak (yarım dönüşüm)
			if v2:
				var b := Basis(Vector3(0, 0, 1), -0.5) * Basis(Vector3(1, 0, 0), -0.2)
				_on(m, nodes, "Head", horn(0.3, 0.1, Vector3(0.05, 0, -0.04), 1.0, 0.4), Transform3D(b, hc + Vector3(0.09, 0.08, -0.02)), pm)


## Kurama Sürüm 2: kara-kızıl bedende beyaz parlayan göz yarıkları ve ağız
static func _v2_face(m: CharacterModel, nodes: Array) -> void:
	var hc: Vector3 = m._head_center()
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(1, 1, 0.96)
	for sx in [-1.0, 1.0]:
		var sp := SphereMesh.new()
		sp.radius = 0.028
		sp.height = 0.03
		_on(m, nodes, "Head", sp, Transform3D(Basis(Vector3(0, 0, 1), 0.35 * sx).scaled(Vector3(1.6, 0.55, 0.5)), hc + Vector3(0.05 * sx, 0.0, 0.18)), wm)
	for i in 7:   # Sürüm 2'nin sivri beyaz dişleri (anime: ağız beyaz diş sırası)
		var u := lerpf(-1.0, 1.0, float(i) / 6.0)
		var tooth := horn(0.03, 0.011, Vector3.ZERO)
		_on(m, nodes, "Head", tooth, Transform3D(Basis(Vector3.RIGHT, PI) if i % 2 == 0 else Basis(), hc + Vector3(u * 0.05, -0.068 if i % 2 == 0 else -0.09, 0.172)), wm)
	var mo := SphereMesh.new()
	mo.radius = 0.03
	mo.height = 0.02
	_on(m, nodes, "Head", mo, Transform3D(Basis().scaled(Vector3(2.0, 0.35, 0.5)), hc + Vector3(0, -0.075, 0.17)), wm)


# ------------------------------------------------------------------ kuyruklar
static func _tail_mesh(kind: String, L: float) -> ArrayMesh:
	# 2026-12-08 kullanıcı: "hepsinin kuyruğu kesik kesik": boru ucu açık ve küt kalıyordu. Her biçimin ucu yarım küre gibi kapanır
	return _tail_mesh_raw(kind, L, func(t: float) -> float: return sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, t - 0.8) / 0.2, 2.0))))


static func _tail_mesh_raw(kind: String, L: float, cap: Callable) -> ArrayMesh:
	var path := func(t): return Vector3(0, sin(t * PI * 0.6) * L * 0.42, t * L)
	match kind:
		"fox":   # gür, ortası şişkin, sivri uçlu
			return _ctube(cap, 30, 12, path, func(t, a): return 0.065 * (0.7 + 0.6 * pow(sin(minf(t * 1.1, 1.0) * PI * 0.8), 0.7)) * (1.0 - pow(t, 4.0)) + 0.01 + 0.008 * sin(a * 5.0 + t * 9.0))
		"sand":   # kalın, halka halka kum, kalın uç
			return _ctube(cap, 30, 12, path, func(t, _a): return 0.085 * (1.0 - t * 0.5) * (1.0 + 0.12 * sin(t * 42.0)) + 0.015)
		"flame":   # uca doğru alev diline incelen
			return _ctube(cap, 27, 10, path, func(t, a): return 0.11 * pow(1.0 - t, 0.75) * (1.0 + 0.15 * sin(a * 3.0 + t * 12.0)) + 0.006)
		"spike":
			return _ctube(cap, 23, 10, path, func(t, _a): return 0.12 * (1.0 - t * 0.75) + 0.01)
		"monkey":   # ince uzun maymun kuyruğu, uçta kıvrık
			return _ctube(cap, 30, 8, func(t): return Vector3(sin(t * PI) * L * 0.08, sin(t * PI * 0.8) * L * 0.5, t * L), func(t, _a): return 0.055 * (1.0 - t * 0.5))
		"dolphin":   # uca doğru basıklaşıp yüzgece dönen
			return _ctube(cap, 23, 12, path, func(t, a): return (0.11 * (1.0 - t * 0.6) + 0.02) * (1.0 + smoothstep(0.75, 1.0, t) * 0.9 * absf(cos(a))))
		"slug":   # kalın, düzgün, kaygan dokunaç
			return _ctube(cap, 27, 12, path, func(t, _a): return 0.12 * (1.0 - t * 0.55) + 0.02)
		"bug":
			return _ctube(cap, 17, 8, path, func(t, _a): return 0.07 * (1.0 - t * 0.8) + 0.008)
		"gudo":   # On Kuyruk: kökte kalın, düzgün incelen kara kuyruk
			return _ctube(cap, 30, 12, path, func(t, _a): return 0.1 * pow(1.0 - t, 0.9) + 0.022)
		"tentacle":   # Gyūki: kökte çok kalın ahtapot kolu, uçta incelen
			return _ctube(cap, 34, 12, func(t): return Vector3(0, sin(t * PI * 0.7) * L * 0.38, t * L), func(t, _a): return 0.17 * pow(1.0 - t, 1.2) + 0.012)
	return _ctube(cap, 20, 10, path, func(t, _a): return 0.1 * (1.0 - t))


## Kuyruk borusu: daha sık halka (düzgün kıvrım) + uçta yarım küre kapak (cap(t) yarıçap çarpanı)
static func _ctube(cap: Callable, n: int, ring: int, path: Callable, rad: Callable) -> ArrayMesh:
	return tube(n, ring, path, func(t, a): return maxf(0.0005, float(rad.call(t, a)) * float(cap.call(t))))


static func _tails(m: CharacterModel, nodes: Array, kind: String, n: int, v2: bool, sty: int, col: Color, dk: Color, dark: float) -> void:
	if n <= 0:
		return
	var hp: Vector3 = _rest(m, "Hips").origin
	var L := (1.9 if v2 else 1.45) * (1.4 if kind == "tentacle" or kind == "monkey" else 1.0) * (0.55 if kind == "bug" else 1.0)
	var mesh := _tail_mesh(kind, L)
	for i in n:
		var u := 0.5 if n == 1 else float(i) / float(n - 1)
		var yaw := lerpf(-1.0, 1.0, u) * (0.25 + 0.09 * n)
		var pitch := -0.35 - 0.25 * sin(u * PI) * (1.0 if n > 2 else 0.0)
		var b := Basis(Vector3.UP, PI + yaw) * Basis(Vector3.RIGHT, pitch)
		var tm := _mat(SH_PART, sty, col, dk, dark)
		tm.set_shader_parameter("sway", L * (0.14 if kind != "tentacle" else 0.2))
		tm.set_shader_parameter("len", L)
		tm.set_shader_parameter("phase", float(i) * 1.7)
		tm.set_shader_parameter("speed", 2.2 if kind != "slug" else 1.3)
		_on(m, nodes, "Hips", mesh, Transform3D(b, hp + Vector3(0, -0.02, -0.12)), tm)
		if kind == "tentacle":   # emiciler: kolun alt yüzünde sıra sıra halkalar
			var sk := _sucker_mesh(L)
			_on(m, nodes, "Hips", sk, Transform3D(b, hp + Vector3(0, -0.02, -0.12)), tm)
		if kind == "spike":   # Isobu kuyruğunun sırtında dikenler
			var spm := _tail_spikes(L)
			_on(m, nodes, "Hips", spm, Transform3D(b, hp + Vector3(0, -0.02, -0.12)), tm)


static func _sucker_mesh(L: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var t := 0.08 + float(i) * 0.1
		var c := Vector3(0, sin(t * PI * 0.7) * L * 0.38, t * L)
		var r := (0.17 * pow(1.0 - t, 1.2) + 0.012)
		var cc := c + Vector3(0, -r * 0.95, 0)
		var rr := r * 0.42
		for k in 10:
			var a0 := TAU * k / 10.0
			var a1 := TAU * (k + 1) / 10.0
			st.set_normal(Vector3.DOWN)
			st.add_vertex(cc + Vector3(0, -0.004, 0))
			st.add_vertex(cc + Vector3(cos(a1) * rr, 0, sin(a1) * rr))
			st.add_vertex(cc + Vector3(cos(a0) * rr, 0, sin(a0) * rr))
	return st.commit()


static func _tail_spikes(L: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var t := 0.1 + float(i) * 0.12
		var c := Vector3(0, sin(t * PI * 0.6) * L * 0.42, t * L)
		var r := 0.12 * (1.0 - t * 0.75) + 0.01
		var tip := c + Vector3(0, r + 0.12 * (1.0 - t * 0.5), -0.03)
		for k in 6:
			var a0 := TAU * k / 6.0
			var a1 := TAU * (k + 1) / 6.0
			var p0 := c + Vector3(cos(a0) * 0.04, r * 0.8, sin(a0) * 0.04)
			var p1 := c + Vector3(cos(a1) * 0.04, r * 0.8, sin(a1) * 0.04)
			var nn := (p1 - p0).cross(tip - p0).normalized()
			st.set_normal(nn)
			st.add_vertex(p0)
			st.add_vertex(tip)
			st.add_vertex(p1)
	return st.commit()


# ------------------------------------------------------------------ Chōmei kanatları, Isobu kabuğu, Shukaku kum kolu
## Fū (anime): belin altından, sırt düzleminde yelpaze gibi açılan altı uzun, ince, yarı saydam turuncu chakra kanadı (üçü sağa, üçü sola),
## hızla çırpar; uçuşta onları taşır
static func _wings(m: CharacterModel, nodes: Array, v2: bool, col: Color, dk: Color, dark: float) -> void:
	var hp: Vector3 = _rest(m, "Hips").origin
	var s := 1.35 if v2 else 1.0
	for k in 6:
		var sx := -1.0 if k < 3 else 1.0
		var row := k % 3
		var wl := (1.05 - absf(row - 1) * 0.15) * s
		var ww := 0.075 * s
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 14
		for i in n:   # ince yaprak: kökte dar, ortada en geniş, uçta sivri (x boyunca)
			var u0 := float(i) / n
			var u1 := float(i + 1) / n
			var w0 := sin(pow(u0, 0.7) * PI) * ww
			var w1 := sin(pow(u1, 0.7) * PI) * ww
			var a := Vector3(sx * u0 * wl, w0, 0)
			var b := Vector3(sx * u1 * wl, w1, 0)
			var c := Vector3(sx * u1 * wl, -w1, 0)
			var d := Vector3(sx * u0 * wl, -w0, 0)
			for v in [a, b, c, a, c, d]:
				st.set_normal(Vector3.BACK)
				st.add_vertex(v)
		var wm := _mat(SH_PART, 0, col.lightened(0.15), dk, dark * 0.4)
		wm.set_shader_parameter("flap", 0.3)
		wm.set_shader_parameter("phase", float(k) * 1.1)
		wm.set_shader_parameter("strength", 0.7)
		# üst kanat yukarı-dışa, orta yatay, alt aşağı-dışa; hafif geriye yatık
		var tilt := (0.45 - row * 0.45) * sx
		var b2 := Basis(Vector3.BACK, tilt) * Basis(Vector3.UP, 0.25 * sx)
		_on(m, nodes, "Hips", st.commit(), Transform3D(b2, hp + Vector3(0.04 * sx, -0.02, -0.15)), wm)


static func _shell(m: CharacterModel, nodes: Array, v2: bool, pm: Material) -> void:
	var cp: Vector3 = _rest(m, "UpperChest").origin
	var s := 1.3 if v2 else 1.0
	for i in 7:
		var a := lerpf(-0.9, 0.9, float(i % 4) / 3.0)
		var y := 0.12 if i < 4 else -0.1
		var b := Basis(Vector3(0, 0, 1), -a * 0.6) * Basis(Vector3(1, 0, 0), -1.9)
		_on(m, nodes, "UpperChest", horn(0.2 * s, 0.05 * s, Vector3(0, 0, -0.05)), Transform3D(b, cp + Vector3(sin(a) * 0.12, y, -0.15)), pm)


## Gaara'nın yarım dönüşümü: kola sarılan topak topak kum zırh, elde dört dev kum pençe
static func _sand_arm(m: CharacterModel, nodes: Array, sd: String, big: bool, pm: Material) -> void:
	var ua: Vector3 = _rest(m, sd + "UpperArm").origin
	var la: Vector3 = _rest(m, sd + "LowerArm").origin
	var hd: Vector3 = _rest(m, sd + "Hand").origin
	var g := 1.25 if big else 1.0
	for seg in [[sd + "UpperArm", ua, la, 0.085], [sd + "LowerArm", la, hd, 0.1]]:
		var a: Vector3 = seg[1]
		var b: Vector3 = seg[2]
		var r0: float = float(seg[3]) * g
		var mesh := tube(10, 12, func(t): return a.lerp(b, t), func(t, aa): return r0 * (1.0 + 0.3 * t) * (1.0 + 0.07 * sin(aa * 3.0 + t * 9.0) + 0.05 * sin(t * 19.0)))
		_on(m, nodes, String(seg[0]), mesh, Transform3D.IDENTITY, pm)
	# pençe: el kemiğine, bileğin yönünde dört kıvrık parmak
	var dirv := (hd - la).normalized()
	var side := dirv.cross(Vector3.FORWARD).normalized()
	for i in 4:
		var off := side * lerpf(-0.06, 0.06, float(i) / 3.0) * g
		var bend := Vector3.FORWARD * 0.08 * g
		var cm := tube(8, 8, func(t): return dirv * t * 0.17 * g + bend * t * t, func(t, _a): return 0.032 * g * (1.0 - t * 0.85) + 0.004)
		_on(m, nodes, sd + "Hand", cm, Transform3D(Basis.IDENTITY, hd + off + dirv * 0.02), pm)


# ------------------------------------------------------------------ canavara özgü parçacıklar
static func _particles(m: CharacterModel, nodes: Array, sty: int, col: Color, v2: bool) -> void:
	var hp: Vector3 = _rest(m, "Hips").origin
	var ps := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	sm.radial_segments = 6
	sm.rings = 3
	ps.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.vertex_color_use_as_albedo = true
	ps.material_override = mt
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ps.emission_box_extents = Vector3(0.25, 0.7, 0.15)
	ps.amount = 18 if v2 else 12
	ps.lifetime = 1.1
	ps.local_coords = false
	ps.direction = Vector3.UP
	ps.spread = 20.0
	ps.gravity = Vector3(0, 1.2, 0)
	ps.initial_velocity_min = 0.4
	ps.initial_velocity_max = 1.2
	ps.scale_amount_min = 0.5
	ps.scale_amount_max = 1.2
	var cr := Gradient.new()
	match sty:
		0, 9:   # chakra kabarcıkları
			cr.set_color(0, Color(col.lightened(0.3), 0.9))
			cr.set_color(1, Color(col, 0.0))
		1:   # mavi alev kıvılcımı
			cr.set_color(0, Color(0.8, 0.9, 1.0, 0.9))
			cr.set_color(1, Color(0.1, 0.3, 1.0, 0.0))
			ps.initial_velocity_max = 2.4
		2:   # buhar
			cr.set_color(0, Color(1, 1, 1, 0.5))
			cr.set_color(1, Color(1, 1, 1, 0.0))
			ps.scale_amount_max = 2.6
			ps.lifetime = 1.6
		3:   # lav közleri
			cr.set_color(0, Color(1.0, 0.8, 0.3, 1.0))
			cr.set_color(1, Color(0.6, 0.1, 0.0, 0.0))
			ps.gravity = Vector3(0, -2.0, 0)
			ps.initial_velocity_max = 2.0
		4:   # sümük damlaları
			cr.set_color(0, Color(0.95, 0.96, 0.85, 0.85))
			cr.set_color(1, Color(0.9, 0.9, 0.8, 0.0))
			ps.gravity = Vector3(0, -5.0, 0)
			ps.direction = Vector3.DOWN
		5:   # yeşil ışık tozu
			cr.set_color(0, Color(0.7, 1.0, 0.7, 0.9))
			cr.set_color(1, Color(0.2, 0.8, 0.4, 0.0))
			sm.radius = 0.02
			sm.height = 0.04
		6:   # mürekkep damlası
			cr.set_color(0, Color(0.5, 0.1, 0.35, 0.9))
			cr.set_color(1, Color(0.2, 0.0, 0.15, 0.0))
			ps.gravity = Vector3(0, -3.0, 0)
		7:   # mercan pulcukları
			cr.set_color(0, Color(0.85, 0.8, 0.85, 0.8))
			cr.set_color(1, Color(0.6, 0.7, 0.8, 0.0))
		_:   # kum taneleri
			cr.set_color(0, Color(0.85, 0.72, 0.5, 1.0))
			cr.set_color(1, Color(0.7, 0.6, 0.4, 0.0))
			ps.gravity = Vector3(0, -6.0, 0)
			sm.radius = 0.015
			sm.height = 0.03
			ps.amount = 26
	ps.color_ramp = cr
	var ba: BoneAttachment3D = m._attach("Hips", Transform3D(Basis.IDENTITY, hp + Vector3(0, 0.2, 0)))
	ba.get_child(0).add_child(ps)
	nodes.append(ps)


# ------------------------------------------------------------------ Kurama Sürüm 2: kemik iskelet (anime altı kuyruk formu)
## ref (kullanıcı yarakovic.png, Naruto'nun altı kuyruk formu): kara-kızıl bedenin ÜSTÜNDE krem rengi, koyu kenar çizgili kemikler —
## yuvarlak kafa kubbesi + uzun tilki burnu, tepe sırtı, göz çukurları, dişli üst ve alt çene; omurga dikenleri, göğsü saran
## kaburgalar; iki ucu eklem topuzlu kol ve bacak kemikleri (ön kol ve baldırda çift kemik); elde pençe kemikleri
const BONE_COL := Color(0.95, 0.91, 0.8)
const BONE_LINE := Color(0.22, 0.04, 0.02)


static func _bone_mat(top := false) -> ShaderMaterial:
	# top: kol / bacak kemikleri (gövdeden uzakta, örtü daha kalın) daha çok derinlik payı alır
	var sh: Shader = load("res://shaders/cloak_bone.gdshader")
	var bm := ShaderMaterial.new()
	bm.shader = sh
	bm.set_shader_parameter("bias", 0.19 if top else 0.13)
	var ol := ShaderMaterial.new()   # anime kenar çizgisi: dışa şişirilmiş, ön yüzü kesilmiş kopya
	ol.shader = load("res://shaders/cloak_bone_line.gdshader")
	ol.set_shader_parameter("outline", true)
	ol.set_shader_parameter("bias", 0.19 if top else 0.13)
	bm.next_pass = ol
	return bm


## Uzun kemik: ince gövde, iki ucunda iki loblu eklem topuzu
static func _long_bone(a: Vector3, b: Vector3, r: float) -> ArrayMesh:
	return tube(14, 10, func(t): return a.lerp(b, t), func(t, an):
		var e := smoothstep(0.62, 1.0, absf(t * 2.0 - 1.0))
		return r * (0.5 + 0.5 * e) * (1.0 + 0.28 * e * cos(an * 2.0)))


static func _limb(m: CharacterModel, nodes: Array, bone: String, a: Vector3, b: Vector3, r: float, bm: Material, twin := false) -> void:
	if not twin:
		_on(m, nodes, bone, _long_bone(a, b, r), Transform3D.IDENTITY, bm)
		return
	var d := (b - a).normalized()
	var side := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.UP).normalized() * r * 0.7
	_on(m, nodes, bone, _long_bone(a + side, b + side * 0.6, r * 0.75), Transform3D.IDENTITY, bm)
	_on(m, nodes, bone, _long_bone(a - side, b - side * 0.6, r * 0.62), Transform3D.IDENTITY, bm)


static func _cone(base: Vector3, tip: Vector3, r: float) -> ArrayMesh:
	return tube(4, 6, func(t): return base.lerp(tip, t), func(t, _a): return r * (1.0 - t) + 0.001)


static func _skeleton(m: CharacterModel, nodes: Array) -> void:
	var bm := _bone_mat()
	var tb := _bone_mat(true)
	var dm := ShaderMaterial.new()   # göz çukuru / burun deliği: kafatasının biraz önünde koyu
	dm.shader = load("res://shaders/cloak_bone.gdshader")
	dm.set_shader_parameter("col", Color(0.08, 0.0, 0.0))
	dm.set_shader_parameter("bias", 0.145)
	var hc: Vector3 = m._head_center()
	var ks := Transform3D(Basis().scaled(Vector3.ONE * 0.8), hc * 0.2)   # kafatası incelen başa oranlı (hc etrafında küçültme)
	# kafatası: arkada yuvarlak kubbe, öne uzayan basık tilki burnu
	var sk := tube(18, 14, func(t): return hc + Vector3(0, 0.06 - t * 0.09, -0.07 + t * 0.42),
		func(t, an):
			var dome := sqrt(maxf(0.0, 1.0 - pow((t - 0.2) / 0.24, 2.0)))
			var snout := 0.065 * (1.0 - smoothstep(0.35, 1.0, t) * 0.55)
			return maxf(0.18 * dome, snout) * (1.0 + 0.12 * absf(sin(an))) + 0.004, 1.0, 0.82)
	_on(m, nodes, "Head", sk, ks, bm)
	# tepe sırtı (kafa kubbesinden buruna inen çıkıntı)
	_on(m, nodes, "Head", tube(10, 6, func(t): return hc + Vector3(0, 0.175 - t * 0.16, -0.07 + t * 0.34), func(t, _a): return 0.018 * (1.0 - t * 0.6)), ks, bm)
	# göz çukurları (öne-yana bakan koyu oyuklar) + elmacık kemikleri
	for sx in [-1.0, 1.0]:
		var eye := SphereMesh.new()
		eye.radius = 0.04
		eye.height = 0.06
		_on(m, nodes, "Head", eye, ks * Transform3D(Basis(Vector3.UP, 0.5 * sx).scaled(Vector3(1.0, 0.75, 0.45)), hc + Vector3(0.075 * sx, 0.06, 0.12)), dm)
		_on(m, nodes, "Head", tube(8, 6, func(t): return hc + Vector3((0.11 - t * 0.04) * sx, 0.0 - sin(t * PI) * 0.015, 0.02 + t * 0.16), func(_t, _a): return 0.014), ks, bm)
		var nos := SphereMesh.new()
		nos.radius = 0.012
		nos.height = 0.016
		_on(m, nodes, "Head", nos, ks * Transform3D(Basis(), hc + Vector3(0.016 * sx, -0.015, 0.345)), dm)
	# alt çene (hafif açık) + iki sıra sivri diş
	var jaw := tube(12, 8, func(t): return hc + Vector3(0, -0.085 - t * 0.04, -0.02 + t * 0.34), func(t, _a): return 0.045 * (1.0 - t * 0.55) + 0.008, 1.7, 0.5)
	_on(m, nodes, "Head", jaw, ks, bm)
	for i in 6:
		var u := 0.12 + float(i) * 0.04
		for sx in [-1.0, 1.0]:
			var w: float = (0.055 - float(i) * 0.005) * sx
			var top: Vector3 = hc + Vector3(w, -0.055 - float(i) * 0.012, u + 0.06)
			_on(m, nodes, "Head", _cone(top, top + Vector3(0, -0.035, 0.004), 0.01), ks, bm)
			var bot: Vector3 = hc + Vector3(w * 0.9, -0.105 - float(i) * 0.009, u + 0.04)
			_on(m, nodes, "Head", _cone(bot, bot + Vector3(0, 0.03, 0.004), 0.009), ks, bm)
	_body_bones(m, nodes, bm, tb)


## Sürüm 2 gövde kemikleri (omurga, kaburga, kol-bacak, pençe): koyu son seviyede Shukaku dışında HER canavarda (2026-12-08 kullanıcı:
## "animede Sürüm 2'de koyu kırmızı-siyah olunca kemikli oluyor, hepsinde olsun; Shukaku'da yok"). Kafatası yalnız Kurama'da (tilki);
## diğerleri kendi Sürüm 2 yüzüyle (_v2_face).
static func _body_bones(m: CharacterModel, nodes: Array, bm: Material = null, tb: Material = null) -> void:
	if bm == null:
		bm = _bone_mat()
	if tb == null:
		tb = _bone_mat(true)
	# omurga: sırtta boğum boğum, her omurda geriye-yukarı diken
	var bones := ["Neck", "UpperChest", "Chest", "Spine", "Hips"]
	for i in bones.size() - 1:
		var a: Vector3 = _rest(m, bones[i]).origin + Vector3(0, 0, -0.24)
		var b: Vector3 = _rest(m, bones[i + 1]).origin + Vector3(0, 0, -0.24)
		for k in 3:
			var q := a.lerp(b, float(k) / 3.0)
			var vt := SphereMesh.new()
			vt.radius = 0.04
			vt.height = 0.05
			_on(m, nodes, String(bones[i]), vt, Transform3D(Basis().scaled(Vector3(1.3, 0.8, 1.0)), q), bm)
			_on(m, nodes, String(bones[i]), _cone(q, q + Vector3(0, 0.04, -0.07), 0.018), Transform3D.IDENTITY, bm)
	# kaburgalar: omurgadan öne kıvrılan, aşağı doğru kısalan yaylar; önde göğüs kemiğine kadar
	var cc: Vector3 = _rest(m, "UpperChest").origin
	for i in 6:
		var y := 0.1 - i * 0.05
		var rr := 0.29 - absf(i - 1.5) * 0.018
		var reach := 2.6 - float(i) * 0.12
		for sx in [-1.0, 1.0]:
			var rib := tube(14, 6, func(t): return cc + Vector3(sin(t * reach) * rr * sx, y - sin(t * PI) * 0.03 - t * 0.04, -cos(t * reach) * rr * 0.82),
				func(t, _a): return 0.02 * (1.0 - t * 0.35))
			_on(m, nodes, "UpperChest", rib, Transform3D.IDENTITY, bm)
	_on(m, nodes, "UpperChest", tube(8, 6, func(t): return cc + Vector3(0, 0.1 - t * 0.28, 0.24 - t * 0.02), func(_t, _a): return 0.022), Transform3D.IDENTITY, bm)
	# kol ve bacak kemikleri + pençe kemikleri
	for sd in ["Left", "Right"]:
		var ua: Vector3 = _rest(m, sd + "UpperArm").origin
		var la: Vector3 = _rest(m, sd + "LowerArm").origin
		var hd: Vector3 = _rest(m, sd + "Hand").origin
		_limb(m, nodes, sd + "UpperArm", ua, la, 0.05, tb)
		_limb(m, nodes, sd + "LowerArm", la, hd, 0.045, tb, true)
		var dv := (hd - la).normalized()
		var sv := dv.cross(Vector3.FORWARD).normalized()
		for f in 4:
			var o := sv * lerpf(-0.045, 0.045, float(f) / 3.0)
			var base := hd + o + dv * 0.02
			var claw := tube(8, 6, func(t): return base + dv * t * 0.16 + Vector3.FORWARD * 0.05 * t * t + Vector3.DOWN * 0.03 * t * t, func(t, _a): return 0.016 * (1.0 - t * 0.85) + 0.002)
			_on(m, nodes, sd + "Hand", claw, Transform3D.IDENTITY, tb)
		var ul: Vector3 = _rest(m, sd + "UpperLeg").origin
		var ll: Vector3 = _rest(m, sd + "LowerLeg").origin
		var ft: Vector3 = _rest(m, sd + "Foot").origin
		_limb(m, nodes, sd + "UpperLeg", ul, ll, 0.062, tb)
		_limb(m, nodes, sd + "LowerLeg", ll, ft, 0.052, tb, true)
