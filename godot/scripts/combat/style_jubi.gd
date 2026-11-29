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


static func strike(i: int, who: Node3D, dmg: float, f: Vector3, side: Vector3) -> void:
	var pj = _pj()
	var K = _K()
	if pj == null or K == null:
		return
	var host: Node = who.get_tree().current_scene
	var tg = _foe(who, 14.0)
	var tp: Vector3 = (tg.global_position + Vector3.UP) if tg else who.global_position + Vector3.UP + f * 6.0
	match i:
		0, 4:   # Gudōdama atışı (4: üç küre art arda)
			for n in (1 if i == 0 else 3):
				pj.after(n * 0.09, func():
					if not pj.live(who):
						return
					var from: Vector3 = _orb_at(who, 3 + n)
					var h = Node3D.new()
					h.add_child(K._tsb_ball(0.42))
					var aim: Vector3 = (tp - from).normalized()
					pj.shot(who, from, aim, 34.0, h, _info(dmg, 0.9 if i == 0 else 0.55, {"knock": 6.0}), tg, false, 1.0, func(p, e):
						K._tsb_erase(host, p, 1.0)
						_nullify(pj, e)))
		1:   # şakujō: küre elde asaya uzar, önde yay çizer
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
			for e in pj.hit(who, who.global_position + Vector3.UP + f * 2.0, 2.2, _info(dmg, 1.2, {"knock": 9.0})):
				_nullify(pj, e)
		2:   # Gudōkasa itişi: küre önde kalkana yayılır, iter
			var c0: Vector3 = who.global_position + Vector3.UP * 1.1 + f * 1.4
			var b: MeshInstance3D = K._tsb_ball(0.3)
			host.add_child(b)
			b.global_position = c0
			b.look_at(c0 + f, Vector3.UP)
			var tw2 := b.create_tween()
			tw2.tween_property(b, "scale", Vector3(5.0, 5.0, 0.5), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw2.tween_interval(0.2)
			tw2.tween_property(b, "scale", Vector3.ONE * 0.05, 0.15)
			tw2.tween_callback(b.queue_free)
			for e in pj.hit(who, c0 + f * 0.8, 2.0, _info(dmg, 0.8, {"knock": 16.0, "launch": 3.0})):
				_nullify(pj, e)
		3:   # yerden asa: hedefin altından kara mızrak fışkırır
			if tg == null:
				return
			var g: Vector3 = tg.global_position
			g.y = Game.ground_height(g.x, g.z)
			var sp: Node3D = K._tsb_staff()
			host.add_child(sp)
			sp.global_position = g - Vector3.UP * 1.2
			sp.look_at(g + Vector3.UP * 3.0, Vector3.FORWARD)
			var tw3 := sp.create_tween()
			tw3.tween_property(sp, "global_position", g + Vector3.UP * 0.6, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw3.tween_interval(0.35)
			tw3.tween_callback(sp.queue_free)
			K._tsb_erase(host, g + Vector3.UP * 0.3, 1.2)
			for e in pj.hit(who, g + Vector3.UP, 1.4, _info(dmg, 1.1, {"knock": 2.0, "launch": 8.0})):
				_nullify(pj, e)
		5:   # bitiriş: dokuz küre hedefin çevresinde halka olur, içe çöker, değdiği yer silinir
			if tg == null:
				return
			var cen: Vector3 = tg.global_position + Vector3.UP
			var orbs := []
			for k in 9:
				var a := TAU * k / 9.0
				var ob: MeshInstance3D = K._tsb_ball(0.35)
				host.add_child(ob)
				ob.global_position = cen + Vector3(cos(a), 0.3 * sin(k * 1.7), sin(a)) * 2.6
				orbs.append(ob)
			pj.st(tg, "bind", 0.5)
			pj.after(0.35, func():
				for ob in orbs:
					if is_instance_valid(ob):
						var tw4: Tween = ob.create_tween()
						tw4.tween_property(ob, "global_position", cen, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
						tw4.tween_callback(ob.queue_free)
				pj.after(0.15, func():
					K._tsb_erase(host, cen, 2.2)
					pj.shake(0.5)
					for e in pj.hit(who, cen, 2.0, _info(dmg, 2.0, {"knock": 8.0, "launch": 4.0})):
						_nullify(pj, e)))
