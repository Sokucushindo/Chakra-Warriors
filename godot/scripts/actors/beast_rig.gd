class_name BeastRig
extends Node3D
## Kuyruklu canavar iskeleti: ayrı parçalar (gövde, göğüs, baş, çene, kollar, bacaklar, kuyruk zincirleri)
## prosedürel animasyonla oynar: nefes, yürüyüş, kuyruk dalgası, kükreme, pençe, tepme, kuyruk süpürme, top şarjı, diz çökme.
## Model "tasarım birimi"nde kurulur (D = 10 birim boy) ve gerçek boya ölçeklenir. İleri yön -Z.

const D := 10.0

var id = ""
var height_m = 50.0
var hips: Node3D          # gövde kökü (her şey buna bağlı)
var chest: Node3D
var head: Node3D
var jaw: Node3D
var mouth: Node3D         # top/nefes çıkış noktası (başın içinde)
var arms: Array = []      # [{"sh": omuz, "el": dirsek, "side": ±1}]
var legs: Array = []      # [{"hip": kalça, "kn": diz, "side": ±1, "front": bool}]
var tails: Array = []     # her kuyruk: [segment Node3D...]
var jaw_close := 0.0      # beklerken çeneyi bu kadar kapalı tut (Kurama: dişleri görünen kapalı sırıtış)
var eye_slots: Array = []  # [{parent, pos, size, rot}] — Sharingan kontrolünde gözün üstüne desen (set_sharingan)
var _shari: Array = []
var tail_curl := -0.05     # segment başına sabit eğim (radyan): negatif yukarı kıvırır, pozitif aşağı sarkıtır
var tail_cfg: Array = []  # her kuyruk: {"yaw","pitch","len","amp"}
var weak_points: Array = []   # mühür noktaları (Node3D)
var bl_ap: AnimationPlayer = null   # Blender modelli canavar (BeastBL): hareketler glb'den, iskelet noktaları kemiklere iliştirili
var bl_sk: Skeleton3D = null
var _bl_act := ""
var _bl_ph := 0.0
var colliders: Array = []
var glow_mat: StandardMaterial3D
var t = 0.0
var move_speed = 0.0      # 0..1 yürüyüş
var action = ""           # roar, swipe_l, swipe_r, stomp, tail, ball, kneel, charge, leap, bite, slam
var action_t = 0.0
var action_dur = 1.0
var quadruped = false
var upright = true
var hips_base = -1e9
# hareket durumu (TailedBeast / BeastCloak ayarlar): koşu, savaş duruşu, hedefe bakış, havada
var run := 0.0            # 0..1 koşu/dörtnal (yumuşatılmış)
var run_target := 0.0
var aggro := false        # savaş duruşu: alçak, kamburlaşmış, kuyruk kamçılar, baş hedefe döner
var stance := 0.0
var look_yaw := 0.0       # başın hedefe dönüşü (radyan, gövdeye göre)
var airborne := false     # oyuncu tam dönüşümde zıplarken
var gp := 0.0             # adım fazı
var _last_step := 0
var air_s := 0.0           # yumuşatılmış havada olma (0..1)
# bekleme ara hareketleri (etrafa bakınma, silkinme, hırlama, pençe, esneme)
var fid := ""
var fid_t := 0.0
var fid_dur := 1.0
var fid_wait := 3.0
var fid_side := 1.0


func design_scale() -> float:
	return height_m / D


## Eylem başlat (süre saniye). Animasyon _process'te uygulanır.
func play_action(a: String, dur: float) -> void:
	action = a
	action_t = 0.0
	action_dur = maxf(0.05, dur)


func action_k() -> float:
	return clampf(action_t / action_dur, 0.0, 1.0)


func mouth_pos() -> Vector3:
	return mouth.global_position if mouth else global_position + Vector3.UP * height_m * 0.8


# ------------------------------------------------------------------ kurulum yardımcıları
func _pivot(parent: Node3D, pos: Vector3, nm := "") -> Node3D:
	var n = Node3D.new()
	n.name = nm if nm != "" else "p"
	n.position = pos
	parent.add_child(n)
	return n


func _mesh(parent: Node3D, mb: MB, mat: Material = null) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.mesh = mb.build(mat if mat else LazyFx.g("Props").toon())
	parent.add_child(mi)
	return mi


## İki nokta arası incelen uzuv (silindir + eklem küreleri)
static func limb(mb: MB, a: Vector3, b: Vector3, ra: float, rb: float, col: Color, seg := 10) -> void:
	# pürüzsüz, kas şişkinlikli tüp (Loft) — eski silindir yığını yerine
	if (b - a).length() < 0.001:
		return
	LazyFx.g("Loft").limb(mb, a, b, ra, rb, col, maxi(seg, 12))


## Pençe/tırnak: uca doğru sivri koni
static func claw(mb: MB, base: Vector3, dir: Vector3, length: float, r: float, col: Color) -> void:
	var d = dir.normalized()
	var bend = d.cross(Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.UP).normalized()
	LazyFx.g("Loft").tube(mb, [base, base + d * length * 0.55 + bend * length * 0.06, base + d * length], [r, r * 0.55, r * 0.06], col, 8, 2, true, false)


## Göz: parlayan (ışıksız) badem göz + bebek
func _eye(parent: Node3D, pos: Vector3, size: Vector3, iris: Color, pupil: Color, rot := Vector3.ZERO, slit := true) -> void:
	eye_slots.append({"parent": parent, "pos": pos, "size": size, "rot": rot, "front": 0.53})   # küre önü 0.5, bebek 0.52
	var mb = MB.new()
	mb.add("sphere", pos, size, iris, rot, 10)
	if slit:
		mb.add("box", pos + Vector3(0, 0, -size.z * 0.42), Vector3(size.x * 0.12, size.y * 0.9, size.z * 0.2), pupil, rot)
	else:
		mb.add("sphere", pos + Vector3(0, 0, -size.z * 0.4), size * Vector3(0.35, 0.45, 0.3), pupil, rot, 8)
	var mi = MeshInstance3D.new()
	mi.mesh = mb.build(null)
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	parent.add_child(mi)


## Sharingan kontrolü (kanon: Obito / Madara canavarı Sharingan'la yönetince canavarın gözleri Sharingan olur):
## her gözün önüne kırmızı iris + siyah bebek + bebeği çevreleyen üç tomoe (virgül: baş + incelen kuyruk)
func set_sharingan(on: bool) -> void:
	for n in _shari:
		if is_instance_valid(n):
			n.queue_free()
	_shari.clear()
	if not on:
		return
	var red = Color(0.82, 0.03, 0.04)
	var blk = Color(0.03, 0.02, 0.02)
	for e in eye_slots:
		var par: Node3D = e["parent"]
		if not is_instance_valid(par):
			continue
		var sz: Vector3 = e["size"]
		var rot: Vector3 = e["rot"]
		var B = Basis.from_euler(rot * PI / 180.0)
		var fwd = B * Vector3(0, 0, -1)
		var ax = B * Vector3(1, 0, 0)
		var ay = B * Vector3(0, 1, 0)
		var rad = minf(sz.x, sz.y) * 0.42   # iris yarıçapı: gözün kısa ekseni (badem gözde taşmasın)
		var c: Vector3 = e["pos"] + fwd * sz.z * (float(e.get("front", 0.53)) - 0.02)   # gözün en ön yüzeyinin hemen önü
		var mb = MB.new()
		mb.add("sphere", c, Vector3(rad * 2.0, rad * 2.0, sz.z * 0.12), red, rot, 16)
		var f2 = c + fwd * sz.z * 0.05
		mb.add("sphere", f2, Vector3(rad * 0.42, rad * 0.42, sz.z * 0.06), blk, rot, 10)   # bebek
		for k in 3:
			var a = deg_to_rad(90.0 + k * 120.0)
			var rr = rad * 0.58
			var hp = f2 + (ax * cos(a) + ay * sin(a)) * rr
			mb.add("sphere", hp, Vector3(rad * 0.3, rad * 0.3, sz.z * 0.05), blk, rot, 8)   # tomoe başı
			for t in 3:   # saat yönünde incelen kuyruk
				var a2 = a - deg_to_rad(16.0 + t * 13.0)
				var tp = f2 + (ax * cos(a2) + ay * sin(a2)) * (rr + rad * 0.04 * t)
				var w = rad * (0.22 - t * 0.06)
				mb.add("sphere", tp, Vector3(w, w, sz.z * 0.05), blk, rot, 6)
		var mi = MeshInstance3D.new()
		mi.mesh = mb.build(null)
		var m = StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = m
		par.add_child(mi)
		_shari.append(mi)


## Kuyruk zinciri: segment başına ayrı pivot (dalga animasyonu için)
func _tail(base: Node3D, yaw_deg: float, pitch_deg: float, n: int, length: float, r0: float, r_mid: float, col: Color, tip: Color, style := "fur") -> void:
	var root = _pivot(base, Vector3.ZERO, "tail")
	root.rotation = Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), 0)
	var segs = []
	var parent = root
	var seg_len = length / n
	for i in n:
		var k = float(i) / max(1, n - 1)
		var piv = _pivot(parent, Vector3(0, 0, seg_len) if i > 0 else Vector3.ZERO, "s%d" % i)
		var mb = MB.new()
		var r = lerpf(r0, r_mid, sin(minf(1.0, k * 1.6) * PI * 0.5)) * (1.0 - pow(k, 3.0) * 0.85)
		var c = col.lerp(tip, smoothstep(0.55, 1.0, k))
		match style:
			"fur":  # kabarık kuyruk: pürüzsüz tüp + uca doğru açık renk + tüy uçları
				var kn = minf(1.0, float(i + 1) / max(1, n - 1))   # son segmentte 1'i aşıp negatif yarıçap veriyordu (uçta balon)
				var rn = maxf(r0 * 0.06, lerpf(r0, r_mid, sin(minf(1.0, kn * 1.6) * PI * 0.5)) * (1.0 - pow(kn, 3.0) * 0.85) * (0.15 if i == n - 1 else 1.0))
				var cn = col.lerp(tip, smoothstep(0.55, 1.0, kn))
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.15), Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len * 1.15)], [r * 1.05, (r + rn) * 0.55 * 1.1, rn * 1.0], [c, c.lerp(cn, 0.5), cn], 14, 2, true, true)
				for f in (3 if i < n - 2 else 0):
					var fa = TAU * f / 3.0 + i
					claw(mb, Vector3(cos(fa) * r * 0.8, sin(fa) * r * 0.8, seg_len * 0.6), Vector3(cos(fa) * 0.6, sin(fa) * 0.6, 1.0), r * 0.9, r * 0.35, c.lerp(cn, 0.5))
			"sleek":  # pürüzsüz, kalın, sivri uçlu kuyruk (tüy dikeni yok)
				var kn2 = minf(1.0, float(i + 1) / max(1, n - 1))
				var rn2 = maxf(r0 * 0.05, lerpf(r0, r_mid, sin(minf(1.0, kn2 * 1.6) * PI * 0.5)) * (1.0 - pow(kn2, 2.2) * 0.9) * (0.12 if i == n - 1 else 1.0))
				var cn2 = col.lerp(tip, smoothstep(0.6, 1.0, kn2))
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.15), Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len * 1.15)], [r, (r + rn2) * 0.52, rn2], [c, c.lerp(cn2, 0.5), cn2], 14, 2, true, true)
			"sand":
				var ink = Color(0.14, 0.18, 0.46)
				var fn = func(tt: float, a: float, _d: Vector3) -> Color:
					var w = sin((tt + i) * PI * 2.0 + sin(a * 3.0) * 0.6)
					return c if w > -2.0 else ink   # köşe rengi desen lekeli görünüyordu: düz renk, desen pullarda
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.2), Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len * 1.2)], [r, r * 0.98, r * 0.92], c, 14, 3, true, true, fn)
				# üst üste binen sivri kum pulları (yaprak gibi geriye bakan plakalar, lacivert kenarlı)
				for pk in 9:
					var ang = lerpf(-2.7, 2.7, pk / 8.0) + (0.3 if i % 2 == 1 else 0.0)
					var nrm = Vector3(sin(ang), cos(ang), 0)
					var pb = Basis(Vector3.FORWARD, -ang) * Basis(Vector3.RIGHT, deg_to_rad(-12))
					var lb = pb * Basis(Vector3.RIGHT, deg_to_rad(80))
					mb.add_xf("cone", Transform3D(lb * Basis.from_scale(Vector3(r * 0.85, seg_len * 1.25, r * 0.22)), nrm * r * 0.92 + Vector3(0, 0, seg_len * 0.55)), c.lightened(0.05), 8)   # büyük örtüşen yaprak pul
					mb.add_xf("cone", Transform3D(lb * Basis.from_scale(Vector3(r * 0.32, seg_len * 0.55, r * 0.1)), nrm * r * 1.06 + Vector3(0, 0, seg_len * 0.55)), ink, 5)   # pulun lacivert fırça izi
			"shrimp":  # karides kuyruğu: üstte gri zırh plakası + iki yanda diken, altta kırmızı boğumlu et
				var fr = Color(0.55, 0.13, 0.15)
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.05), Vector3(0, 0, seg_len * 0.55), Vector3(0, 0, seg_len * 1.05)], [r * 0.95, r * 1.04, r * 0.9], c, 12, 2, true, true,
					func(_t: float, aa: float, _d: Vector3) -> Color: return fr.darkened(0.15 * _t) if sin(aa) < -0.25 else c)
				mb.add_xf("sphere", Transform3D(Basis.from_scale(Vector3(r * 1.25, r * 0.55, seg_len * 0.62)), Vector3(0, r * 0.62, seg_len * 0.55)), c.lightened(0.06), 10)   # sırt plakası
				for sv in [-1.0, 1.0]:
					claw(mb, Vector3(sv * r * 1.05, r * 0.3, seg_len * 0.7), Vector3(sv, 0.35, 0.6).normalized(), r * 1.1, r * 0.3, c.lightened(0.1))
				claw(mb, Vector3(0, r * 1.05, seg_len * 0.75), Vector3(0, 0.8, 0.6).normalized(), r * 0.9, r * 0.25, c.lightened(0.1))
			"spike":  # dikenli maymun kuyruğu
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.2), Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len * 1.2)], [r, r * 0.97, r * 0.9], c, 12, 2, true, true)
				# bej kemik plaka + koyu uç (Son Gokū kuyruk dikenleri)
				var pdir = Vector3(0, 1, 0.75).normalized()
				var pb = Vector3(0, r * 0.75, seg_len * 0.35)
				claw(mb, pb, pdir, r * 1.25, r * 0.45, Color(0.86, 0.76, 0.58))
				claw(mb, pb + pdir * r * 0.95, pdir, r * 0.5, r * 0.17, Color(0.12, 0.08, 0.06))
			"tentacle":  # ahtapot kolu + vantuz
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.2), Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len * 1.2)], [r, r * 0.97, r * 0.9], c, 12, 2, true, true)
				for v in 2:   # iki sıra beyaz halka vantuz (alt yüz): dış halka açık, içi koyu çukur
					var vx = r * 0.42 * (1.0 if v == 0 else -1.0)
					var vp = Vector3(vx, -r * 0.82, seg_len * (0.25 + v * 0.5))
					var vs = r * 0.62
					mb.add("sphere", vp, Vector3(vs, vs * 0.32, vs), Color(0.93, 0.9, 0.88), Vector3(0, 0, -25 if v == 0 else 25), 10)
					mb.add("sphere", vp + Vector3(0, -vs * 0.12, 0), Vector3(vs * 0.55, vs * 0.3, vs * 0.55), c.darkened(0.25), Vector3(0, 0, -25 if v == 0 else 25), 8)
			"slug":  # kalın pürüzsüz sümüklü kuyruk: uca doğru yassılaşıp kaşık gibi genişler, sarkan damlalar
				var fl = smoothstep(0.55, 1.0, k)   # uçta yassılaşma
				var rr = maxf(r, r0 * 0.55) * (1.0 + fl * 0.5)
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.2), Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len * 1.2)], [Vector2(rr, rr * (1.0 - fl * 0.65)), Vector2(rr, rr * (1.0 - fl * 0.65)), Vector2(rr * (0.9 if i < n - 1 else 0.5), rr * (1.0 - fl * 0.7))], c, 14, 2, true, true)
				if i % 2 == 1:
					var dl = r0 * 0.9
					LazyFx.g("Loft").tube(mb, [Vector3(rr * 0.3, -rr * 0.8, seg_len * 0.4), Vector3(rr * 0.32, -rr * 0.8 - dl * 0.6, seg_len * 0.45), Vector3(rr * 0.3, -rr * 0.8 - dl, seg_len * 0.45)], [r0 * 0.14, r0 * 0.07, r0 * 0.11], c, 6, 2)
			"wing":  # böcek kanadı: ince yarı saydam yaprak (tek parça, ilk segmentte)
				if i == 0:   # yaprak kanat: uzun sivri yaprak, kalın açık yeşil orta damar + yanlara çatallanan ince damarlar (tip = damar rengi)
					var lp: Array = []
					var lr: Array = []
					for q in 7:
						var u = q / 6.0
						lp.append(Vector3(0, 0, length * u))
						lr.append(Vector2(maxf(0.05, r_mid * sin(pow(u, 0.75) * PI) * (1.0 - u * 0.25)), 0.05))
					LazyFx.g("Loft").tube(mb, lp, lr, [c.darkened(0.25), c, c, c.lightened(0.08), c, c.darkened(0.1), c.darkened(0.3)], 10, 3, true, true)
					LazyFx.g("Loft").tube(mb, [Vector3(0, 0.07, 0), Vector3(0, 0.07, length * 0.5), Vector3(0, 0.06, length * 0.98)], [Vector2(0.16, 0.06), Vector2(0.11, 0.05), Vector2(0.03, 0.03)], tip, 6, 3)
					for q in 6:
						var u = 0.15 + q * 0.13
						var wd = r_mid * sin(pow(u, 0.75) * PI) * (1.0 - u * 0.25)
						for sv in [-1.0, 1.0]:
							LazyFx.g("Loft").tube(mb, [Vector3(0, 0.07, length * u), Vector3(sv * wd * 0.5, 0.07, length * (u + 0.06)), Vector3(sv * wd * 0.92, 0.07, length * (u + 0.1))], [0.05, 0.035, 0.015], tip.darkened(0.15), 5, 2)
			"flame":  # alev kuyruğu: gövde + her segmentte dışa savrulan alev dilleri, açık mavi/koyu
				LazyFx.g("Loft").tube(mb, [Vector3(0, 0, -seg_len * 0.2), Vector3(0, 0, seg_len * 0.5), Vector3(0, 0, seg_len * 1.2)], [r, r * 0.97, r * 0.9], c, 12, 2, true, true)
				for f in 4:
					var fa = TAU * f / 4.0 + i * 0.9
					var fd = Vector3(cos(fa), sin(fa), 0.9).normalized()
					var fl2 = r * 1.1
					LazyFx.g("Loft").tube(mb, [Vector3(cos(fa), sin(fa), 0) * r * 0.8 + Vector3(0, 0, seg_len * 0.4), Vector3(cos(fa), sin(fa), 0) * r * 0.8 + fd * fl2 * 0.5 + Vector3(0, 0, seg_len * 0.4), Vector3(cos(fa), sin(fa), 0) * r * 0.8 + fd * fl2 + Vector3(0, 0, seg_len * 0.8)], [r * 0.3, r * 0.18, 0.02], c.lerp(tip, 0.4) if f % 2 == 0 else Color(0.02, 0.02, 0.06), 6, 2, false, false)
		if not mb.is_empty():
			if style == "wing":
				var wm = StandardMaterial3D.new()
				wm.vertex_color_use_as_albedo = true
				wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				wm.albedo_color = Color(1, 1, 1, 0.92)
				wm.cull_mode = BaseMaterial3D.CULL_DISABLED
				wm.emission_enabled = true
				wm.emission = Color(1.0, 0.5, 0.1) * 0.25
				_mesh(piv, mb, wm)
			else:
				_mesh(piv, mb)
		segs.append(piv)
		parent = piv
		if style == "wing":
			break
	tails.append(segs)
	tail_cfg.append({"yaw": deg_to_rad(yaw_deg), "pitch": deg_to_rad(pitch_deg), "amp": 0.16 if style != "wing" else 0.35, "phase": randf() * TAU, "style": style, "root": root})


## Tırmanma çarpıştırıcısı (dünya katmanı 1): oyuncu üstünde koşabilir / duvar koşusu yapabilir.
## Ölçekli düğüm altında fizik güvenilir değil: işaretçi parçaya bağlı, gövde üst düzeyde ve ölçeksiz, her fizik karesinde işaretçiyi izler.
func _collider(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var mk = _pivot(parent, pos, "carpisma")
	mk.set_meta("size", size)
	colliders.append(mk)


## Model ölçeklendikten sonra çağrılır: gerçek boyutlu, ölçeksiz, üst düzey gövdeler kurar.
## (Ölçekli düğüm altında ve her karede ışınlanan gövdelerden karakter geçip düşüyor: gövde yalnızca
## işaretçi belirgin hareket edince yeniden konumlanır.)
func finalize_colliders() -> void:
	var s = design_scale()
	for mk in colliders:
		var b = AnimatableBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 2
		b.top_level = true
		b.sync_to_physics = true
		var cs = CollisionShape3D.new()
		var bx = BoxShape3D.new()
		bx.size = (mk.get_meta("size") as Vector3) * s
		cs.shape = bx
		b.add_child(cs)
		mk.add_child(b)
		mk.set_meta("body", b)
		mk.set_meta("last", Transform3D())


func remove_colliders() -> void:
	for mk in colliders:
		if mk.has_meta("body") and is_instance_valid(mk.get_meta("body")):
			mk.get_meta("body").queue_free()
	colliders.clear()


func _physics_process(_dt: float) -> void:
	for mk in colliders:
		var b = (mk.get_meta("body") if mk.has_meta("body") else null)
		if b == null or not is_instance_valid(b) or not mk.is_inside_tree():
			continue
		var want = Transform3D(mk.global_transform.basis.orthonormalized(), mk.global_position)
		var last: Transform3D = mk.get_meta("last")
		if want.origin.distance_to(last.origin) > 0.01 or want.basis.z.dot(last.basis.z) < 0.99999:
			b.global_transform = want
			mk.set_meta("last", want)


func _weak(parent: Node3D, pos: Vector3) -> void:
	var n = _pivot(parent, pos, "weak")
	var mb = MB.new()
	mb.add("torus", Vector3.ZERO, Vector3(0.9, 0.9, 0.9), Color(1.0, 0.95, 0.6), Vector3(90, 0, 0), 16)
	mb.add("sphere", Vector3.ZERO, Vector3(0.35, 0.35, 0.35), Color(1.0, 0.85, 0.3), Vector3.ZERO, 8)
	var mi = MeshInstance3D.new()
	mi.mesh = mb.build(null)
	var m = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.3)
	m.no_depth_test = false
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	n.visible = false   # 2026-12-08 kullanıcı: alındaki sarı halka ne? -> yalnız canavar boyun eğince görünür (TailedBeast._subdue)
	weak_points.append(n)


## Mühür noktalarını göster/gizle (canavar sersemleyince belirginleşir)
func show_weak(on: bool) -> void:
	for w in weak_points:
		if is_instance_valid(w):
			w.visible = on


# ------------------------------------------------------------------ animasyon
## Teknik hareketleri (bijudama, breath, rear, cast, guard, tails): eklenecek poz farkları. k = hareketin 0..1 ilerleyişi.
##  bijudama: yere basar, baş yukarı, ağız açık, kuyruklar başın üstüne kalkar, titrer -> yutar (baş aşağı) -> öne fırlatır, geri teper
##  breath:   öne eğilir, ağız açık, başı sağa-sola süpürür (nefes / akış teknikleri)
##  rear:     arka ayakları üstünde şaha kalkar, ön ayaklarını yere çakar (zemin teknikleri)
##  cast:     geri gerilir, başıyla / koluyla öne fırlatır (mermi teknikleri)
##  guard:    çöker, kollarını önünde kavuşturur, başını eğer, kuyrukları toplar (kalkan teknikleri)
##  tails:    kuyrukları geriye gerer, başının üstünden öne kamçılar (kuyruk / kol teknikleri)
func _ap(k: float) -> Dictionary:
	var o = {"y": 0.0, "pitch": 0.0, "hx": 0.0, "hy": 0.0, "jaw": -1.0, "arm": false, "arm_rx": 0.0, "arm_rz": 0.0, "arm_side": 0.0,
		"front_rx": 0.0, "hind_kn": 0.0, "spread": 0.0, "tail_pitch": 0.0, "tail_curl": 0.0, "tail_gather": 0.0, "head": false}
	match action:
		"bijudama":
			var w = smoothstep(0.0, 0.14, k)
			var c = smoothstep(0.74, 0.83, k)      # yutma
			var f = smoothstep(0.85, 0.9, k)       # ateş
			var out = smoothstep(0.93, 1.0, k)
			var tr = sin(t * 38.0) * 0.012 * w * (1.0 - c)
			o["y"] = -0.45 * w * (1.0 - out) + tr * 4.0
			o["pitch"] = -0.16 * w * (1.0 - c) + 0.32 * c * (1.0 - f) - 0.3 * f * (1.0 - out)
			o["head"] = true
			o["hx"] = -0.5 * w * (1.0 - c) + 0.4 * c * (1.0 - f) - 0.12 * f * (1.0 - out) + tr
			o["jaw"] = 0.8 * w * (1.0 - c) + 0.04 * c * (1.0 - f) + 0.9 * f * (1.0 - out)
			o["arm"] = true
			o["arm_rx"] = -0.25 * w * (1.0 - f) + 0.5 * f * (1.0 - out)
			o["arm_rz"] = 0.75 * w * (1.0 - out)
			o["spread"] = 0.22 * w * (1.0 - out)
			o["hind_kn"] = 0.35 * w * (1.0 - out)
			o["tail_pitch"] = -0.75 * w * (1.0 - f) + 0.35 * f * (1.0 - out)
			o["tail_curl"] = -0.1 * w * (1.0 - f)
			o["tail_gather"] = 0.45 * w * (1.0 - f)
		"breath":
			var ln = sin(minf(1.0, k / 0.18) * PI * 0.5) * (1.0 - smoothstep(0.85, 1.0, k))
			o["y"] = -0.25 * ln
			o["pitch"] = 0.16 * ln
			o["head"] = true
			o["hx"] = 0.06 * ln - 0.3 * (1.0 - smoothstep(0.0, 0.18, k)) * sin(minf(1.0, k / 0.18) * PI)
			o["hy"] = sin(k * TAU) * 0.42 * ln
			o["jaw"] = 0.7 * ln
			o["arm"] = true
			o["arm_rx"] = -0.3 * ln
			o["arm_rz"] = 0.45 * ln
			o["spread"] = 0.12 * ln
			o["tail_pitch"] = -0.25 * ln
		"rear":
			var up = sin(clampf(k / 0.5, 0.0, 1.0) * PI * 0.5)
			var dn = smoothstep(0.5, 0.62, k)
			var rc = 1.0 - smoothstep(0.78, 1.0, k)
			o["y"] = 0.9 * up * (1.0 - dn) - 0.35 * dn * rc
			o["pitch"] = -0.5 * up * (1.0 - dn) + 0.3 * dn * rc
			o["head"] = true
			o["hx"] = -0.3 * up * (1.0 - dn) + 0.25 * dn * rc
			o["jaw"] = 0.55 * up * rc
			o["arm"] = true
			o["arm_rx"] = 2.4 * up * (1.0 - dn) + 0.45 * dn * rc
			o["arm_rz"] = 0.25 * up * (1.0 - dn)
			o["front_rx"] = -1.0 * up * (1.0 - dn) + 0.2 * dn * rc
			o["hind_kn"] = 0.3 * up * (1.0 - dn)
			o["tail_pitch"] = 0.3 * up * (1.0 - dn) - 0.3 * dn * rc
		"cast":
			var back = sin(clampf(k / 0.3, 0.0, 1.0) * PI * 0.5)
			var th = smoothstep(0.3, 0.42, k)
			var rc2 = 1.0 - smoothstep(0.7, 1.0, k)
			o["y"] = -0.15 * back * rc2
			o["pitch"] = -0.14 * back * (1.0 - th) + 0.24 * th * rc2
			o["head"] = true
			o["hx"] = -0.3 * back * (1.0 - th) + 0.22 * th * rc2
			o["jaw"] = 0.25 * back * (1.0 - th) + 0.75 * th * rc2
			o["arm"] = true
			o["arm_side"] = 1.0
			o["arm_rx"] = -0.5 * back * (1.0 - th) + 1.9 * th * rc2
			o["arm_rz"] = 0.2 * back * rc2
			o["front_rx"] = 0.0
			o["tail_pitch"] = -0.2 * th * rc2
		"guard":
			var g = sin(minf(1.0, k / 0.2) * PI * 0.5) * (1.0 - smoothstep(0.85, 1.0, k))
			o["y"] = -0.6 * g
			o["pitch"] = 0.18 * g
			o["head"] = true
			o["hx"] = 0.32 * g
			o["jaw"] = 0.03
			o["arm"] = true
			o["arm_rx"] = 1.05 * g
			o["arm_rz"] = -0.5 * g
			o["hind_kn"] = 0.4 * g
			o["tail_pitch"] = 0.25 * g
			o["tail_gather"] = 0.7 * g
			o["tail_curl"] = 0.05 * g
		"tails":
			var wb = sin(clampf(k / 0.38, 0.0, 1.0) * PI * 0.5)
			var wh = smoothstep(0.38, 0.52, k)
			var rc3 = 1.0 - smoothstep(0.75, 1.0, k)
			o["y"] = -0.3 * wh * rc3
			o["pitch"] = -0.1 * wb * (1.0 - wh) + 0.26 * wh * rc3
			o["head"] = true
			o["hx"] = -0.15 * wb * (1.0 - wh) + 0.2 * wh * rc3
			o["jaw"] = 0.5 * wh * rc3
			o["spread"] = 0.15 * wh * rc3
			o["tail_pitch"] = 0.35 * wb * (1.0 - wh) - 1.15 * wh * rc3
			o["tail_curl"] = -0.2 * wh * rc3
			o["tail_gather"] = 0.5 * wh * rc3
	return o


var _yaw_prev := 0.0
var _tail_lag := 0.0


func _process(dt: float) -> void:
	# ağırlık / ölçek (2026-11-29): dev canavarın temposu boyunun kareköküyle yavaşlar (40 m Kurama ~0.45x), tepkiler ağırlaşır;
	# 8 m altı canavar eski hızında. Saldırı süreleri (action_t) aynen kalır — yalnız salınım, adım, nefes, kuyruk, dönüş.
	var ts := 1.0   # 2026-11-29 kullanıcı: eski hız geri (boyla yavaşlama kaldırıldı; adım çöküşü + kuyruk ataleti kaldı)
	var dtw := dt * (0.5 + 0.5 * ts)
	t += dt * ts
	LazyFx.g("GiantSteps").track(self, height_m, global_rotation.y, height_m * 0.16, "paw")   # dev adımı: sarsıntı, güm, pençe izi, yıkım
	if action != "":
		action_t += dt
		if action_t >= action_dur and action != "kneel":
			action = ""
	if bl_ap != null:
		_bl_tick(dt)
		return
	var k = action_k()
	var s = sin(k * PI)               # 0 → 1 → 0
	var ap = _ap(k)
	var walk: float = move_speed
	run = move_toward(run, run_target, dt * 2.5)
	stance = move_toward(stance, 1.0 if aggro else 0.0, dt * 1.5)
	var air = 0.0
	if action == "leap":
		air = clampf(sin(clampf((k - 0.22) / 0.62, 0.0, 1.0) * PI), 0.0, 1.0)
	air_s = move_toward(air_s, 1.0 if airborne else 0.0, dt * 4.0)
	air = maxf(air, air_s)
	# adım fazı: yürüyüşte yavaş, koşuda hızlı (canavara göre ağırlık)
	var heavy = 0.8 if id in ["isobu", "son_goku", "gyuki", "shukaku"] else 1.0
	var freq = (1.7 + 1.6 * run) * heavy * (1.25 if quadruped else 1.0)
	if walk > 0.02 and air < 0.5:
		gp += dt * ts * freq * (0.6 + 0.4 * walk) * TAU * 0.5
	var wt = gp
	var gallop = run if quadruped else 0.0
	# --- bekleme: ağırlık aktarma + nefes + ara hareketler (kazık gibi durmasın)
	var idle = clampf(1.0 - walk * 3.0, 0.0, 1.0) * (1.0 if action == "" else 0.0) * (1.0 - air)
	var fk = 0.0
	var fs = 0.0
	if fid != "":
		fid_t += dt
		if fid_t >= fid_dur or idle < 0.5:
			fid = ""
		else:
			fk = fid_t / fid_dur
			fs = sin(fk * PI)
	elif idle > 0.9:
		fid_wait -= dt
		if fid_wait <= 0.0:
			fid_wait = randf_range(3.0, 6.5)
			fid = (["look", "growl"] if aggro else ["look", "look", "shake", "growl", "paw", "stretch"]).pick_random()
			fid_dur = {"look": 2.8, "shake": 1.2, "growl": 1.8, "paw": 1.8, "stretch": 2.6}[fid]
			fid_t = 0.0
			fid_side = 1.0 if randf() < 0.5 else -1.0
	var sway = sin(t * 0.55)                       # ağırlık bir yandan öbürüne
	var breath = sin(t * (1.3 + stance * 0.8))
	var spine = sin(wt + 1.2) * gallop            # dörtnalda omurga toplanır / açılır
	# --- adım tozu + yer sarsıntısı (her adım)
	if walk > 0.15 and air < 0.3:
		var stp = int(floor(wt / PI))
		if stp != _last_step:
			_last_step = stp
			_footfall(stp % 2 == 0, 0.6 + 0.8 * run)
	# nefes: savaşta daha derin
	if chest:
		var br = 1.0 + sin(t * (1.3 + stance * 0.8)) * (0.025 + stance * 0.015)
		chest.scale = Vector3(br, br, br)
	# --- gövde
	if hips:
		# adım ağırlığı: ayak yere bastığı an (sin ~ 0) kalça çöker, adım ortasında hafif yükselir (eskiden yalnız zıplıyordu)
		var contact := pow(1.0 - absf(sin(wt)), 4.0)
		var y = abs(sin(wt)) * (0.06 * walk + 0.2 * run) * heavy - contact * (0.22 * walk + 0.32 * run) * heavy
		var pitch = 0.0
		var roll = idle * sway * (0.02 if quadruped else 0.035)
		y += idle * breath * 0.05
		if fid == "stretch":
			y += fs * (-0.25 if quadruped else 0.12)
			pitch += fs * (0.1 if quadruped else -0.08)
		elif fid == "growl":
			y -= fs * 0.12
			pitch += fs * 0.05
		# savaş duruşu: gövde alçalır, öne eğilir (dört ayaklı pusuya yatar, dik canavar kamburlaşır)
		y -= stance * (0.45 if quadruped else 0.3)
		pitch += stance * (0.08 if quadruped else 0.12)
		# koşu: öne yatma; dörtnalda omurga dalgası
		pitch += run * (0.1 if quadruped else 0.2) + spine * 0.1
		if upright and not quadruped:
			roll = sin(wt) * (0.05 + (0.1 if id == "shukaku" else 0.0)) * walk   # dik canavar ağırlığını yandan yana verir (Shukaku paytak)
		if id == "chomei" and (walk > 0.05 or air > 0.0):
			y += (1.2 + sin(t * 9.0) * 0.12) * maxf(minf(1.0, walk * 2.0), air)   # kanatlanıp süzülür
		if id == "saiken":
			var u = sin(t * 2.4 + wt) * (0.04 + 0.06 * walk)
			hips.scale = Vector3(1.0 - u * 0.4, 1.0 + u, 1.0 - u * 0.6)   # sümük gövde dalgalanır
		# sıçrama: çömel → havalan → kon (iniş darbesi)
		if action == "leap":
			if k < 0.22:
				y -= sin(k / 0.22 * PI * 0.5) * 1.0
				pitch += 0.18 * (k / 0.22)
			elif k < 0.84:
				y += air * 2.4
				pitch += lerpf(-0.2, 0.25, (k - 0.22) / 0.62)
			else:
				y -= sin((k - 0.84) / 0.16 * PI) * 0.9
				pitch += 0.15
		elif air_s > 0.01:
			y += 0.6 * air_s
			pitch -= 0.1 * air_s
		if action == "stomp":
			y += (sin(k * PI * 1.0) * 1.4) if k < 0.6 else -0.3 * (1.0 - k)
			pitch = -0.12 * s
		elif action == "kneel":
			y -= minf(1.0, action_t * 1.2) * (2.2 if upright else 1.2)
			pitch = 0.25 * minf(1.0, action_t)
		elif action == "charge":
			pitch += 0.22 * s
		elif action == "ball":
			pitch = (-0.15 if k < 0.7 else 0.2) * minf(1.0, action_t * 2.0)
		elif action == "bite":
			pitch += (-0.1 if k < 0.35 else 0.3) * s
		elif action == "slam":
			y += (0.9 * sin(k / 0.5 * PI * 0.5)) if k < 0.5 else 0.9 * (1.0 - (k - 0.5) / 0.15) if k < 0.65 else -0.3
			pitch += -0.2 * s if k < 0.5 else 0.38 * s
		elif action in ["swipe_l", "swipe_r"]:
			roll += (0.12 if action == "swipe_l" else -0.12) * s
			pitch += (-0.12 * sin(minf(1.0, k / 0.4) * PI)) if k < 0.4 else 0.3 * sin(clampf((k - 0.4) / 0.6, 0.0, 1.0) * PI)   # geri gerin, sonra yumrukla birlikte öne çök
		y += float(ap["y"])
		pitch += float(ap["pitch"])
		if action == "tail":
			hips.rotation.y = sin(k * TAU) * 1.2
		if action != "tail":
			var yaw_t = idle * sin(t * 0.37) * 0.04 + sin(wt) * 0.07 * walk * (1.0 - gallop)   # adımda kalça döner
			hips.rotation.y = lerp_angle(hips.rotation.y, yaw_t, minf(1.0, dtw * 4.0))
		hips.position.x = lerpf(hips.position.x, idle * sway * 0.14, minf(1.0, dtw * 4.0))
		if hips_base < -1e8:
			hips_base = hips.position.y
		hips.position.y = lerpf(hips.position.y, hips_base + y, minf(1.0, dtw * 14.0))
		hips.rotation.x = lerp_angle(hips.rotation.x, -pitch, minf(1.0, dtw * 6.0))   # pitch > 0 = öne eğil
		hips.rotation.z = lerp_angle(hips.rotation.z, roll, minf(1.0, dtw * 6.0))
	# --- göğüs: kalçaya karşı döner (yürüyüş), nefesle kabarır, dörtnalda omurga esner
	if chest:
		var cx = idle * breath * 0.02 - spine * 0.16
		var cy = -sin(wt) * 0.1 * walk * (1.0 - gallop) - idle * sin(t * 0.37) * 0.06
		var cz = -idle * sway * 0.03
		if fid == "stretch":
			cx += fs * (0.16 if quadruped else -0.14)
		elif fid == "growl":
			cx += fs * 0.06
		elif fid == "look":
			cy += fid_side * 0.12 * fs
		chest.rotation.x = lerp_angle(chest.rotation.x, -cx, minf(1.0, dtw * 6.0))
		chest.rotation.y = lerp_angle(chest.rotation.y, cy, minf(1.0, dtw * 5.0))
		chest.rotation.z = lerp_angle(chest.rotation.z, cz, minf(1.0, dtw * 5.0))
	# --- baş: hedefe bakar, kükreme, top şarjı, ısırık
	if head:
		var hx = sin(t * 0.4) * 0.05 - stance * 0.1
		var hy = sin(t * 0.27) * 0.15 * (1.0 - stance)
		if look_yaw != 0.0 or stance > 0.0:
			hy = lerpf(hy, clampf(look_yaw, -0.7, 0.7), stance)
		if walk > 0.1:
			hx += sin(wt * 2.0) * 0.04 * walk * (1.0 - gallop) + spine * 0.12   # adımda baş sallanır; dörtnalda baş dengede kalır
		var hz = idle * sin(t * 0.31) * 0.05
		if fid == "look":
			hy += fid_side * 0.65 * pow(fs, 0.35)
			hx += 0.06 * fs
			hz += fid_side * 0.1 * fs
		elif fid == "shake":
			hz += sin(fid_t * 24.0) * 0.28 * fs
			hy += sin(fid_t * 24.0 + 1.0) * 0.12 * fs
		elif fid == "growl":
			hx += 0.14 * fs
		elif fid == "stretch":
			hx -= 0.32 * fs
		head.rotation.z = lerp_angle(head.rotation.z, hz, minf(1.0, dtw * 10.0))
		if action == "roar":
			hx = -0.55 * s
		elif action == "ball":
			hx = -0.2 if k < 0.75 else 0.15
		elif action == "kneel":
			hx = 0.35
		elif action == "bite":
			hx = (-0.35 * sin(k / 0.35 * PI * 0.5)) if k < 0.35 else 0.4 * s
		elif action == "leap":
			hx = -0.2 * air
		if ap["head"]:
			hx = float(ap["hx"])
			hy = float(ap["hy"])
		head.rotation.x = lerp_angle(head.rotation.x, -hx, minf(1.0, dtw * 6.0))   # hx < 0 = baş yukarı
		head.rotation.y = lerp_angle(head.rotation.y, hy, minf(1.0, dtw * (9.0 if ap["head"] else 3.0)))
		if action == "bite" and head.has_meta("rest_z") == false:
			head.set_meta("rest_z", head.position.z)
		if head.has_meta("rest_z"):
			var rz0: float = head.get_meta("rest_z")
			var lunge = (-1.2 * sin(clampf((k - 0.3) / 0.4, 0.0, 1.0) * PI)) if action == "bite" else 0.0
			head.position.z = lerpf(head.position.z, rz0 + lunge, minf(1.0, dtw * 14.0))
	if jaw:
		var open = maxf(0.0, 0.06 + sin(t * 1.3) * 0.03 - jaw_close) + stance * 0.06
		if fid == "growl":
			open = 0.28 * fs + sin(fid_t * 30.0) * 0.03
		elif fid == "stretch":
			open = 0.55 * fs   # esneme
		if action == "roar":
			open = 0.6 * s
		elif action == "ball":
			open = 0.5 * minf(1.0, action_t * 2.0)
		elif action in ["swipe_l", "swipe_r", "charge", "slam"]:
			open = 0.25 * s
		elif action == "bite":
			open = 0.7 if k < 0.45 else 0.05
		if float(ap["jaw"]) >= 0.0:
			open = float(ap["jaw"])
		jaw.rotation.x = lerp_angle(jaw.rotation.x, open, minf(1.0, dtw * 12.0))
	# --- kollar (dört ayaklılarda ön bacak): yürüyüş/dörtnal + pençe + yere çakma
	for a in arms:
		var sh: Node3D = a["sh"]
		var side: float = a["side"]
		var ph = (0.0 if side > 0 else PI) * (1.0 - gallop)   # dörtnalda iki ön ayak birlikte
		var amp = (0.35 + 0.45 * run) * (1.3 if quadruped else 1.0) * (1.0 + (1.0 - ts) * 0.6)
		var rx = sin(wt + ph) * amp * walk
		var rz = 0.0
		rx += stance * (0.25 if not quadruped else 0.0)   # dik canavar savaşta kollarını öne kaldırır
		rz += stance * 0.25 * side * (0.0 if quadruped else 1.0)
		rx += idle * (sin(t * 0.6 + side * 1.3) * 0.06 + breath * 0.03)   # beklerken kollar hafif salınır
		rz += idle * breath * 0.035 * side
		var fex = 0.0
		if fid == "paw" and side == fid_side and not quadruped:
			rx += 0.75 * fs + sin(fid_t * 12.0) * 0.1 * fs   # pençesini öne kaldırıp tartar
			fex = -0.7 * fs
		elif fid == "stretch" and not quadruped:
			rx += 0.45 * fs
			rz += 0.55 * side * fs
		elif fid == "growl" and not quadruped:
			rz += 0.18 * side * fs
			fex = -0.25 * fs
		if (action == "swipe_l" and side > 0) or (action == "swipe_r" and side < 0):
			# yumruk öne-yukarı kalkar, sonra öne-yere iner (pozitif rotation.x = kol ÖNE)
			var pk = 1.1 if quadruped else 2.6
			var lo = -0.15 if quadruped else 0.5
			if k < 0.4:
				rx = pk * sin(k / 0.4 * PI * 0.5)
			elif k < 0.52:
				rx = lerpf(pk, lo, (k - 0.4) / 0.12)
			elif k < 0.72:
				rx = lo
			else:
				rx = lerpf(lo, 0.0, smoothstep(0.72, 1.0, k))
			rz = 0.3 * side * sin(minf(1.0, k / 0.4) * PI)
		elif action == "slam":
			var pk2 = 1.1 if quadruped else 2.7
			var lo2 = -0.15 if quadruped else 0.5
			rx = (pk2 * sin(minf(1.0, k / 0.5) * PI * 0.5)) if k < 0.5 else lerpf(pk2, lo2, minf(1.0, (k - 0.5) / 0.13)) * (1.0 - smoothstep(0.8, 1.0, k))
			rz = 0.2 * side * s
		elif action == "roar":
			rx = -0.35 * s   # kollar geriye-yana açılır, göğüs öne
			rz = 0.6 * side * s
		elif action == "ball":
			rx = 0.7 * minf(1.0, action_t * 2.0)
			rz = -0.25 * side
		elif action == "kneel":
			rx = 0.4
		elif action == "leap" or air_s > 0.3:
			rx = lerpf(rx, 0.9 if (k < 0.84 or action == "") else 0.3, maxf(air, 0.6 if (k >= 0.84 and action == "leap") else 0.0))   # havada öne uzanır, inişte yere çakar
		if ap["arm"] and (float(ap["arm_side"]) == 0.0 or float(ap["arm_side"]) == side):
			rx = float(ap["arm_rx"])
			rz = float(ap["arm_rz"]) * side
		sh.rotation.x = lerp_angle(sh.rotation.x, rx, minf(1.0, dtw * (22.0 if action in ["swipe_l", "swipe_r", "slam"] else 10.0)))
		sh.rotation.z = lerp_angle(sh.rotation.z, rz, minf(1.0, dtw * 10.0))
		if a.has("el"):
			var el: Node3D = a["el"]
			var ex = -0.25 * walk - (0.6 if action == "kneel" else 0.0) - stance * 0.35 - maxf(0.0, -sin(wt + ph)) * 0.5 * run + fex - idle * (0.5 + 0.5 * breath) * 0.05
			el.rotation.x = lerp_angle(el.rotation.x, ex, minf(1.0, dtw * 8.0))
	# --- bacaklar: yürüyüş / dörtnal (ön ve arka çift birlikte) / sıçrayış toplama
	for l in legs:
		var hp: Node3D = l["hip"]
		var front = l.get("front", false)
		var phase = lerpf((0.0 if l["side"] > 0 else PI) + (PI if front else 0.0), (0.0 if front else PI * 0.85), gallop)
		var lamp = (0.45 + 0.5 * run) * (1.0 + (1.0 - ts) * 0.6)   # yavaş adım = uzun adım (ayak kaymasın)
		var rx2 = sin(wt + phase) * lamp * walk
		if l.has("slide"):   # öne uzanmış kısa bacak (Shukaku): döndürünce karna gömülür; bunun yerine ayak kayarak adım atar
			if not l.has("p0"):
				l["p0"] = hp.position
			var stp_v = Vector3(0, maxf(0.0, cos(wt + phase)) * 0.4 * walk, -rx2 * 1.5 * float(l["slide"]))
			hp.position = hp.position.lerp((l["p0"] as Vector3) + stp_v, minf(1.0, dtw * 10.0))
			rx2 = 0.0
		rx2 -= stance * (0.15 if not front else -0.1)   # savaş duruşu: dizler kırık, ağırlık önde
		var fkn = idle * maxf(0.0, sway * float(l["side"])) * 0.07   # yük binen bacak hafif kırılır
		if quadruped and front:
			if fid == "paw" and float(l["side"]) == fid_side:
				rx2 += 0.55 * fs + sin(fid_t * 13.0) * 0.14 * fs   # ön pençeyle yeri eşeler
				fkn += 0.8 * fs
			elif fid == "stretch":
				rx2 += 0.4 * fs    # ön ayaklar ileri, göğüs yere (kedi esnemesi)
		elif quadruped and fid == "stretch":
			rx2 -= 0.12 * fs
		# gövde yana yatınca ayaklar yerde kalsın: bacak ters yöne açılır
		if not l.has("rz0"):
			l["rz0"] = hp.rotation.z
		var par_roll = hips.rotation.z + (chest.rotation.z if (front and chest and quadruped) else 0.0) if hips else 0.0
		hp.rotation.z = lerp_angle(hp.rotation.z, float(l["rz0"]) - par_roll * idle + float(ap["spread"]) * float(l["side"]), minf(1.0, dtw * 8.0))
		if action == "stomp" and l["side"] > 0 and not front:
			rx2 = -1.0 * sin(minf(1.0, k * 1.7) * PI)
		elif action == "kneel":
			rx2 = 0.5
		elif action == "leap" or airborne:
			rx2 = lerpf(rx2, (0.6 if not front else -0.7), air)   # havada arka bacak geriye, ön bacak öne
		if front:
			rx2 += float(ap["front_rx"])
			if quadruped and action == "cast" and float(l["side"]) > 0.0:
				rx2 -= 0.7 * sin(clampf(k / 0.42, 0.0, 1.0) * PI) - 0.25 * smoothstep(0.42, 0.55, k) * (1.0 - smoothstep(0.7, 1.0, k))
		hp.rotation.x = lerp_angle(hp.rotation.x, rx2, minf(1.0, dtw * 10.0))
		if l.has("kn"):
			var kn: Node3D = l["kn"]
			var kx = maxf(0.0, -sin(wt + phase)) * (0.6 + 0.5 * run) * walk + (0.9 if action == "kneel" else 0.0) + stance * 0.3 + air * 0.6 + fkn
			if action == "leap" and k < 0.22:
				kx += 0.7 * (k / 0.22)
			if not front:
				kx += float(ap["hind_kn"])
			if l.has("slide"):
				kx *= 0.25
			kn.rotation.x = lerp_angle(kn.rotation.x, kx, minf(1.0, dtw * 10.0))
	# --- kuyruklar: dalga; savaşta kamçılar, koşuda arkaya akar, sıçrayışta havada savrulur
	# dönüş ataleti: gövde dönerken kuyruklar geride kalıp savrulur (yay)
	var yaw_now := global_rotation.y
	var yaw_v := wrapf(yaw_now - _yaw_prev, -PI, PI) / maxf(dt, 0.0001)
	_yaw_prev = yaw_now
	_tail_lag = lerpf(_tail_lag, clampf(-yaw_v * 0.35, -0.9, 0.9), minf(1.0, dtw * 3.0))
	for i in tails.size():
		var cfg: Dictionary = tail_cfg[i]
		var segs: Array = tails[i]
		var amp: float = cfg["amp"] * (1.0 + stance * 0.6 + run * 0.3 + (0.8 * fs if fid in ["shake", "growl"] else 0.0))
		var sweep = 0.0
		if action == "tail":
			sweep = sin(k * TAU) * 0.5
		var spd = 1.0 + stance * 0.8 + run * 0.6
		var root: Node3D = cfg["root"]
		root.rotation.y = cfg["yaw"] + sin(t * 0.7 * spd + cfg["phase"]) * (0.12 + stance * 0.08) + sweep + idle * sin(t * 0.33 + cfg["phase"] * 0.7) * 0.1 - sin(wt) * 0.1 * walk
		root.rotation.y = lerpf(root.rotation.y, 0.0, float(ap["tail_gather"]))
		root.rotation.x = cfg["pitch"] + sin(t * 0.9 * spd + cfg["phase"]) * 0.06 - (0.4 if action == "roar" else 0.0) * s - stance * 0.15 + run * 0.25 + air * 0.3 + float(ap["tail_pitch"])
		for j in range(1, segs.size()):
			var sg: Node3D = segs[j]
			sg.rotation.y = sin(t * 1.4 * spd - j * 0.55 + cfg["phase"]) * amp + sweep * 0.25
			sg.rotation.x = sin(t * 1.1 * spd - j * 0.45 + cfg["phase"] * 1.3) * amp * 0.7 + tail_curl + sin(wt * 2.0 - j * 0.6) * 0.05 * walk * (1.0 + run)
			sg.rotation.x += float(ap["tail_curl"])
			sg.rotation.y += _tail_lag * (0.35 + 0.65 * float(j) / maxf(1.0, segs.size() - 1.0)) * 2.2 / maxf(1.0, segs.size() - 1.0)
			if cfg.has("s_amp"):   # akan kuyruk: dipte yukarı kalkar, uca doğru aşağı döner (S kavisi) + yana açılma
				sg.rotation.x -= float(cfg["s_amp"]) * cos(PI * float(j) / maxf(1.0, segs.size() - 1.0))
				sg.rotation.y += float(cfg.get("s_yaw", 0.0)) * sin(PI * float(j) / maxf(1.0, segs.size() - 1.0))
		if cfg["style"] == "wing" and segs.size() > 0:
			var buzz = 14.0 if (action == "charge" or walk > 0.05 or air > 0.0) else 3.0
			segs[0].rotation.z = sin(t * buzz + cfg["phase"]) * amp


## Adım: ayağın altında toz bulutu + yakındaki oyuncuda yer sarsıntısı (canavar ağırlığı hissedilsin)
func _footfall(right: bool, k: float) -> void:
	if not is_inside_tree() or Game.player == null:
		return
	var lst = legs if not legs.is_empty() else arms
	if lst.is_empty():
		return
	var cand = []
	for l in lst:
		if (float(l["side"]) > 0) == right:
			cand.append(l)
	if cand.is_empty():
		cand = lst
	var lg = cand[_last_step % cand.size()]
	var node: Node3D = lg.get("kn", lg.get("el", lg.get("hip", lg.get("sh"))))
	var w = node.global_position
	w.y = Game.ground_height(w.x, w.z)
	var dp = w.distance_to(Game.player.global_position)
	if dp > 500.0:
		return
	var H = height_m
	LazyFx.g("BeastFX").foot_dust(w, H, k)
	if Game.world and dp < H * 2.5 and get_parent() != Game.player:
		Game.world.env.add_shake(0.12 * k * clampf(H / 40.0, 0.4, 1.5))


## Blender modelli canavar: oyunun hareket isteğini (eylem / yürüyüş / koşu / bekleme) glb animasyonuna çevirir.
## Eylem animasyonu oyunun verdiği süreye sığacak hızda oynar; kök kemiğin ileri kayması sıfırlanır (yeri oyun taşır).
func _bl_tick(dt: float) -> void:
	var want := ""
	var spd := 1.0
	var restart := false
	var BL = load("res://scripts/actors/beast_bl.gd")
	if action == "" and has_meta("bl_tech"):
		remove_meta("bl_tech")
	if action != "":
		var a: String = action if bl_ap.has_animation(action) else String((BL.MAP as Dictionary).get(action, ""))
		var rel := -1.0
		if has_meta("bl_tech"):   # tekniğin kendi hareketi (sk_<teknik>): etkinin çıktığı kare oyunun çıkış anına denk gelsin
			var bt: Array = get_meta("bl_tech")
			if bt.size() > 2 and String(bt[2]) == action and bl_ap.has_animation("sk_" + String(bt[0])):
				a = "sk_" + String(bt[0])
				rel = float(bt[1])
		if a != "" and bl_ap.has_animation(a):
			want = a
			spd = bl_ap.get_animation(a).length / maxf(0.05, action_dur)
			var rk: String = String(id).trim_suffix("2").trim_suffix("3") + ":" + a
			if rel > 0.05 and ((BL.REL as Dictionary).has(rk) or (BL.REL as Dictionary).has(a)):
				spd = (float(BL.REL.get(rk, BL.REL.get(a))) / 30.0) / maxf(0.05, action_dur * rel)
			restart = action_t <= dt * 1.5 or _bl_act != action
	_bl_act = action
	var walk: float = move_speed
	run = move_toward(run, run_target, dt * 2.5)
	if want == "":
		if walk > 0.04:
			want = "run" if run > 0.5 else "walk"
			spd = lerpf(0.55, 1.25, clampf(walk, 0.0, 1.0))
		else:
			want = "idle_aggro" if aggro and bl_ap.has_animation("idle_aggro") else "idle"
	if restart:
		bl_ap.play(want, 0.12)
		bl_ap.seek(0.0, true)
	elif bl_ap.current_animation != want:
		bl_ap.play(want, 0.3)
	bl_ap.speed_scale = spd
	bl_ap.advance(dt)
	var ri := bl_sk.find_bone("root")
	if ri >= 0:
		var rp := bl_sk.get_bone_pose_position(ri)
		var rr := bl_sk.get_bone_rest(ri).origin
		bl_sk.set_bone_pose_position(ri, Vector3(rr.x, rp.y, rr.z))
	if has_meta("bl_flick"):   # alev katmanı titremesi (Blender biçim anahtarları)
		var fm = get_meta("bl_flick")
		if is_instance_valid(fm):
			var tt := Time.get_ticks_msec() * 0.001
			fm.set_blend_shape_value(fm.find_blend_shape_by_name("flicker_a"), 0.5 + 0.5 * sin(tt * TAU))
			var ib: int = fm.find_blend_shape_by_name("flicker_b")
			if ib >= 0:
				fm.set_blend_shape_value(ib, 0.5 + 0.5 * sin(tt * 2.0 * TAU + 1.3))
	# adım tozu / sarsıntı: yürüyüş döngüsünde iki adım
	if want in ["walk", "run"]:
		var ln := bl_ap.get_animation(want).length
		var ph := fmod(bl_ap.current_animation_position / ln, 1.0)
		if (ph < 0.5) != (_bl_ph < 0.5):
			_last_step += 1
			_footfall(ph >= 0.5, 0.6 + 0.8 * run)
		_bl_ph = ph


## İniş darbesi (sıçrayış sonu, uçuştan konma): halka toz + sarsıntı
func land_fx() -> void:
	if Game.player == null:
		return
	var w = global_position
	var H = height_m
	LazyFx.g("BeastFX").land(w, H)
	if Game.world:
		Game.world.env.add_shake(1.2)
