extends RefCounted
## UZUV KAYBI (2026-12-10, Discord önerisi "lazim.png"): kol / bacak savaşta kopar ya da kırılır.
## Kanon: Naruto ile Sasuke Son Vadi'de birer kolunu, Danzō kolunu, Kakuzu ipleriyle uzuv diker; protez (Gishu) ve
## Hashirama hücreli kol (Tsunade'nin yaptığı) geri getirir; Kugutsu ustaları gizli silahlı protez takar (Sasori, Kankurō).
## NADİR: yalnız ağır darbe + düşük can + kesici / ağır silah, uzuv kesen teknik ya da çok güçlü rakip; oyuncuda 30 dakikada en fazla bir olay.
## Oyuncu ve NPC aynı kural (AI eşitliği): mühür yavaşlar, iki elli silah tutulmaz, yakın dövüş zayıflar; bacak: yavaş, depar yok, kısa zıplama.
## Görünüş gerçek kemikle: kopan kolun ön kolu (ve eli) PoseOverlay.hide ile dirsekte söner, kütük sargılanır; bacakta tahta takma bacak.
## Durumlar: lost (koptu) · broken (kırık, zamanla / hastanede iyileşir) · prost (Gishu protez) · puppet (Kugutsu protezi: gizli senbon)

const PARTS = ["arm_l", "arm_r", "leg_l", "leg_r"]
const LOWER = {"arm_l": "LeftLowerArm", "arm_r": "RightLowerArm", "leg_l": "LeftLowerLeg", "leg_r": "RightLowerLeg"}
const UPPER = {"arm_l": "LeftUpperArm", "arm_r": "RightUpperArm", "leg_l": "LeftUpperLeg", "leg_r": "RightUpperLeg"}
const TIP = {"arm_l": "LeftHand", "arm_r": "RightHand", "leg_l": "LeftFoot", "leg_r": "RightFoot"}
const NAME = {"arm_l": "sol kolunu", "arm_r": "sağ kolunu", "leg_l": "sol bacağını", "leg_r": "sağ bacağını"}
const NPC_NAME = {"arm_l": "SOL KOLU", "arm_r": "SAĞ KOLU", "leg_l": "SOL BACAĞI", "leg_r": "SAĞ BACAĞI"}
const ARM_W = {"lost": 1.0, "broken": 0.6, "prost": 0.25, "puppet": 0.15}
const LEG_W = {"lost": 1.0, "broken": 0.5, "prost": 0.2, "puppet": 0.12}
const TWO_H = ["heavy", "staff", "dual"]
const CUT = ["sword", "heavy", "blade", "claw", "chain"]
const BREAK_T = 900.0   # kırık: 15 dakikalık oyunla kendiliğinden kaynar (hastane hemen sarar)
const PLAYER_CD = 1800.0
## kanonda uzuv kesen / koparan teknikler (Chidori–Rasengan çarpışması, Danzō'nun rüzgâr kılıcı, Raikiri...)
const SEVER = {"kaze_no_yaiba": 0.22, "raiton_chidori": 0.1, "chidori_eiso": 0.12, "raiton_nagashi": 0.04, "raikiri": 0.1,
	"raikiri_issen": 0.12, "rasengan": 0.05, "zankuha": 0.05, "fuma_kaiten_yaiba": 0.08, "chakura_to_maichimonji": 0.08, "kamui_raikiri": 0.12}

static var _now_cache = 0.0


static func data(a) -> Dictionary:
	if a is Player:
		if not Game.profile.has("limbs"):
			Game.profile["limbs"] = {}
		return Game.profile["limbs"]
	if a != null and is_instance_valid(a) and a is Node:
		if not a.has_meta("limbs"):
			return {}
		return a.get_meta("limbs")
	return {}


static func st(a, part: String) -> String:
	var d: Dictionary = data(a)
	return String((d.get(part, {}) as Dictionary).get("s", "")) if d.has(part) else ""


static func _w(a, parts: Array, table: Dictionary) -> float:
	var d: Dictionary = data(a)
	if d.is_empty():
		return 0.0
	var w = 0.0
	for p in parts:
		w = maxf(w, float(table.get(st(a, p), 0.0)))
	return w


static func arm_bad(a) -> float:
	return _w(a, ["arm_l", "arm_r"], ARM_W)


static func leg_bad(a) -> float:
	return _w(a, ["leg_l", "leg_r"], LEG_W)


## İki elli silah (balta, asa, çift bıçak) tek kolla / kırık kolla tutulmaz
static func no_two_hand(a) -> bool:
	return arm_bad(a) >= 0.6


static func no_two_hand_p(p: Dictionary) -> bool:
	var d: Dictionary = p.get("limbs", {})
	for k in ["arm_l", "arm_r"]:
		if String((d.get(k, {}) as Dictionary).get("s", "")) in ["lost", "broken"]:
			return true
	return false


## El mühürü tek kolla yavaş (kanon: Haku tek elle yapar ama ustalık ister); protez biraz yavaşlatır
static func seal_mul(a, n_seals: int) -> float:
	if n_seals <= 0:
		return 1.0
	return 1.0 + arm_bad(a) * 0.6


static func melee_mul(a) -> float:
	return 1.0 - arm_bad(a) * 0.25


static func melee_mul_p(p: Dictionary) -> float:
	var d: Dictionary = p.get("limbs", {})
	var w = 0.0
	for k in ["arm_l", "arm_r"]:
		w = maxf(w, float(ARM_W.get(String((d.get(k, {}) as Dictionary).get("s", "")), 0.0)))
	return 1.0 - w * 0.25


static func speed_mul(a) -> float:
	return 1.0 - leg_bad(a) * 0.42


static func no_sprint(a) -> bool:
	return leg_bad(a) >= 0.5


static func jump_mul(a) -> float:
	return 1.0 - leg_bad(a) * 0.45


static func any_bad(a) -> bool:
	return not data(a).is_empty()


# ------------------------------------------------------------------ olay
## take_hit sonunda (hasar düştükten sonra, hedef hâlâ ayaktayken) çağrılır: oyuncu ve NPC
static func on_hit(a, info: Dictionary, dmg: float) -> void:
	if dmg <= 0.0 or a == null or not is_instance_valid(a):
		return
	var atk = info.get("attacker")
	if not (atk is Node3D) or not is_instance_valid(atk) or atk == a:
		return
	if a.get("dead") == true or float(a.get("hp")) <= 0.0:
		return
	if info.get("no_sever", false) or info.get("no_link", false):
		return
	for m in ["spar", "duel_rival", "dummy", "friendly_bout"]:
		if a.has_meta(m) or atk.has_meta(m):
			return
	if a is Enemy:
		if String(a.get_meta("faction", "")) == "beast" or float(a.get("size") if a.get("size") != null else 1.0) >= 2.0 or a.has_meta("limb_evt"):
			return
		if a.is_in_group("tailed_beasts") or a.has_meta("jin_full") or a.has_meta("clone"):
			return
	elif a is Player:
		if Time.get_unix_time_from_system() - float(Game.profile.get("limb_evt", 0.0)) < PLAYER_CD:
			return
	else:
		return
	var mh = maxf(1.0, float(a.get("max_hp")))
	var big = dmg / mh
	var low = float(a.get("hp")) / mh
	var jid = ""
	if not info.get("melee", false) and atk.has_meta("jid"):
		jid = String(atk.get_meta("jid"))
	var sever = float(SEVER.get(jid, 0.0))
	if sever <= 0.0 and (big < 0.12 or low > 0.4):
		return
	var w: Dictionary = LazyFx.g("Gear").weapon_of(atk)
	var style = String(w.get("style", "fist"))
	if atk is Player and not bool(Game.profile.get("weapon_drawn", false)):
		style = "fist"
	var melee: bool = info.get("melee", false)
	var cut = melee and style in CUT
	var heavy: bool = String(info.get("kind", "")) == "heavy" or (melee and style == "heavy")
	var ratio: float = Combat.power_of(atk) / maxf(1.0, Combat.power_of(a))
	var p = sever
	if cut:
		p += 0.015
		if heavy:
			p += 0.02
	if ratio > 1.6:
		p += 0.03
	if low < 0.2:
		p += 0.015   # ağır yaralı: kritik vuruş uzvu götürür
	if a is Player:
		p *= 0.6
	if p <= 0.0:
		return
	var can_lose: bool = cut or sever > 0.0 or (ratio > 2.5 and big > 0.25)
	var r = randf()
	var kind = ""
	if can_lose and r < p:
		kind = "lost"
	elif r < p * 1.5 and (heavy or big > 0.2):
		kind = "broken"
	if kind == "":
		return
	var part = _pick_part(a, kind)
	if part == "":
		return
	hurt(a, part, kind, info)


static func _pick_part(a, kind: String) -> String:
	var pool = []
	var armed = String(LazyFx.g("Gear").weapon_of(a).get("style", "fist")) != "fist"
	for k in PARTS:
		var s = st(a, k)
		if s == "lost" or (kind == "broken" and s != ""):
			continue
		if armed and k == "arm_r" and kind == "lost":
			continue   # silah eli: kopan kol çoğunlukla öbür kol (silah yere düşüp görünmez olmasın)
		pool.append(k)
	if pool.is_empty():
		return ""
	var arms = pool.filter(func(k): return String(k).begins_with("arm"))
	if not arms.is_empty() and (randf() < 0.7 or arms.size() == pool.size()):
		return arms.pick_random()
	var legs = pool.filter(func(k): return String(k).begins_with("leg"))
	return legs.pick_random() if not legs.is_empty() else arms.pick_random()


## Uzvu kopar / kır (testler ve uzuv kesen özel teknikler de çağırır)
static func hurt(a, part: String, kind: String, info = {}) -> void:
	var d: Dictionary = data(a)
	if not (a is Player) and not a.has_meta("limbs"):
		d = {}
		a.set_meta("limbs", d)
	d[part] = {"s": kind, "t": BREAK_T if kind == "broken" else 0.0}
	var pos: Vector3 = (a as Node3D).global_position
	var arm = part.begins_with("arm")
	var dir: Vector3 = info.get("dir", Vector3.ZERO)
	if kind == "lost" and a.get("model") != null:
		var tip = _bone_world(a, LOWER[part])
		FX.blood(tip if tip != Vector3.ZERO else pos + Vector3.UP * 1.1, dir, 0.45)
	if a.get("model") != null and a.model.has_method("react"):
		a.model.react(dir, 1.0, true, 0.0, 1.0)
	Sfx.play("hurt", pos, randf_range(0.8, 0.9))
	if a is Player:
		Game.profile["limb_evt"] = Time.get_unix_time_from_system()
		if Game.world:
			Game.world.env.add_shake(0.6)
		var t1: String
		var t2: String
		if kind == "lost":
			t1 = {"arm_l": "SOL KOLUNU KAYBETTİN", "arm_r": "SAĞ KOLUNU KAYBETTİN", "leg_l": "SOL BACAĞINI KAYBETTİN", "leg_r": "SAĞ BACAĞINI KAYBETTİN"}[part]
			t2 = "Tek kolla mühür yavaş, iki elli silah tutamazsın, yumrukların zayıf." if arm else "Topallıyorsun: yavaşsın, depar yok, zıplaman kısa."
			t2 += " Hastanede protez (Gishu) taktırabilir, büyük tıbbi ninjaya yeniletebilir ya da Senju hücresiyle yeniden büyütebilirsin."
			LazyFx.g("Journal").add({"arm_l": "Savaşta sol kolumu kaybettim.", "arm_r": "Savaşta sağ kolumu kaybettim.", "leg_l": "Savaşta sol bacağımı kaybettim.", "leg_r": "Savaşta sağ bacağımı kaybettim."}[part])
		else:
			t1 = "%s KIRILDI" % NPC_NAME[part]
			t2 = "Kırık kol: mühür yavaş, iki elli silah yok. Zamanla kaynar; hastanede hemen sarılır." if arm else "Kırık bacak: yavaşsın, depar yok. Zamanla kaynar; hastanede hemen sarılır."
		Hud.banner(t1, t2, Color(0.95, 0.25, 0.2))
		if arm and String(LazyFx.g("Gear").weapon(Game.profile).get("style", "fist")) in TWO_H and no_two_hand(a):
			Hud.msg("İki elli silahını tek kolla tutamıyorsun: yumrukla dövüşüyorsun.", Color(1, 0.6, 0.4), 3.0)
	else:
		a.set_meta("limb_evt", true)
		Combat.popup_text(pos + Vector3.UP * 2.4, "%s %s!" % [NPC_NAME[part], "KOPTU" if kind == "lost" else "KIRILDI"], Color(1.0, 0.35, 0.3))
		if a.has_meta("world_person"):
			var rec: Dictionary = WorldPeople.get_p(String(a.get_meta("world_person")))
			if not rec.is_empty() and kind == "lost":
				var keep: Dictionary = rec.get("limbs", {})
				keep[part] = {"s": "lost", "t": 0.0}
				rec["limbs"] = keep
		if kind == "lost" and a is Enemy:
			_npc_react(a, part)
		if not part.begins_with("arm") and a is Enemy and a.get("arch") is Dictionary:
			a.arch = (a.arch as Dictionary).duplicate()
			a.arch["speed"] = float(a.arch.get("speed", 6.0)) * speed_mul(a)
	apply(a)


## NPC: uzvunu kaybeden sıradan ninja çekilir (kaçar, uzaklaşınca savaştan çıkar) ya da kaçaksa teslim olur.
## Görev hedefi, akın, savaş, darbe, boss ve Kage savaşmaya devam eder (görev / akın sayımı bozulmasın) — ama zayıflar.
static func _npc_react(e, part: String) -> void:
	for m in ["mission", "q", "boss_q", "raid", "war_side", "coup", "kage_of", "elite_boss", "teammate", "inmate", "jin"]:
		if e.has_meta(m):
			return
	if String(e.get_meta("faction", "")) == "rogue" and LazyFx.g("RogueBonds").has_method("yield_to") and randf() < 0.5:
		e.set_physics_process(false)
		LazyFx.g("RogueBonds").yield_to(e)
		return
	e.set_meta("limb_flee", true)
	e.state = "flee"
	e.state_t = 0.0
	Combat.popup_text((e as Node3D).global_position + Vector3.UP * 2.0, ["Geri çekil!", "Bitti... yeter!", "Kolum!"].pick_random() if part.begins_with("arm") else "Geri çekil!", Color(1, 0.8, 0.6))


## Kaçan NPC 45 m uzaklaşınca savaştan çıkar (ölmeden gider; ganimet yok)
static func flee_tick(e) -> bool:
	if not e.has_meta("limb_flee"):
		return false
	e.state_t = 0.0
	var tg = e.get("target")
	if tg == null or not is_instance_valid(tg) or (e as Node3D).global_position.distance_to(tg.global_position) > 45.0:
		e.remove_from_group("fighters")
		e.queue_free()
		return true
	return true


# ------------------------------------------------------------------ görünüş (gerçek kemik)
static func _bone_world(a, bone: String) -> Vector3:
	var m = a.get("model")
	if m == null or m.skel == null:
		return Vector3.ZERO
	var bi: int = m.skel.find_bone(bone)
	if bi < 0:
		return Vector3.ZERO
	return m.skel.global_transform * m.skel.get_bone_global_pose(bi).origin


## Modele uzuv durumunu uygular (model yeniden kurulunca da: refresh)
static func apply(a) -> void:
	var m = a.get("model") if a != null and is_instance_valid(a) else null
	if m == null or not is_instance_valid(m) or m.skel == null or m.overlay == null:
		return
	var d: Dictionary = data(a)
	var sig = ""
	for k in PARTS:
		sig += st(a, k) + ","
	if String(m.get_meta("limb_sig", "")) == sig:
		return
	m.set_meta("limb_sig", sig)
	for n in m.get_meta("limb_nodes", []):
		if is_instance_valid(n):
			n.queue_free()
	for bn in m.get_meta("limb_hidden", []):
		m.overlay.hide.erase(bn)
	var nodes = []
	var hidden = []
	if d.is_empty():
		m.set_meta("limb_nodes", nodes)
		m.set_meta("limb_hidden", hidden)
		return
	var bulk = float(m.overlay.b_arm)
	for k in PARTS:
		var s = st(a, k)
		if s == "":
			continue
		var arm: bool = k.begins_with("arm")
		var sk: Skeleton3D = m.skel
		var bu = sk.find_bone(UPPER[k])
		var bl = sk.find_bone(LOWER[k])
		var bt = sk.find_bone(TIP[k])
		if bu < 0 or bl < 0 or bt < 0:
			continue
		var j: Vector3 = m._grest(bl).origin      # dirsek / diz (model uzayı)
		var tip: Vector3 = m._grest(bt).origin    # bilek / ayak bileği
		var ax: Vector3 = (tip - j).normalized()
		var bas = _along(ax)
		var r0 = (0.043 if arm else 0.062) * (bulk if arm else float(m.overlay.b_leg))
		var mb = MB.new()
		var rt: Vector3 = bas.get_euler() * (180.0 / PI)   # MB dönüşü (derece, YXZ): silindirin Y'si uzuv ekseninde
		var wrap = Color(0.9, 0.88, 0.82)
		match s:
			"lost":
				m.overlay.hide[LOWER[k]] = true
				hidden.append(LOWER[k])
				# kütük: dirsek / diz ucunda sargı (kat kat bant) + kapanan yuvarlak uç
				for i in 3:
					mb.add("cyl", j + ax * (-0.035 + i * 0.022), Vector3(r0 * 2.25 - i * 0.004, 0.026, r0 * 2.25 - i * 0.004), wrap.darkened(0.04 * i), rt, 12)
				mb.add("sphere", j + ax * 0.012, Vector3(r0 * 2.1, r0 * 1.5, r0 * 2.1), wrap, rt, 12)
				mb.add("sphere", j + ax * 0.03, Vector3(r0 * 0.9, r0 * 0.5, r0 * 0.9), Color(0.62, 0.16, 0.14), rt, 8)   # sargıdan sızan kan lekesi
				if not arm:
					# tahta takma bacak: dizden yere, kayışla bağlı (kütükle topallar)
					var gnd: Vector3 = tip + ax * 0.075
					var L = j.distance_to(gnd)
					mb.add("cyl", j + ax * (0.04 + (L - 0.04) * 0.5), Vector3(0.05, L - 0.04, 0.05), Color(0.42, 0.28, 0.16), rt, 10)
					mb.add("cyl", gnd - ax * 0.02, Vector3(0.062, 0.04, 0.062), Color(0.25, 0.18, 0.12), rt, 10)
					mb.add("cyl", j + ax * 0.06, Vector3(r0 * 2.0, 0.06, r0 * 2.0), Color(0.38, 0.26, 0.17), rt, 12)   # kayış yuvası
			"broken":
				# kırık: ön kola / baldıra iki tahta atel + üç sargı
				var mid = j + ax * (j.distance_to(tip) * 0.5)
				var Lb = j.distance_to(tip) * 0.82
				var side = bas.x * (r0 * 1.05)
				mb.add("box", mid + side, Vector3(0.012, Lb, 0.03), Color(0.62, 0.48, 0.3), rt)
				mb.add("box", mid - side, Vector3(0.012, Lb, 0.03), Color(0.62, 0.48, 0.3), rt)
				for i in 3:
					mb.add("cyl", mid + ax * ((i - 1) * Lb * 0.36), Vector3(r0 * 2.5, 0.03, r0 * 2.5), wrap, rt, 12)
			"prost", "puppet":
				# protez: dirsek / dizde birleşme halkası (Gishu: metal; Kugutsu: cilalı tahta + gizli kapak)
				var rc = Color(0.45, 0.47, 0.5) if s == "prost" else Color(0.5, 0.33, 0.2)
				mb.add("cyl", j, Vector3(r0 * 2.35, 0.035, r0 * 2.35), rc, rt, 14)
				mb.add("cyl", j + ax * 0.03, Vector3(r0 * 2.15, 0.012, r0 * 2.15), rc.darkened(0.35), rt, 14)
				if s == "puppet":
					var mid2 = j + ax * (j.distance_to(tip) * 0.45)
					mb.add("box", mid2 + bas.z * r0 * 1.02, Vector3(r0 * 1.1, j.distance_to(tip) * 0.5, 0.008), Color(0.4, 0.26, 0.15), rt)
		var mesh: ArrayMesh = mb.build(LazyFx.g("Props").toon())
		# kütük / atel / halka: üst kemiğe (dirseğe kadar) bağlanır — hidden alt kemik küçülünce kaybolmasın
		var bone_on: String = UPPER[k] if s == "lost" or s == "prost" or s == "puppet" else LOWER[k]
		var mi: MeshInstance3D = m._mesh_on(bone_on, mesh, Transform3D.IDENTITY)
		nodes.append(mi.get_parent().get_parent())
	m.set_meta("limb_nodes", nodes)
	m.set_meta("limb_hidden", hidden)


static func _along(ax: Vector3) -> Basis:
	var y = ax.normalized()
	var x = y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z = x.cross(y).normalized()
	return Basis(x, y, z)


## Oyuncu fizik döngüsünden ~1 sn'de bir: model yeniden kurulduysa yeniden uygula, kırık kaynasın
static func tick(a, dt: float) -> void:
	var d: Dictionary = data(a)
	if d.is_empty():
		return
	for k in d.keys():
		var e: Dictionary = d[k]
		if String(e.get("s", "")) == "broken":
			e["t"] = float(e.get("t", 0.0)) - dt
			if float(e["t"]) <= 0.0:
				d.erase(k)
				if a is Player:
					Hud.msg("Kırık kolun kaynadı." if String(k).begins_with("arm") else "Kırık bacağın kaynadı.", Color(0.7, 1.0, 0.7), 3.0)
	apply(a)


## NPC ilk düşünme karesinde: kalıcı kişinin kayıtlı uzuv kaybı (önceki dövüşten) yüklenir
static func load_npc(e) -> void:
	if not e.has_meta("world_person"):
		return
	var rec: Dictionary = WorldPeople.get_p(String(e.get_meta("world_person")))
	var lb: Dictionary = rec.get("limbs", {})
	if lb.is_empty():
		return
	e.set_meta("limbs", lb.duplicate(true))
	if leg_bad(e) > 0.0 and e.get("arch") is Dictionary:
		e.arch = (e.arch as Dictionary).duplicate()
		e.arch["speed"] = float(e.arch.get("speed", 6.0)) * speed_mul(e)
	apply(e)


# ------------------------------------------------------------------ iyileşme (hastane)
static func hospital_options(vid: String) -> Array:
	var d: Dictionary = Game.profile.get("limbs", {})
	if d.is_empty():
		return []
	var out = []
	var broken = false
	var lost = []
	for k in PARTS:
		var s = String((d.get(k, {}) as Dictionary).get("s", ""))
		if s == "broken":
			broken = true
		elif s in ["lost", "prost", "puppet"]:
			lost.append(k)
	if broken:
		for k in d.keys():
			if String(d[k].get("s", "")) == "broken":
				d.erase(k)
		apply(Game.player)
		Hud.msg("Kırık sarıldı ve kaynatıldı.", Color(0.7, 1.0, 0.7), 3.0)
	for k in lost:
		var s = String(d[k].get("s", ""))
		if s == "lost":
			out.append({"label": "Gishu protez taktır: %s (1500 Ryō)" % _short(k), "tip": "Takma uzuv: iki elli silah ve depar geri gelir; mühür biraz yavaş kalır.", "cb": func(): _fix(k, "prost", 1500)})
			if vid == "suna":
				out.append({"label": "Kugutsu protezi: %s (4000 Ryō)" % _short(k), "tip": "Kukla ustalarının gizli senbonlu takma uzvu: Gishu Senbon tekniğini verir.", "cb": func(): _fix(k, "puppet", 4000)})
		var self_med: bool = LazyFx.g("Mastery").get_v(Game.profile, "iryo") >= 90.0
		out.append({"label": "Saisei Ninjutsu: %s yenilet (%s)" % [_short(k), "kendin" if self_med else "9000 Ryō"], "tip": "Büyük tıbbi ninja kopan uzvu hücre hücre yeniden örer. Uzun ve pahalı.", "cb": func(): _fix(k, "", 0 if self_med else 9000)})
		if Eyes.has_senju_dna(Game.profile) or int(Game.profile.get("flags", {}).get("senju_jar", 0)) > 0:
			out.append({"label": "Hashirama hücreli kol / bacak: %s (2500 Ryō)" % _short(k), "tip": "Senju hücresinden büyütülen uzuv: eskisi gibi, protez kusuru yok.", "cb": func(): _fix(k, "", 2500, true)})
	return out


static func _short(k: String) -> String:
	return {"arm_l": "sol kol", "arm_r": "sağ kol", "leg_l": "sol bacak", "leg_r": "sağ bacak"}[k]


static func _fix(k: String, to: String, price: int, cells = false) -> void:
	if int(Game.profile.get("ryo", 0)) < price:
		Hud.msg("Yeterli Ryō yok.", Color(1, 0.5, 0.4))
		return
	if price > 0:
		Progress.add_ryo(-price)
	var d: Dictionary = Game.profile.get("limbs", {})
	if to == "":
		d.erase(k)
	else:
		d[k] = {"s": to, "t": 0.0}
	if cells and int(Game.profile.get("flags", {}).get("senju_jar", 0)) > 0 and not Eyes.has_senju_dna(Game.profile):
		Game.profile["flags"]["senju_jar"] = int(Game.profile["flags"]["senju_jar"]) - 1
	if to == "puppet" and not "gishu_senbon" in Game.profile.get("learned", []):
		Progress.learn("gishu_senbon")
	apply(Game.player)
	var what = _short(k)
	var line = {"prost": "Gishu protez takıldı: %s yeniden iş görüyor.", "puppet": "Kugutsu protezi takıldı: %s, içinde gizli senbon yuvasıyla.", "": "%s yeniden büyüdü, eskisi gibi."}[to] % what
	Hud.banner("TEDAVİ", line, Color(0.6, 1.0, 0.7))
	LazyFx.g("Journal").add(line)
	Game.save_game()
