extends RefCounted
## Mugen Tsukuyomi (Sonsuz Ay Okuyucu) — kanon: On Kuyruk jinchūrikisi (Madara / Kaguya) Rinne Sharingan'ı aya yansıtır;
## ayın ışığına bakan herkes sonsuz rüyaya düşer, Tanrı Ağacı'nın kökleri (Shinju) onları kozaya sarar. Rinnegan sahibi
## ve gözü ayın ışığından korunan etkilenmez. Oyunda: On Kuyruk jinchūrikisi + Rinnegan şart; 400 m çevredeki düşmanlar
## uzun süre rüyada (bağlı, chakrası emilir), kozaya sarılır. Görünen her şey bu dosyada sıfırdan üretilir:
## kızıl ay + yüzeyinde dönen halkalar ve dokuz tomoe, gökten inen ışık sütunu, yerden yükselip spiral sarılan kök lifleri.

const RANGE := 400.0
const DUR := 24.0
const ROOT := Color(0.86, 0.82, 0.74)
const ROOT_D := Color(0.55, 0.5, 0.44)


static func cast(pj, c: Node3D, _t: Node3D) -> void:
	if c == Game.player and not (bool(Game.profile.get("jubi_jinchuriki", false)) and Progress.has_eye("rinnegan")):
		Hud.msg("Mugen Tsukuyomi için On Kuyruk jinchūrikisi ve Rinnegan gerekli.", Color(1.0, 0.6, 0.5))
		return
	pj.busy(c, 2.0)
	var host: Node = c.get_tree().current_scene
	var moon := _moon(host, c.global_position)
	# kızıl gök: ekran tonu yükselir, rüya boyunca kalır, sonra söner
	var tw := moon.create_tween()
	tw.tween_method(func(a): WorldJubi._tint(a), 0.0, 0.55, 1.4)
	tw.tween_interval(DUR - 3.0)
	tw.tween_method(func(a): WorldJubi._tint(a), 0.55, 0.0, 1.6)
	tw.tween_callback(func(): WorldJubi._tint(0.0))
	pj.shake(0.8)
	Sfx.play("chakra", c.global_position, 0.35)
	pj.after(1.4, func():
		if not pj.live(c):
			return
		var n := 0
		for e in pj.enemies_near(c, c.global_position, RANGE):
			if not is_instance_valid(e) or e.is_dead():
				continue
			if e.get_meta("eyes", {}).get("kind", 0) == 3 or (e.has_method("has_eye") and e.has_eye("rinnegan")):
				continue   # kanon: Rinnegan sahibi rüyaya düşmez
			n += 1
			if e.has_method("apply_status"):
				e.set_meta("mugen_hold", true)   # kanon: rüya süresince tutar (ortak kitleme sınırından muaf)
				e.apply_status("bind", DUR)
				var we: WeakRef = weakref(e)
				e.get_tree().create_timer(DUR).timeout.connect(func():
					var x = we.get_ref()
					if x != null and is_instance_valid(x):
						x.remove_meta("mugen_hold"))
			if e.get("chakra") != null:
				e.set("chakra", maxf(0.0, float(e.get("chakra")) - 40.0))   # saf genjutsu: hasar yok, rüyada chakrası emilir
			Combat.popup_text(e.global_position + Vector3.UP * 2.6, "Sonsuz rüya!", Color(1.0, 0.45, 0.4))
			_cocoon(host, e, DUR)
		Hud.banner("MUGEN TSUKUYOMI", "Ay kızıl bir gözle parladı: çevrendeki %d kişi sonsuz rüyaya düştü." % n, Color(0.95, 0.35, 0.3)))


## Gökte kızıl ay: yüzeyinde Rinnegan halkaları ve dokuz tomoe (kendi ağı), ışığı yere iner
static func _moon(host: Node, at: Vector3) -> Node3D:
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = at + Vector3(0, 520, -900)
	var mb := MB.new()
	mb.add("sphere", Vector3.ZERO, Vector3.ONE * 150.0, Color(0.95, 0.3, 0.22), Vector3.ZERO, 32)
	var face := Vector3(0, 0, -1)   # oyuncuya bakan yüz (look_at -Z eksenini oyuncuya çevirir)
	var ub := Vector3.UP
	var rb := Vector3.RIGHT
	for ring in 4:   # Rinnegan halkaları: yüzeye yatık, koyu
		var rr := 14.0 + ring * 15.0
		for i in 160:
			var a := TAU * i / 160.0
			var p := face * 76.2 + (rb * cos(a) + ub * sin(a)) * rr
			mb.add("sphere", p, Vector3(4.2, 4.2, 1.2), Color(0.35, 0.04, 0.05), Vector3.ZERO, 6)
	for k in 9:   # dokuz tomoe: halkalar üstünde üçerli
		var ring_r := 29.0 + (k / 3) * 15.0
		var a2 := TAU * (k % 3) / 3.0 + (k / 3) * 0.6
		var p2 := face * 76.5 + (rb * cos(a2) + ub * sin(a2)) * ring_r
		mb.add("sphere", p2, Vector3(7.0, 7.0, 2.0), Color(0.05, 0.02, 0.02), Vector3.ZERO, 10)
	var mi := MeshInstance3D.new()
	var mm := StandardMaterial3D.new()   # ay kendi ışığıyla parlar (sisin / gök tonunun altında kalıp solmasın)
	mm.vertex_color_use_as_albedo = true
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.emission_enabled = true
	mm.emission = Color(0.9, 0.15, 0.1)
	mm.emission_energy_multiplier = 0.6
	mm.disable_fog = true
	mi.mesh = mb.build(mm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	root.look_at(at, Vector3.UP)
	root.scale = Vector3.ONE * 0.4
	var st := root.create_tween()
	st.tween_property(root, "scale", Vector3.ONE * 2.2, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	st.tween_property(mi, "rotation:z", TAU * 0.25, DUR - 3.0)   # halkalar yavaşça döner
	st.tween_property(root, "scale", Vector3.ONE * 0.01, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	st.tween_callback(root.queue_free)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.35, 0.3)
	l.light_energy = 2.5
	l.omni_range = 1400.0
	root.add_child(l)
	return root


## Tanrı Ağacı kökleri: hedefin ayaklarından yükselen 7 lif spiral sarılarak kozayı örer; süre bitince kurur, dökülür
static func _cocoon(host: Node, e: Node3D, dur: float) -> void:
	var h: float = maxf(1.6, float(e.get("height")) if e.get("height") != null else 1.8)
	var r: float = maxf(0.45, float(e.get("radius")) if e.get("radius") != null else 0.45) + 0.18
	var base := e.global_position
	base.y = Game.ground_height(base.x, base.z)
	var mb := MB.new()
	for s in 7:
		var pts := []
		var rad := []
		var a0 := TAU * s / 7.0 + randf_range(-0.2, 0.2)
		for i in 14:
			var u := float(i) / 13.0
			var bulge := sin(u * PI) * 0.35 + 0.65   # orta şişkin, tepede ve dipte toplanır (koza)
			var a := a0 + u * (2.6 + s * 0.08)
			var rr := r * bulge * (1.0 - 0.75 * smoothstep(0.82, 1.0, u))
			pts.append(Vector3(cos(a) * rr, u * (h + 0.2) - 0.15, sin(a) * rr))
			rad.append(lerpf(0.11, 0.05, u) * (1.0 + 0.2 * sin(u * 9.0 + s)))
		LazyFx.g("Loft").tube(mb, pts, rad, ROOT if s % 2 == 0 else ROOT_D, 6, 2, true, true)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.build(Props.toon())
	host.add_child(mi)
	mi.global_position = base
	mi.scale = Vector3(1, 0.02, 1)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.5, dur - 2.6))
	tw.tween_property(mi, "scale", Vector3(1.15, 0.02, 1.15), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
	var w: WeakRef = weakref(e)
	var follow := Timer.new()
	follow.wait_time = 0.2
	follow.autostart = true
	mi.add_child(follow)
	follow.timeout.connect(func():
		var x = w.get_ref()
		if x != null and is_instance_valid(x) and not x.is_dead():
			var p: Vector3 = x.global_position
			p.y = Game.ground_height(p.x, p.z)
			mi.global_position = p)
