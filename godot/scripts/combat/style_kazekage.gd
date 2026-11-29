extends RefCounted
## Kazekage ailesinin iki Jiton soyu için dövüş tarzı vuruşları (KeyedCombos._style_strike çağırır; oyuncu ve yapay zekâ aynı).
## Malzeme / yapı taşı Jiton'un kendi kütüphanesinden (JitonLib: altın / demir gövde, taneler, topak / diken / kıymık / boru /
## dalga ağları); her vuruşun şekli, hareketi ve sahnesi burada, birbirinden ayrı. Başka doğanın ya da ortak efekt yardımcısı yok.
## Kaynak: Narutopedia (refs/styles/text/kazekage_Rasa.txt, kazekage_Third_Kazekage.txt, sabaku.txt).
##  Altın Kum (Rasa): dar hızlı akıntıdan dev dalgaya, kalın barikat; altın kumdan AĞIRDIR — Gaara soyunun kumunu bastırır.
##  Demir Kum (Üçüncü Kazekage): Shukaku kumunu örnek alır; demir kumu silaha (diken, çekiç) biçimlendirir, hedefi ezer,
##  ince demir kumu yağmuru (Satetsu Shigure), her yöne dallanan dikenler (Satetsu Kaihō), mıknatısla çeker.


static func _pj():
	return LazyFx.g("PathJutsu").get_pinst()


static func _info(dmg: float, mul: float, extra := {}) -> Dictionary:
	var d = {"dmg": dmg * mul, "element": "jiton", "knock": 3.0, "kind": "light", "hitstop": 0.02}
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


## Gaara soyunun kumunu kullanan biri mi (oyuncu: Kazekage ailesi + kum soyu; NPC: kum soyu teknikleri)
static func _sand_user(e: Node3D) -> bool:
	if e == Game.player:
		return String(Game.profile.get("clan", "")) == "sabaku" and String(Game.profile.get("sand_line", "suna")) in ["", "suna"]
	var a = e.get("arch")
	if not (a is Dictionary) or String(a.get("clan", "")) != "sabaku":
		return false
	return line_of_jutsu(a.get("jutsu", []) if a.get("jutsu") is Array else []) == "suna"


## NPC'nin soyu: bildiği tekniklerden (Kazekage ailesi NPC'si tek soy seçer)
static func line_of_jutsu(jl: Array) -> String:
	for jid in jl:
		var l: String = ClanWorld.sand_line_of(String(jid))
		if l != "":
			return l
	return "suna"


## Kanon: altın tozu kumdan ağırdır (Rasa Shukaku'yu böyle durdurdu) — kum kullanana isabet onu ayrıca sersemletir
static func _gold_weighs(pj, e: Node3D) -> void:
	if pj.live(e) and _sand_user(e):
		pj.st(e, "stun", 0.6)
		Combat.popup_text(e.global_position + Vector3.UP * 2.4, "Altın tozu kumu bastırdı!", Color(1.0, 0.82, 0.3))


# ====================================================================== ALTIN KUM (Rasa)
static func sakin(i: int, who: Node3D, dmg: float, f: Vector3, side: Vector3) -> void:
	var pj = _pj()
	if pj == null:
		return
	var tg = _foe(who, 18.0)
	var tp: Vector3 = tg.global_position if tg else who.global_position + f * 7.0
	match i:
		0:   # Sakin Tsubute: avuçta dönen altın üç ağır topağa sıkışır, yelpaze halinde fırlar; isabet yavaşlatır
			var hp: Vector3 = pj.hand_pos(who, true)
			LazyFx.g("JitonLib").gather(pj, hp, 0.6, 30, 0.18, true)
			pj.after(0.12, func():
				if not pj.live(who):
					return
				var from: Vector3 = pj.hand_pos(who, true) + f * 0.3
				var aim: Vector3 = ((tp + Vector3.UP) - from).normalized()
				for k in 3:
					var h = Node3D.new()
					var lm = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").lump_mesh(1.0, 400 + k, 0.3, 8, 6), LazyFx.g("JitonLib").gold_mat(0.02, 1.0))
					lm.scale = Vector3.ONE * 0.3
					h.add_child(lm)
					var pr = pj.shot(who, from, aim.rotated(Vector3.UP, (k - 1) * 0.07), 30.0, h, _info(dmg, 0.45, {"knock": 2.0}), null, false, 1.0,
						func(pos, e):
							LazyFx.g("JitonLib").grains(pj, pos, 14, {"gold": true, "r": 0.2, "dir": Vector3.UP, "spread": 80.0, "vmin": 1.5, "vmax": 3.5, "g": 10.0, "life": 0.45, "size": 0.07})
							if pj.live(e):
								pj.st(e, "slow", 0.9)
								_gold_weighs(pj, e))
					pr.spin = Vector3(randf_range(4, 8), randf_range(4, 8), 0))
		1:   # Sakin Ryūsa: ayak dibinden yere yapışık dar altın akıntı kıvrılarak hedefe koşar, ucu kabarıp savurur
			var a: Vector3 = pj.gp(who.global_position + f * 0.8)
			var b: Vector3 = pj.gp(tp)
			var n = 12
			var sw = randf_range(0.7, 1.2) * (1.0 if randf() < 0.5 else -1.0)
			var pts = []
			var rad = []
			for k in n:
				var u = float(k) / (n - 1)
				var p = pj.gp(a.lerp(b, u) + side * sin(u * PI * 1.4) * sw * (1.0 - u * 0.5)) + Vector3.UP * (0.15 + 0.3 * u * u)
				pts.append(p - a)
				rad.append(lerpf(0.14, 0.3, u) * (1.0 + 0.2 * sin(u * 12.0)))
			var arm = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").tube_mesh(pts, rad, 7, 0.25, 410), LazyFx.g("JitonLib").gold_mat(0.025, 3.0))
			LazyFx.g("JitonLib").put(pj, arm, a)
			LazyFx.g("JitonLib").grow_in(arm, 0.24)
			LazyFx.g("JitonLib").near_fade(arm, 3.0)
			var tw = arm.create_tween()
			tw.tween_interval(0.42)
			tw.tween_method(LazyFx.g("JitonLib").pf(arm, "tail"), 0.0, 1.05, 0.32)
			tw.tween_callback(arm.queue_free)
			pj.after(0.24, func():
				LazyFx.g("JitonLib").grains(pj, b + Vector3.UP * 0.4, 60, {"gold": true, "r": 0.5, "dir": Vector3.UP, "spread": 50.0, "vmin": 3.0, "vmax": 7.0, "g": 12.0, "life": 0.7, "size": 0.08})
				for e in pj.hit(who, b + Vector3.UP * 0.8, 1.7, _info(dmg, 1.0, {"knock": 7.0, "launch": 3.0, "kind": "heavy", "dir": f})):
					_gold_weighs(pj, e)
				LazyFx.g("JitonLib").patch(pj, b, 1.8, 1, 2.0, 0.15))
		2:   # Sakin Omori: hedefin üstünde altın bulutu toplanır, üstüne çöküp ağır kabuk olur — hedef yere çivilenir
			LazyFx.g("JitonLib").cloud(pj, tp + Vector3.UP * 2.6, 1.0, 40, 0.5, true)
			pj.after(0.3, func():
				var shell = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").lump_mesh(1.0, 420, 0.25, 10, 7), LazyFx.g("JitonLib").gold_mat(0.03, 1.5))
				var q: Vector3 = tg.global_position if pj.live(tg) else tp
				LazyFx.g("JitonLib").put(pj, shell, q + Vector3.UP * 2.4)
				shell.scale = Vector3(0.9, 0.5, 0.9)
				var st = shell.create_tween()
				st.tween_property(shell, "global_position", q + Vector3.UP * 0.6, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				st.parallel().tween_property(shell, "scale", Vector3(0.75, 0.95, 0.75), 0.14)
				LazyFx.g("JitonLib").crumble(shell, 0.8, 0.5, shell)
				pj.after(0.14, func():
					LazyFx.g("JitonLib").patch(pj, q, 1.6, 1, 2.2, 0.1)
					pj.shake(0.25)
					for e in pj.hit(who, q + Vector3.UP * 0.8, 1.5, _info(dmg, 0.9, {"knock": 0.5, "kind": "heavy"})):
						pj.st(e, "slow", 2.0)
						pj.st(e, "bind", 0.5)
						_gold_weighs(pj, e)))
		3:   # Kusakin Heki: önünde kalın altın barikat yükselir ve rakiplerin üstüne öne devrilir
			var wp: Vector3 = pj.gp(who.global_position + f * 1.8)
			var wall = Node3D.new()
			LazyFx.g("JitonLib").put(pj, wall, wp)
			wall.look_at(wp + f, Vector3.UP)
			var rg = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").ridge_mesh(3.2, 2.2, 1.3, 6, 430), LazyFx.g("JitonLib").gold_mat(0.035, 0.8))
			wall.add_child(rg)
			rg.rotation.y = PI * 0.5
			LazyFx.g("JitonLib").grow_in(rg, 0.2)
			var wt = wall.create_tween()
			wt.tween_interval(0.25)
			wt.tween_property(wall, "rotation:x", wall.rotation.x - 1.35, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			LazyFx.g("JitonLib").crumble(rg, 0.75, 0.45, wall)
			pj.after(0.45, func():
				var lp: Vector3 = pj.gp(wp + f * 1.6)
				LazyFx.g("JitonLib").grains(pj, lp + Vector3.UP * 0.3, 90, {"gold": true, "r": 1.4, "dir": Vector3.UP, "spread": 70.0, "vmin": 2.0, "vmax": 6.0, "g": 12.0, "life": 0.8, "size": 0.09})
				LazyFx.g("JitonLib").patch(pj, lp, 2.4, 1, 2.5, 0.1)
				pj.shake(0.4)
				for e in pj.hit(who, lp + Vector3.UP * 0.6, 2.2, _info(dmg, 1.3, {"knock": 4.0, "kind": "heavy", "stun": 0.3})):
					_gold_weighs(pj, e))
		4:   # Sakin Tsunami: kıvrık tepeli altın dalga ileri yuvarlanır, yolundakileri savurur
			var o: Vector3 = pj.gp(who.global_position + f * 1.0)
			var wv = Node3D.new()
			LazyFx.g("JitonLib").put(pj, wv, o)
			wv.look_at(o + f, Vector3.UP)
			var prof = [Vector2(-0.6, 0.0), Vector2(-0.2, 0.7), Vector2(0.2, 1.4), Vector2(0.5, 1.7), Vector2(0.8, 1.5)]
			var cm = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").curl_mesh(3.4, prof, [0.5, 0.45, 0.35, 0.22, 0.1], 9, 440), LazyFx.g("JitonLib").gold_mat(0.03, 3.0))
			cm.rotation.y = PI
			wv.add_child(cm)
			LazyFx.g("JitonLib").grow_in(cm, 0.15)
			var vt = wv.create_tween()
			vt.tween_property(wv, "global_position", pj.gp(o + f * 8.5), 0.6)
			LazyFx.g("JitonLib").crumble(cm, 0.5, 0.35, wv)
			var struck = []
			pj.every(0.6, 0.06, func(_k, _n):
				if not is_instance_valid(wv):
					return
				var q: Vector3 = pj.gp(wv.global_position)
				wv.global_position.y = q.y
				LazyFx.g("JitonLib").grains(pj, q + Vector3.UP * 0.5, 10, {"gold": true, "r": 1.2, "dir": Vector3.UP + f, "spread": 40.0, "vmin": 2.0, "vmax": 4.0, "g": 10.0, "life": 0.5, "size": 0.08})
				for e in pj.hit(who, q + Vector3.UP * 0.8, 1.9, _info(dmg, 1.0, {"knock": 9.0, "launch": 2.5, "kind": "heavy", "dir": f}), struck):
					struck.append(e)
					_gold_weighs(pj, e), Callable())
			pj.shake(0.3)
		5:   # Ōgon Sōsō: altın tozu hedefi küre içine alır, avuç kapanınca sıkıştırır (bitiriş)
			if tg == null:
				return
			LazyFx.g("JitonLib").gather(pj, tp + Vector3.UP, 2.2, 70, 0.35, true)
			pj.st(tg, "bind", 0.9)
			pj.after(0.32, func():
				if not pj.live(tg):
					return
				var q: Vector3 = tg.global_position + Vector3.UP * 0.9
				var orb = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").lump_mesh(1.0, 450, 0.18, 14, 10), LazyFx.g("JitonLib").gold_mat(0.04, 2.0))
				LazyFx.g("JitonLib").put(pj, orb, q)
				orb.scale = Vector3.ONE * 0.4
				var ot = orb.create_tween()
				ot.tween_property(orb, "scale", Vector3.ONE * 1.35, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				ot.tween_interval(0.22)
				ot.tween_property(orb, "scale", Vector3.ONE * 0.95, 0.07).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
				LazyFx.g("JitonLib").crumble(orb, 0.55, 0.45, orb)
				pj.after(0.45, func():
					pj.shake(0.5)
					LazyFx.g("JitonLib").shards(pj, q, 10, 0.18, 7.0, true, 0.6, 0.9)
					LazyFx.g("JitonLib").grains(pj, q, 140, {"gold": true, "r": 1.0, "dir": Vector3.UP, "spread": 180.0, "vmin": 3.0, "vmax": 9.0, "g": 12.0, "life": 0.9, "size": 0.09})
					for e in pj.hit(who, q, 1.8, _info(dmg, 2.0, {"knock": 5.0, "kind": "heavy", "bleed": 1.5})):
						_gold_weighs(pj, e)))


# ====================================================================== DEMİR KUM (Üçüncü Kazekage)
static func satetsu(i: int, who: Node3D, dmg: float, f: Vector3, side: Vector3) -> void:
	var pj = _pj()
	if pj == null:
		return
	var tg = _foe(who, 16.0)
	var tp: Vector3 = tg.global_position if tg else who.global_position + f * 6.0
	match i:
		0:   # Satetsu Shigure: parmak uçlarında toplanan ince demir kumu, sert iğne taneleri halinde yağar
			var hp: Vector3 = pj.hand_pos(who, true)
			LazyFx.g("JitonLib").gather(pj, hp, 0.5, 26, 0.12, false)
			pj.after(0.1, func():
				if not pj.live(who):
					return
				var from: Vector3 = pj.hand_pos(who, true) + f * 0.25
				var aim: Vector3 = ((tp + Vector3.UP) - from).normalized()
				for k in 7:
					var h = Node3D.new()
					var sp = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").spike_mesh(0.34, 0.05, 4, 0.2, 500 + k), LazyFx.g("JitonLib").iron_mat(0.015))
					sp.rotation.x = -PI * 0.5
					h.add_child(sp)
					var dk: Vector3 = aim.rotated(Vector3.UP, randf_range(-0.12, 0.12)).rotated(side, randf_range(-0.06, 0.08))
					pj.after(k * 0.025, func():
						if pj.live(who):
							pj.shot(who, from, dk, 44.0, h, _info(dmg, 0.22, {"knock": 0.8}), null, false, 0.9,
								func(pos, _e):
									LazyFx.g("JitonLib").grains(pj, pos, 8, {"r": 0.12, "dir": Vector3.UP, "spread": 90.0, "vmin": 1.0, "vmax": 3.0, "g": 10.0, "life": 0.35, "size": 0.05}))))
		1:   # Kurogane no Toge: hedefin altından dallanan demir kumu dikenleri fışkırır
			var c0: Vector3 = pj.gp(tp)
			LazyFx.g("JitonLib").patch(pj, c0, 1.6, 0, 1.6, 0.12)
			pj.after(0.14, func():
				for k in 6:
					var a = TAU * k / 6.0 + randf_range(-0.3, 0.3)
					var base: Vector3 = pj.gp(c0 + Vector3(cos(a), 0, sin(a)) * randf_range(0.2, 0.9))
					var sp = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").spike_mesh(randf_range(1.2, 1.9), randf_range(0.1, 0.16), 5, 0.25, 510 + k), LazyFx.g("JitonLib").iron_mat(0.03))
					LazyFx.g("JitonLib").put(pj, sp, base)
					LazyFx.g("JitonLib").aim_y(sp, (Vector3(cos(a), 0, sin(a)) * 0.45 + Vector3.UP).normalized())
					LazyFx.g("JitonLib").grow_in(sp, 0.1, k * 0.02)
					LazyFx.g("JitonLib").crumble(sp, 0.55, 0.4, sp)
				for e in pj.hit(who, c0 + Vector3.UP * 0.8, 1.5, _info(dmg, 1.0, {"knock": 2.0, "launch": 7.0, "kind": "heavy", "bleed": 1.0})):
					pass)
		2:   # Jiryoku Hiki: mıknatıs alanı hedefi çeker, gelen rakibe demir kumu kaplı yumruk
			if tg == null:
				return
			LazyFx.g("JitonLib").field_loops(pj, tg.global_position + Vector3.UP, (who.global_position - tg.global_position).normalized(), 0.7, 3, 0.4)
			LazyFx.g("JitonLib").arc(pj, pj.hand_pos(who, true), tg.global_position + Vector3.UP, 0.05, 0.3)
			if tg is CharacterBody3D:
				var pull: Vector3 = (who.global_position - tg.global_position)
				pull.y = 0.0
				tg.velocity = pull.normalized() * minf(16.0, pull.length() * 4.0) + Vector3.UP * 2.0
			pj.after(0.24, func():
				if not pj.live(who):
					return
				var q: Vector3 = who.global_position + Vector3.UP * 1.1 + f * 1.2
				var fist = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").lump_mesh(1.0, 520, 0.3, 9, 7), LazyFx.g("JitonLib").iron_mat(0.03, 2.0))
				LazyFx.g("JitonLib").put(pj, fist, q)
				fist.scale = Vector3.ONE * 0.35
				var ft = fist.create_tween()
				ft.tween_property(fist, "scale", Vector3.ONE * 0.6, 0.08)
				LazyFx.g("JitonLib").crumble(fist, 0.2, 0.3, fist)
				pj.hit(who, q, 1.4, _info(dmg, 1.1, {"knock": 9.0, "kind": "heavy", "dir": f})))
		3:   # Satetsu Tsuchi: demir kumundan dev çekiç başı kurulur, yay çizerek önüne iner
			var piv: Vector3 = who.global_position + Vector3.UP * 1.3
			var ham = Node3D.new()
			LazyFx.g("JitonLib").put(pj, ham, piv)
			ham.look_at(piv + f, Vector3.UP)
			var head = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").lump_mesh(1.0, 530, 0.35, 10, 7), LazyFx.g("JitonLib").iron_mat(0.035, 1.5))
			head.position = Vector3(0, 2.0, -0.6)
			head.scale = Vector3(0.7, 0.55, 0.55)
			ham.add_child(head)
			var hn = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").tube_mesh([Vector3.ZERO, Vector3(0, 1.0, -0.3), Vector3(0, 1.8, -0.55)], [0.12, 0.1, 0.14], 6, 0.2, 531), LazyFx.g("JitonLib").iron_mat(0.025, 2.0))
			ham.add_child(hn)
			LazyFx.g("JitonLib").grow_in(hn, 0.12)
			ham.rotation.x += 0.9
			var ht = ham.create_tween()
			ht.tween_interval(0.12)
			ht.tween_property(ham, "rotation:x", ham.rotation.x - 2.4, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			LazyFx.g("JitonLib").crumble(head, 0.45, 0.35, ham)
			LazyFx.g("JitonLib").crumble(hn, 0.45, 0.35)
			pj.after(0.3, func():
				var lp: Vector3 = pj.gp(who.global_position + f * 2.4) if pj.live(who) else pj.gp(piv + f * 2.4)
				LazyFx.g("JitonLib").patch(pj, lp, 1.8, 2, 2.0, 0.08)
				LazyFx.g("JitonLib").grains(pj, lp + Vector3.UP * 0.3, 60, {"r": 0.8, "dir": Vector3.UP, "spread": 70.0, "vmin": 2.0, "vmax": 6.0, "g": 12.0, "life": 0.6, "size": 0.07})
				pj.shake(0.45)
				pj.hit(who, lp + Vector3.UP * 0.7, 2.0, _info(dmg, 1.5, {"knock": 6.0, "launch": 3.0, "kind": "heavy", "stun": 0.3})))
		4:   # Satetsu Kekkai: hedefin çevresinde yassı demir kıymıklar belirir, içe kapanıp kafes kurar (bağlar)
			if tg == null:
				return
			var q0: Vector3 = tg.global_position
			for k in 6:
				var a = TAU * k / 6.0
				var dirk = Vector3(cos(a), 0, sin(a))
				var bl = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").blade_mesh(1.7, 0.4, 0.05, 540 + k, 0.2), LazyFx.g("JitonLib").iron_mat(0.025))
				LazyFx.g("JitonLib").put(pj, bl, q0 + dirk * 1.6)
				LazyFx.g("JitonLib").aim_y(bl, (Vector3.UP * 1.0 - dirk * 0.55).normalized())
				LazyFx.g("JitonLib").grow_in(bl, 0.16, k * 0.02)
				var bt = bl.create_tween()
				bt.tween_interval(0.18)
				bt.tween_property(bl, "global_position", q0 + dirk * 0.65, 0.1)
				LazyFx.g("JitonLib").crumble(bl, 1.0, 0.4, bl)
			pj.after(0.28, func():
				if pj.live(tg):
					pj.st(tg, "bind", 1.0)
				pj.hit(who, q0 + Vector3.UP, 1.3, _info(dmg, 0.8, {"knock": 0.0, "bleed": 1.0})))
		5:   # Satetsu Kaihō: hedefte kara demir kumu küresi toplanır, her yöne dallanan dikenlerle patlar (bitiriş)
			if tg == null:
				return
			var q: Vector3 = tg.global_position + Vector3.UP * 1.0
			LazyFx.g("JitonLib").gather(pj, q, 2.0, 80, 0.3, false)
			LazyFx.g("JitonLib").magnetize(pj, who, tg, 1.0, "", 1)
			var core = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").lump_mesh(1.0, 550, 0.2, 12, 9), LazyFx.g("JitonLib").iron_mat(0.04, 2.5))
			LazyFx.g("JitonLib").put(pj, core, q)
			core.scale = Vector3.ONE * 0.2
			var ct = core.create_tween()
			ct.tween_property(core, "scale", Vector3.ONE * 0.9, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			LazyFx.g("JitonLib").crumble(core, 0.45, 0.3, core)
			pj.after(0.32, func():
				var c2: Vector3 = tg.global_position + Vector3.UP if pj.live(tg) else q
				for k in 14:
					var d = Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)).normalized()
					var sp = LazyFx.g("JitonLib").gi(LazyFx.g("JitonLib").spike_mesh(randf_range(1.4, 2.4), randf_range(0.08, 0.14), 5, 0.25, 560 + k), LazyFx.g("JitonLib").iron_mat(0.03))
					LazyFx.g("JitonLib").put(pj, sp, c2)
					LazyFx.g("JitonLib").aim_y(sp, d)
					LazyFx.g("JitonLib").grow_in(sp, 0.08)
					LazyFx.g("JitonLib").crumble(sp, 0.6, 0.4, sp)
				pj.shake(0.55)
				pj.hit(who, c2, 2.4, _info(dmg, 2.0, {"knock": 8.0, "launch": 4.0, "kind": "heavy", "bleed": 2.0})))
