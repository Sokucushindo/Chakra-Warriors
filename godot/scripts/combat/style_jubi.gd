extends RefCounted
## On Kuyruk jinchūrikisi dövüş tarzı (Madara / Obito — Jūbi no Jinchūriki). Kaynak: Narutopedia Truth-Seeking Ball: sırtta
## dokuz kara küre; şekil alır (şakujō asası, kalkan, mızrak), değdiği şeyi siler, ninjutsuyu geçersiz kılar.
## Görseller Gudōdama'nın kendi parçalarıyla (KatonFXC._tsb_ball / _tsb_staff / _tsb_erase); şekil ve sahne burada.
## Kanon mekanik: isabet eden rakip kısa süre jutsu kullanamaz ("sealed" — Gudōdama ninjutsuyu siler).

static func _pj():
	return LazyFx.g("PathJutsu").get_pinst()


static func _K():
	return LazyFx.g("KatonFXC")


static func _info(dmg: float, mul: float, extra := {}) -> Dictionary:
	var d = {"dmg": dmg * mul, "element": "", "knock": 4.0, "kind": "heavy", "hitstop": 0.03}
	d.merge(extra, true)
	return d


static func _foe(who: Node3D, r: float) -> Node3D:
	var best: Node3D = null
	var bd = r
	for e in who.get_tree().get_nodes_in_group("fighters"):
		if e == who or not Combat.hostile(who, e) or e.is_dead():
			continue
		var d = e.global_position.distance_to(who.global_position)
		if d < bd:
			bd = d
			best = e
	return best


static func _nullify(pj, e) -> void:
	if pj.live(e):
		pj.st(e, "sealed", 1.6)


## sırttaki dokuz küreden biri: omzun ardında belirir
static func _orb_at(who: Node3D, idx: int) -> Vector3:
	var f: Vector3 = who.face_dir() if who.has_method("face_dir") else Vector3.FORWARD
	var r: Vector3 = f.cross(Vector3.UP).normalized()
	var a := PI + (idx - 4) * 0.32
	return who.global_position + Vector3.UP * (1.55 + cos(idx * 0.7) * 0.22) - f * 0.5 + r * sin(a) * 0.9


# ------------------------------------------------------------------ yer çatlağı + kaya + patlama (bu tarzın kendi parçaları)
## 2026-12-08 kullanıcı: "düz vuruş kombosu berbat, havalı patlamalı çatlamalı yap". On Kuyruk gücü: her darbe yeri yarar,
## kaya parçaları fırlar, Gudōdama değdiği yeri siler. Çatlak = yerde zikzak kara yarık + içinde soluk beyaz chakra ışığı.

## Altındaki gerçek yüzey (köprü, çatı, kaya; yoksa arazi): aşağı ışın
static func _gy(host: Node, p: Vector3) -> float:
	var w: World3D = host.get_viewport().world_3d if host.is_inside_tree() else null
	if w:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 6.0, 1)
		var r := w.direct_space_state.intersect_ray(q)
		if not r.is_empty():
			return float(r["position"].y)
	return Game.ground_height(p.x, p.z)


static func _crack_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	return m


## p0'dan dir yönünde L boyunda dallanan yarık (yere yatık şerit); dallar rastgele yana ayrılır
static func _crack(host: Node, p0: Vector3, dir: Vector3, L: float, w: float, depth := 0) -> void:
	dir = Vector3(dir.x, 0, dir.z).normalized()
	if dir == Vector3.ZERO:
		dir = Vector3.FORWARD
	var pts: Array = [p0]
	var segs := maxi(3, int(L / 0.45))
	var cur := p0
	for k in segs:
		var sd := dir.cross(Vector3.UP).normalized()
		cur = cur + dir * (L / segs) + sd * randf_range(-0.22, 0.22) * (L / segs) * 2.0
		cur.y = _gy(host, cur)
		pts.append(cur)
	for layer in 2:   # 0 kara yarık, 1 içindeki ince beyaz ışık
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ww := w * (1.0 if layer == 0 else 0.22)
		for k in pts.size() - 1:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			var sd: Vector3 = (b - a).cross(Vector3.UP).normalized()
			var wa := ww * (1.0 - float(k) / pts.size())
			var wb := ww * (1.0 - float(k + 1) / pts.size())
			var y := Vector3.UP * (0.04 + layer * 0.01)
			var q := [a + sd * wa + y, a - sd * wa + y, b - sd * wb + y, b + sd * wb + y]
			for idx in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[idx])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := _crack_mat(Color(0.03, 0.02, 0.03, 0.95) if layer == 0 else Color(0.92, 0.95, 1.0, 1.0))
		mi.material_override = mat
		host.add_child(mi)
		var tw := mi.create_tween()
		tw.tween_interval(1.4 if layer == 0 else 0.35)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.9 if layer == 0 else 0.4)
		tw.tween_callback(mi.queue_free)
	if depth < 1:   # dallar
		for k in range(1, pts.size() - 1):
			if randf() < 0.45:
				var bd := dir.rotated(Vector3.UP, randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0))
				_crack(host, pts[k], bd, L * randf_range(0.25, 0.45), w * 0.6, depth + 1)


## Yerden fırlayan kaya parçaları: yer renginde koyu, düzensiz bloklar; yay çizip düşer, döner
static func _rocks(host: Node, at: Vector3, n: int, power: float) -> void:
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.32, 0.29, 0.26)
	rm.roughness = 1.0
	for k in n:
		var bm := BoxMesh.new()
		var sz := randf_range(0.12, 0.32) * (0.7 + power * 0.3)
		bm.size = Vector3(sz, sz * randf_range(0.5, 1.0), sz * randf_range(0.6, 1.2))
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = rm
		host.add_child(mi)
		var a := randf() * TAU
		var v := Vector3(cos(a) * randf_range(1.5, 4.0), randf_range(5.0, 9.0) * power, sin(a) * randf_range(1.5, 4.0))
		var spin := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var p0 := at + Vector3(cos(a), 0.1, sin(a)) * randf_range(0.1, 0.6)
		var life := randf_range(0.7, 1.1) * sqrt(power)
		mi.global_position = p0
		var tw := mi.create_tween()
		tw.tween_method(func(t: float):
			if is_instance_valid(mi):
				mi.global_position = p0 + v * t + Vector3.DOWN * 9.8 * t * t
				mi.rotation = spin * t, 0.0, life, life)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.2)
		tw.tween_callback(mi.queue_free)


## Patlama: Gudōdama silme küresi + yere yıldız gibi yayılan çatlaklar + kaya parçaları + sarsıntı
static func _blast(pj, host: Node, at: Vector3, s: float, n_cracks: int, fwd := Vector3.ZERO) -> void:
	var g := at
	g.y = _gy(host, at)
	_K()._tsb_erase(host, at, s)
	if at.y - g.y < 2.5:
		for k in n_cracks:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / n_cracks + randf_range(-0.3, 0.3))
			if fwd != Vector3.ZERO and k == 0:
				d = fwd
			_crack(host, g, d, randf_range(1.6, 2.8) * s, minf(0.17, 0.11 * s))
		_rocks(host, g, int(4 + 5 * s), clampf(s, 0.6, 1.6))
	pj.shake(minf(0.7, 0.15 + 0.18 * s))
	Sfx.play("boom", at, randf_range(0.8, 1.0), minf(1.0, 0.4 + 0.25 * s))


static func strike(i: int, who: Node3D, dmg: float, f: Vector3, side: Vector3) -> void:
	var pj = _pj()
	var K = _K()
	if pj == null or K == null:
		return
	var host: Node = who.get_tree().current_scene
	var tg = _foe(who, 14.0)
	var tp: Vector3 = (tg.global_position + Vector3.UP) if tg else who.global_position + Vector3.UP + f * 6.0
	var me: Vector3 = who.global_position
	match i:
		0, 4:   # Gudōdama atışı: küre değdiği yerde patlar, yeri yarar (4: üç küre art arda, her biri ayrı krater)
			for n in (1 if i == 0 else 3):
				pj.after(n * 0.12, func():
					if not pj.live(who):
						return
					var from: Vector3 = _orb_at(who, 3 + n)
					var h = Node3D.new()
					h.add_child(K._tsb_ball(0.42))
					var aim: Vector3 = ((tp + side * (n - 1) * 0.8) - from).normalized()
					pj.shot(who, from, aim, 38.0, h, _info(dmg, 0.9 if i == 0 else 0.55, {"knock": 6.0}), tg, false, 1.0, func(p, e):
						_blast(pj, host, p, 0.9 if i == 0 else 0.75, 4, aim)
						for e2 in pj.hit(who, p, 1.8, _info(dmg, 0.35, {"knock": 7.0, "launch": 3.0})):
							_nullify(pj, e2)
						_nullify(pj, e)))
		1:   # şakujō: asa önde yay çizer, ucu yeri sıyırır: yay boyunca üç yarık + kıvılcım gibi taş
			var hp: Vector3 = pj.hand_pos(who, true)
			var stf: Node3D = K._tsb_staff()
			host.add_child(stf)
			stf.global_position = hp
			stf.look_at(hp + f, Vector3.UP)
			stf.rotate_object_local(Vector3.UP, 1.2)
			stf.scale = Vector3(1, 1, 0.2)
			var tw := stf.create_tween()
			tw.tween_property(stf, "scale", Vector3.ONE, 0.08)
			tw.tween_method(func(a): if is_instance_valid(stf): stf.rotation.y = a, stf.rotation.y, stf.rotation.y - 2.4, 0.16)
			tw.tween_callback(stf.queue_free)
			var g: Vector3 = me + f * 1.6
			g.y = _gy(host, g)
			for k in 3:
				_crack(host, g + side * (k - 1) * 0.9, f.rotated(Vector3.UP, (1 - k) * 0.35), 3.2, 0.12)
			_rocks(host, g, 5, 0.8)
			pj.shake(0.2)
			for e in pj.hit(who, me + Vector3.UP + f * 2.0, 2.4, _info(dmg, 1.2, {"knock": 9.0})):
				_nullify(pj, e)
		2:   # Gudōkasa itişi: kalkan önde açılır, önündeki hava patlar; yerde ileri uzun yarık
			var c0: Vector3 = me + Vector3.UP * 1.1 + f * 1.4
			var b: MeshInstance3D = K._tsb_ball(0.3)
			host.add_child(b)
			b.global_position = c0
			b.look_at(c0 + f, Vector3.UP)
			var tw2 := b.create_tween()
			tw2.tween_property(b, "scale", Vector3(5.0, 5.0, 0.5), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw2.tween_interval(0.2)
			tw2.tween_property(b, "scale", Vector3.ONE * 0.05, 0.15)
			tw2.tween_callback(b.queue_free)
			pj.after(0.1, func(): _blast(pj, host, c0 + f * 1.2, 1.0, 2, f))
			_crack(host, me + f * 0.8, f, 5.0, 0.16)
			for e in pj.hit(who, c0 + f * 0.8, 2.2, _info(dmg, 0.8, {"knock": 16.0, "launch": 3.0})):
				_nullify(pj, e)
		3:   # avuç yere: elden hedefe doğru yer yarılır, yarık hedefin altına varınca kara mızrak fışkırır, yer patlar
			var g0: Vector3 = me + f * 0.7
			var gt: Vector3 = (tg.global_position if tg else me + f * 6.0)
			gt.y = _gy(host, gt + Vector3.UP)
			var dl: float = maxf(1.0, Vector3(gt.x - g0.x, 0, gt.z - g0.z).length())
			_crack(host, g0, gt - g0, dl, 0.2)
			pj.shake(0.25)
			pj.after(clampf(dl * 0.03, 0.08, 0.3), func():
				if not pj.live(who):
					return
				var sp: Node3D = K._tsb_staff()
				host.add_child(sp)
				sp.global_position = gt - Vector3.UP * 1.2
				sp.look_at(gt + Vector3.UP * 3.0, Vector3.FORWARD)
				var tw3 := sp.create_tween()
				tw3.tween_property(sp, "global_position", gt + Vector3.UP * 0.6, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw3.tween_interval(0.35)
				tw3.tween_callback(sp.queue_free)
				_blast(pj, host, gt + Vector3.UP * 0.3, 1.2, 5)
				for e in pj.hit(who, gt + Vector3.UP, 1.8, _info(dmg, 1.1, {"knock": 2.0, "launch": 8.0})):
					_nullify(pj, e))
		5:   # bitiriş: dokuz küre hedefin çevresinde halka olur, içe çöker, dev patlama, yer yıldız gibi yarılır
			var cen: Vector3 = tp if tg else me + Vector3.UP + f * 4.0
			var orbs := []
			for k in 9:
				var a := TAU * k / 9.0
				var ob: MeshInstance3D = K._tsb_ball(0.35)
				host.add_child(ob)
				ob.global_position = cen + Vector3(cos(a), 0.3 * sin(k * 1.7), sin(a)) * 2.6
				orbs.append(ob)
			if tg:
				pj.st(tg, "bind", 0.6)
			pj.after(0.35, func():
				for ob in orbs:
					if is_instance_valid(ob):
						var tw4: Tween = ob.create_tween()
						tw4.tween_property(ob, "global_position", cen, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
						tw4.tween_callback(ob.queue_free)
				pj.after(0.15, func():
					_blast(pj, host, cen, 2.2, 8)
					pj.after(0.12, func(): _blast(pj, host, cen + Vector3.UP * 0.5, 1.3, 0))
					for e in pj.hit(who, cen, 2.6, _info(dmg, 2.0, {"knock": 10.0, "launch": 5.0})):
						_nullify(pj, e)))
