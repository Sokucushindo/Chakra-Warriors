class_name Crime
extends Node
## Suç sistemi: köyde herkese saldırabilirsin (konuşmada "Saldır!"). Saldırılan kişi gerçek bir savaşçıya dönüşür
## (klan üyesi kendi klan teknikleri ve gözleriyle). Suçlar "aranma" puanı biriktirir (0-100):
##   saldırı +30, öldürme +70 (sivil +50), göz çalma +40, takım arkadaşına ihanet +40.
##   30+: köy muhafızları peşine düşer  •  70+: köy seni doğrudan KAÇAK ilan eder (Orgs.defect)
## Kurban dostsa ilişki biter; ölürse kalıcıdır, haber köye yayılır (diğer dostlar küser). Dışarıda puan yavaşça düşer.
## Zaten kaçaksan suçların kaçak şöhretini artırır.

const KILL := 70
const KILL_CIV := 50
const ATTACK := 30
const EYES := 40
const BETRAY := 40
const GUARDS_AT := 30
const OUTLAW_AT := 70

var _pend: Array = []      # saldırı sonrası tanık denetimi bekleyenler: [{"vid", "t0"}]
var victims: Array = []    # [{"node": Enemy, "vid", "fid", "civ", "dead"}]
var guards: Array = []
var t := 0.0
var decay_t := 0.0


## Sahnedeki yönetici: ağaca girince kendini kaydeder (eskiden her çağrı 128 bin düğümlük ağacı arıyordu, kare başına ~20 ms)
static var _inst: Crime = null


static func inst() -> Crime:
	return _inst if is_instance_valid(_inst) else null


func _enter_tree() -> void:
	_inst = self


func _exit_tree() -> void:
	if _inst == self:
		_inst = null


static func heat() -> int:
	return int(Game.profile.get("flags", {}).get("crime_heat", 0))


static func _village_at(p: Vector3) -> String:
	var m := Game.to_map(p)
	for v in Game.world_info["villages"]:
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]):
			return "" if LazyFx.g("VillageFall").down(String(v["id"])) else String(v["id"])   # yok olmuş köyde muhafız / aranma yok
	return ""


## Suç işlendi: köyündeysen aranma puanı, başka köydeysen o köyle itibar/ilişki bozulur
## witness_vid: suçu gören taraf köyü belliyse (yolda saldırdığın köy takımı) yabanda da sayılır
static func commit(points: int, what: String, at: Vector3, witness_vid := "") -> void:
	var pr = Game.profile
	if pr.is_empty():
		return
	var vid = witness_vid if witness_vid != "" else _village_at(at)
	if Orgs.is_rogue():
		Orgs.flags()["infamy"] = int(Orgs.flags().get("infamy", 0)) + points / 3
		Hud.msg("Kaçak şöhretin arttı: %s" % what, Color(1, 0.5, 0.45))
		return
	if vid == "":
		return   # tanıksız yaban: kimse görmedi
	Missions._rep(vid, -points / 2)
	if vid != Progress.home():
		Kage.change_relation(vid, -points / 4)
		Hud.msg("%s: %s (itibar −%d)" % [Game.village(vid).get("name", vid), what, points / 2], Color(1, 0.5, 0.45))
		return
	var fl: Dictionary = pr["flags"]
	var before = int(fl.get("crime_heat", 0))
	fl["crime_heat"] = mini(100, before + points)
	var h = int(fl["crime_heat"])
	Hud.msg("SUÇ: %s  —  aranma %d/100" % [what, h], Color(1, 0.4, 0.35), 4.0)
	if h >= OUTLAW_AT:
		fl["crime_heat"] = 0
		Hud.banner("KAÇAK İLAN EDİLDİN", "Köy konseyi suçların yüzünden seni kaçak ilan etti!", Color(0.9, 0.15, 0.15))
		Orgs.defect()
	elif h >= GUARDS_AT and before < GUARDS_AT:
		Hud.banner("MUHAFIZLAR PEŞİNDE", "Köyün seni arıyor. Teslim olmazsan kaçak ilan edileceksin.", Color(1, 0.55, 0.3))
		var c = inst()
		if c:
			c._send_guards()


## Konuşma seçeneği: herkese (Kage gibi özel kişiler hariç) saldırabilirsin
static func attack_option(v: Node) -> Array:
	if Game.profile.is_empty() or v == null or not is_instance_valid(v):
		return []
	if v.interior or (v.display_override != "" and not v is ClanResident and not v.has_meta("friend_id")):
		return []
	return [{"label": "Saldır!", "cb": func():
		var c = inst()
		if c:
			c.attack(v)}] + LazyFx.g("Kidnap").option(v)


## Oyuncunun vuruşu (yumruk/silah/jutsu) bir köylüye değdi: konuşmadaki "Saldır!" ile aynı suç (eskiden vuruşlar köylünün
## içinden geçiyordu, saldırı sayılmıyordu — köyden atılmıyordun)
static func on_struck(v: Node) -> Node:
	if v == null or not is_instance_valid(v) or v.is_queued_for_deletion() or v.has_meta("struck"):
		return null
	if attack_option(v).is_empty():
		return null
	v.set_meta("struck", true)
	var c = inst()
	if c:
		return c.attack(v)
	return null


## Köylü / klan üyesi -> gerçek düşman savaşçı (aynı yerde, aynı görünüşle).
## alarm: kaçak köydeyken alarm çaldı, köyün ninjası kendiliğinden saldırıya katılıyor (suç kaydı / dostluk cezası yok)
func attack(v: Node, alarm := false) -> Enemy:   # dövüşe dönen kişinin kendisi (Kidnap işaretler)
	if not is_instance_valid(v):
		return null
	# köyün jinchūriki'si (kaçak alarmı, saldırı): sıradan köy ninjası olarak değil, canavarıyla gerçek jinchūriki olarak dövüşür
	# (2026-12-09 kullanıcı: "kaçakken jinchūriki'lere saldıramıyorsun"; alarm onu canavarsız düşmana çeviriyordu)
	if v.has_meta("jinchuriki_of"):
		return TailedBeasts.attack_host(v)
	var at: Vector3 = v.global_position
	var comps: Array = [] if alarm else _companions(v)   # birlikte gezenler (sohbet eşi, takım lideri / üyeleri) savaşa katılır
	if not alarm and _village_at(at) != "":
		_pend.append({"vid": _village_at(at), "t0": Game.now()})   # gören olursa köy alarma geçer (sessizce indirirsen çalmaz)
	var fid = String(v.get_meta("friend_id", ""))
	var civ = not LazyFx.g("Friends").is_ninja(v) and fid == ""
	var plv = int(Game.profile.get("level", 1))
	var e: Enemy
	if v is ClanResident:
		var rank = clampi(int(LazyFx.g("Friends").all().get(fid, {}).get("rank", 1)), 0, 3)
		# rütbe eğrisi (baskın dalgalarıyla aynı): genin ~20, chūnin ~40, jōnin ~70, elit ~90 (eskiden 6+rütbe*9: jōnin bile Güç 33)
		e = ClanWorld.spawn_enemy(String(v.clan), [20, 40, 70, 90][rank] + randi_range(0, 8), at, {"outfit": "chunin", "village": String(v.vid), "name": String(v.given),
			"female": v.look.get("gender", "m") == "f", "eye": int(v.eye_kind), "look": v.look, "adopt": v})
		if e == null:
			return null
		if int(v.eye_kind) > 0:
			Eyes.give_enemy_eyes(e, int(v.eye_kind), maxi(1, int(v.eye_lvl)))
	else:
		# dünyada gerçek biri ya da dostun: kendi gücüyle dövüşür (sokak kalıbına düşüp köylü gücünde kalmaz)
		var wp = WorldPeople.get_p(String(v.get_meta("world_person", "")))
		var real: Dictionary = {}
		if not wp.is_empty():
			real = WorldPeople.arch_of(wp)
		elif fid != "" and LazyFx.g("Friends").all().has(fid):
			real = LazyFx.g("Friends").arch(LazyFx.g("Friends").all()[fid])
		if not real.is_empty():
			civ = false
		var a = real if not real.is_empty() else Enemy.archetype("bandit" if civ else "genin_rival", 0)
		var cfm = v.get_meta("clan_folk") if v.has_meta("clan_folk") else null
		var cf_eye := [0, 0]
		if real.is_empty() and cfm != null:
			# gerçek klan üyesi: kendi rütbesinin gücü ve klan teknikleriyle savaşır; ölürse nüfus kaydından düşer
			var CFk = LazyFx.g("ClanFolk")
			var fp: Dictionary = CFk.rec(String(cfm[0]), String(cfm[1])).get("m", {}).get(String(cfm[2]), {})
			if not fp.is_empty() and int(fp["r"]) > 0:
				real = ClanWorld.make_enemy(String(cfm[1]), CFk.level_of(fp), {"female": bool(fp["f"]), "village": String(cfm[0])})
				cf_eye = CFk.eye_of(fp, String(cfm[1]))
				a = real
				civ = false
		a["name"] = String(v.display)
		a["respawn"] = false
		if real.is_empty():
			a["no_clan"] = true
			a["level"] = randi_range(2, 5) if civ else randi_range(12, 22)
			a["hp"] = 90.0 + a["level"] * (4.0 if civ else 14.0)
			if not civ:
				# köy ninjası (devriye/nöbetçi/çatı/hoca): rütbesinin gücüyle (eskiden "genin rakibi" Güç 12-22 — aşırı ezik)
				var lv_n = {"teacher": randi_range(60, 75), "spar": randi_range(30, 45)}.get(String(v.role), randi_range(35, 55) if randf() < 0.75 else randi_range(65, 85))
				LazyFx.g("Stats").npc_ninja(a, lv_n, 1.1)
				a["element"] = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()
				a["jutsu"] = Enemy.auto_jutsu("rogue", String(a["element"]), lv_n)
				a["skill"] = clampf(0.25 + lv_n * 0.005, 0.3, 0.7)
			a["xp"] = 0 if civ else 20
			a["ryo"] = 10
			if civ:
				a["jutsu"] = []
				a["power"] = 0.5
				a["guard"] = 0.0   # sivil gard almaz: dövüş sisteminin blok kuralı köylüyü (çocuk dahil) ölümsüz yapıyordu (Discord: "invincible villagers")
				a["skill"] = 0.05
		a["look"] = v.look.duplicate()
		e = Enemy.new()
		e.setup(a)
		e.adopt_model(v)   # köylünün modeli düşmana geçer (yeniden kurulmaz)
		if cfm != null:
			e.set_meta("clan_folk", cfm)
		get_tree().current_scene.add_child(e)
		if int(cf_eye[0]) > 0:
			Eyes.give_enemy_eyes(e, int(cf_eye[0]), int(cf_eye[1]))   # uyanmış gözü olan klan üyesi: yenilirse gözleri alınabilir
		at.y = Game.ground_height(at.x, at.z)
		e.global_position = at
		e.home = at
		if not wp.is_empty():
			WorldPeople.after_spawn(e, wp)
	e.team = "enemy"
	e.target = Game.player
	# köyün kendi insanı: köyünün tarafında (genel kalıptan "kaçak" tarafı geliyordu; kaçak avına gelen ANBU, sana saldıran
	# Konoha chūnin'ini kaçak sanıp öldürüyordu — 2026-11-27)
	var fv = _village_at(at)
	if fv != "" and String(e.get_meta("faction", "")) in ["", "rogue", "genin_rival", "bandit"]:
		e.set_meta("faction", fv)
	if fid != "":
		e.set_meta("slain_fid", fid)   # düşmana dönen dost: öldürünce kim olduğu bilinsin (Mangekyō, ilişki kaydı)
	victims.append({"node": e, "vid": _village_at(at), "fid": fid, "civ": civ, "dead": false})
	var who = String(v.display)
	v.queue_free()
	for cmp in comps:
		if is_instance_valid(cmp) and not cmp.is_queued_for_deletion():
			cmp.set_meta("struck", true)
			attack(cmp, true)   # arkadaşını koruyor: suç kaydı yalnız ilk saldırı için
	if alarm:
		return null
	if fid != "":
		var f: Dictionary = LazyFx.g("Friends").all()[fid]
		LazyFx.g("Friends").keep_peak(f)
		f["bond"] = -100
		f["party"] = false
		LazyFx.g("Friends").log_event(f, "Ona saldırdın")
	commit(ATTACK, "%s kişisine saldırdın" % who, at)


## Saldırılan kişiyle birlikte gezenler: sohbet eşi, takım lideri, aynı lidere bağlı takım üyeleri (yakındakiler; çocuklar hariç)
## Ana menüye dönüş / oyun bitti: bu oturumun düşmanlığı sonraki oyuna taşınmaz (2026-11-28: Ironman'de ölüp yeni oyuna
## başlayınca önceki oyunda saldırılan köy yeni karaktere saldırıyordu)
	return e


func clear_session() -> void:
	for vc in victims:
		if vc is Dictionary and is_instance_valid(vc.get("node")):
			vc["node"].queue_free()
	for g in guards:
		var gn = g.get("node") if g is Dictionary else g
		if gn is Node and is_instance_valid(gn):
			gn.queue_free()
	victims.clear()
	guards.clear()
	_pend.clear()


func _companions(v: Node) -> Array:
	var out: Array = []
	var lead = v.get("follow")
	var root: Node = lead if lead != null and is_instance_valid(lead) else v
	var cand: Array = []
	var bd = v.get("buddy")
	if bd != null and is_instance_valid(bd):
		cand.append(bd)
	if root != v:
		cand.append(root)
	var par = v.get_parent()
	if par != null:
		for n in par.get_children():
			if n != v and n.get("follow") == root:
				cand.append(n)
	for n in cand:
		if n == v or n in out or not is_instance_valid(n) or not n is Node3D or n.is_queued_for_deletion():
			continue
		if (n as Node3D).global_position.distance_to(v.global_position) > 25.0:
			continue
		var lk = n.get("look")
		if lk is Dictionary and String(lk.get("age", "adult")) == "child":
			continue
		if String(n.get("role") if n.get("role") != null else "") in ["kid", "child", "student"]:
			continue
		if attack_option(n).is_empty():
			continue
		out.append(n)
	return out


## Takımdaki dosta ihanet
func betray(node: Node, fid: String) -> void:
	if not is_instance_valid(node):
		return
	var f: Dictionary = LazyFx.g("Friends").all().get(fid, {})
	if not f.is_empty():
		f["party"] = false
		LazyFx.g("Friends").keep_peak(f)
		f["bond"] = -100
		f["status"] = "ihanet"
		LazyFx.g("Friends").log_event(f, "Ona ihanet ettin")
	node.team = "enemy"
	node.set_meta("teammate", false)
	if node.has_meta("friend_id"):
		node.set_meta("slain_fid", String(node.get_meta("friend_id")))   # ihanet ettiğin dost: öldürünce Mangekyō (kanon)
		node.remove_meta("friend_id")
	node.target = Game.player
	if node.nameplate:
		node.nameplate.modulate = Color(1, 0.45, 0.4)
	victims.append({"node": node, "vid": _village_at(node.global_position), "fid": fid, "civ": false, "dead": false})
	commit(BETRAY, "Takım arkadaşına ihanet ettin", node.global_position)


## Göz çalma (Eyes._steal çağırır): kurban köylüyse suç
## what: "eyes" göz, "cells" Senju hücresi, "body" Pein bedeni (2026-12-09 kullanıcı: Pein bedeni saplayınca hep
## "gözlerini çaldın" bildirimi çıkıyordu — suç aynı, yazı yapılan işe göre)
static func on_eyes_taken(f: Node, what := "eyes") -> void:
	var c = inst()
	if c == null:
		return
	var txt: Array = {"eyes": ["Bir köy ninjasının gözlerini çaldın", "Gözlerini çaldın"],
		"cells": ["Bir köy ninjasının bedeninden Senju hücresi aldın", "Bedeninden Senju hücresi aldın"],
		"body": ["Bir köy ninjasının cesedine kara alıcı sapladın", "Cesedini Pein bedeni yaptın"]}.get(what, ["Bir köy ninjasının gözlerini çaldın", "Gözlerini çaldın"])
	for vc in c.victims:
		if vc["node"] == f:
			commit(EYES, String(txt[0]), f.global_position)
			if String(vc["fid"]) != "":
				LazyFx.g("Friends").log_event(LazyFx.g("Friends").all()[vc["fid"]], String(txt[1]))
			return


func _send_guards() -> void:
	if Game.player == null:
		return
	var hi = Progress.home_info()
	var lv = randi_range(40, 55)   # köy muhafızı: köyün kendi gücü (oyuncuya göre değil)
	var gn = Combat.foe_count(3)   # takımın kadar muhafız (yalnızsan 1, güçlü); eksik güç kalana biner
	for i in gn:
		var a = Enemy.archetype("genin_rival", i)
		a["name"] = "Köy Muhafızı"
		a["respawn"] = false
		LazyFx.g("Stats").npc_ninja(a, lv, 1.1)   # köy muhafızı: ortak eğri
		if gn < 3:
			Enemy.toughen(a, ceili(3.0 / gn), "B")   # tek muhafız üç kişinin gücünün bir kısmını taşır
		a["xp"] = 30 + lv * 6
		a["ryo"] = 0
		a["element"] = ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random()   # 5 doğa eşit (köyün elementine kilitliydi: Konoha muhafızları hep katon)
		var auto = Enemy.auto_jutsu("genin_rival", String(a["element"]), lv)
		if not auto.is_empty():
			a["jutsu"] = auto
		var L: Dictionary = a["look"]
		LazyFx.g("Outfits").village_set(L, Progress.home())   # köyün kendi seti (yalnız renk değil)
		L["band"] = hi["band"]
		L["band_style"] = "head"
		L["village"] = Progress.home()
		L["mask"] = "anbu" if i == 0 else L.get("mask")
		var e = Enemy.new()
		e.setup(a)
		e.team = "enemy"
		get_tree().current_scene.add_child(e)
		var d = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 18.0
		var q = Game.player.global_position + d
		q.y = Game.ground_height(q.x, q.z)
		e.global_position = q
		e.home = q
		e.target = Game.player
		FX.smoke_puff(q + Vector3.UP, 0.9, 10)
		guards.append(e)


func _process(dt: float) -> void:
	if Game.paused or Game.profile.is_empty() or Game.player == null:
		return
	t -= dt
	if t > 0.0:
		return
	t = 0.5
	# tanık: seni gören biri (görüş hattı + bakış yönü) ya da dövüş 3 sn'yi aşınca sesi duyacak kadar yakın biri (45 m)
	# varsa köy alarma geçer. Issız yerde kimse görmeden indirirsen alarm çalmaz; dövüş sürdükçe denetim de sürer
	# (yoldan geçen devriye görürse çalar).
	for pd in _pend.duplicate():
		var age = Game.now() - float(pd["t0"])
		if age < 0.6:
			continue
		var alive = victims.any(func(vc2): return String(vc2["vid"]) == String(pd["vid"]) and is_instance_valid(vc2["node"]) and not vc2["dead"] and not vc2["node"].is_dead())
		var heard = false
		if alive and age >= 3.0 and Game.player != null:
			for n in get_tree().get_nodes_in_group("talkers"):
				if (n is Villager or n is ClanResident) and is_instance_valid(n) and n.visible and not n.is_queued_for_deletion() and not n.get("interior") and n.global_position.distance_to(Game.player.global_position) < 45.0:
					heard = true
					break
		if Orgs._spotted_by(String(pd["vid"])) > 0 or heard:
			Orgs.blood_alarm(String(pd["vid"]))
			_pend.erase(pd)
		elif not alive and age >= 2.0:
			_pend.erase(pd)
	for vc in victims.duplicate():
		var n = vc["node"]
		if not is_instance_valid(n):
			victims.erase(vc)
			continue
		if not vc["dead"] and n.is_dead():
			vc["dead"] = true
			LazyFx.g("VillageFall").on_kill(String(vc["vid"]))   # Kage'si ölmüş köyde düşen her kişi köyü yok oluşa yaklaştırır
			var fid = String(vc["fid"])
			if fid != "" and LazyFx.g("Friends").all().has(fid):
				var f: Dictionary = LazyFx.g("Friends").all()[fid]
				f["status"] = "öldü"
				LazyFx.g("Friends").log_event(f, "Onu sen öldürdün")
				# haber yalnız ÖLENİN köyüne yayılır (2026-12-05 Discord: Hokage Suna'ya saldırınca Konoha'daki herkes "yeminli düşman" oluyordu:
				# her tanıdık ölümünde köy farkı gözetmeden bütün dostlar -30). Başka köyden dostlar yalnız ölenin ailesiyse küser;
				# iki köy savaştaysa düşman ninjasının ölümü kimseyi küstürmez.
				var fvid := String(f.get("village", ""))
				var war: bool = fvid != "" and fvid != Progress.home() and WorldRelations.at_war(fvid, Progress.home())
				var kin: Array = []
				for m in f.get("family", []):
					if m is Dictionary and m.has("fid"):
						kin.append(String(m["fid"]))
				var hit := 0
				for oid in LazyFx.g("Friends").all():
					var of: Dictionary = LazyFx.g("Friends").all()[oid]
					if oid == fid or String(of.get("status", "")) != "":
						continue
					if oid in kin:
						LazyFx.g("Friends").add_bond(oid, -40, true)
						hit += 1
					elif not war and String(of.get("village", "")) == fvid:
						LazyFx.g("Friends").add_bond(oid, -30, true)
						hit += 1
				if hit > 0:
					Hud.msg("%s'in ölüm haberi %s'ye yayıldı. Oradaki tanıdıkların senden uzaklaşıyor." % [f["name"], Game.village(fvid).get("name", fvid)], Color(1, 0.5, 0.45), 5.0)
			commit(KILL_CIV if vc["civ"] else KILL, "Bir köylüyü öldürdün" if vc["civ"] else "Bir köy ninjasını öldürdün", n.global_position)
	guards = guards.filter(func(g): return is_instance_valid(g) and not g.is_dead())
	# aranma puanı: köy dışında ve muhafızlar yokken yavaşça düşer
	decay_t += 0.5
	if decay_t >= 20.0:
		decay_t = 0.0
		var fl: Dictionary = Game.profile.get("flags", {})
		if int(fl.get("crime_heat", 0)) > 0 and guards.is_empty() and _village_at(Game.player.global_position) != Progress.home():
			fl["crime_heat"] = int(fl["crime_heat"]) - 1
