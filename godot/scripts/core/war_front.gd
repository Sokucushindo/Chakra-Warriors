extends RefCounted
## Cephe dünyada (2026-12-01, Kage derinleştirme madde 7c; kullanıcı: "savaş gerçek bölgelerde olsun"). İki köy savaştayken
## cephenin bulunduğu küçük ülkede (WorldRelations.front_of), o ülkenin köyünün dışında, iki tarafın kampı karşı karşıya kurulur:
## çadırlar, köyün renginde sancak ve kanjisi. Oyuncu yaklaşınca (FRONT_R) iki köyün GERÇEK ninjaları (WorldPeople) kamplarından
## çıkıp ortada çatışır; azalan taraf dalga dalga takviye alır. Ölenler savaş sayımına (WorldRelations._add_dead), köyün savaş
## yorgunluğuna ve klanının kırgınlığına (WarHome) işler — dünya oyuncuya göre değil, savaşın kendisine göre.
##  · Köyün taraftaysa kendi ninjaların yanında (team "player"), karşı taraftaysan sana da saldırırlar.
##  · Tarafsızsan iki taraf sana dokunmaz ("war_neutral"; sen vurursan vurduğun taraf döner).
const FRONT_R := 520.0      # bu yakınlıkta kamplar + çatışma kurulur
const DROP_R := 760.0       # bu uzaklıkta kaldırılır
const OUT := 230.0          # cephe köyünün merkezinden dışarı (m)
const CAMP_GAP := 46.0      # iki kamp arası yarı mesafe
const WAVE := Vector2(28.0, 42.0)
const SIDE_MAX := 9         # bir tarafın bu ziyarette sahaya sürebileceği en çok kişi
const KANJI := {"konoha": "火", "suna": "風", "kiri": "水", "kumo": "雷", "iwa": "土"}
const COL := {"konoha": Color(0.75, 0.2, 0.15), "suna": Color(0.82, 0.66, 0.38), "kiri": Color(0.3, 0.48, 0.72), "kumo": Color(0.9, 0.8, 0.3), "iwa": Color(0.48, 0.36, 0.27)}

static var cur := {}         # {"k", "a", "b", "c", "root", "nodes": {a: [], b: []}, "sent": {a: n, b: n}, "wave": t}
static var _t := 0.0


static func center_of(k: String) -> Vector3:
	var w: Dictionary = WorldRelations.D()["war"].get(k, {})
	var fr := String(w.get("front", ""))
	var ab := k.split("|")
	var vf: Dictionary = Game.village(fr)
	var va: Dictionary = Game.village(ab[0])
	var vb: Dictionary = Game.village(ab[1])
	if vf.is_empty() or va.is_empty() or vb.is_empty():
		return Vector3.INF
	# harita biriminde: cephe köyünün merkezinden iki savaşan köyün ortasına doğru, köyün SINIRININ dışına (eskiden 230 m: Taki /
	# Oto gibi geniş köylerde kamplar evlerin arasına kuruluyordu)
	var mf := Vector2(float(vf["x"]), float(vf["y"]))
	var mmid := (Vector2(float(va["x"]), float(va["y"])) + Vector2(float(vb["x"]), float(vb["y"]))) * 0.5
	var dir := (mmid - mf).normalized() if mmid.distance_to(mf) > 1.0 else Vector2(0, 1)
	var dist := float(vf.get("r", 100.0)) * 1.6 + 60.0
	var c := Game.from_map(mf + dir * dist)
	for i in 8:   # hâlâ bir köyün içindeyse dışarı it
		if String(LazyFx.g("VillageFall").vid_at(c, 1.15)) == "":
			break
		dist += float(vf.get("r", 100.0)) * 0.3 + 40.0
		c = Game.from_map(mf + dir * dist)
	c = Missions.open_ground(c, 60.0)
	c.y = Game.ground_height(c.x, c.z)
	return c


static var enabled := true   # testte kapatılabilir; 2026-12-01 doğrulandı: çatışma, ölü sayımı, takviye, tarafsız oyuncuya dokunulmaz
static func tick(dt: float) -> void:
	if not enabled:
		return
	_t -= dt
	if _t > 0.0 or Game.player == null or Game.profile.is_empty():
		return
	_t = 0.5
	if not cur.is_empty():
		_live_tick()
		return
	if Missions.quiet() or (Interiors.inst != null and Interiors.inst.inside != ""):
		return
	var pp: Vector3 = Game.player.global_position
	for k in WorldRelations.D()["war"].keys():
		var ab := String(k).split("|")
		if not (ab[0] in WorldRelations.GREAT and ab[1] in WorldRelations.GREAT):
			continue
		var c := center_of(String(k))
		if c != Vector3.INF and (Vector2(c.x - pp.x, c.z - pp.z).length() < FRONT_R or _in_front_land(String(k), pp)):
			_open(String(k), c)
			return


## Oyuncu cephe ülkesinin köy topraklarında mı: haber "Cephe: Tanigakure" der, oyuncu köye gider; kamplar köy sınırının
## dışında (Tani'de merkezden 860 m) kurulduğu için köyde hiçbir şey görmüyordu (Discord 2026-12-06). Köye girince cephe açılır,
## kamplar haritada işaretlenir.
static func _in_front_land(k: String, pp: Vector3) -> bool:
	var vf: Dictionary = Game.village(String(WorldRelations.D()["war"].get(k, {}).get("front", "")))
	if vf.is_empty():
		return false
	return Game.to_map(pp).distance_to(Vector2(float(vf["x"]), float(vf["y"]))) < float(vf.get("r", 100.0)) * 1.3


static func _open(k: String, c: Vector3) -> void:
	var ab := k.split("|")
	var a := ab[0]
	var b := ab[1]
	var va: Dictionary = Game.village(a)
	var axis := Game.from_map(Vector2(float(va["x"]), float(va["y"]))) - c
	axis.y = 0.0
	axis = axis.normalized()
	var bd := Builder.new(Game.world, c.x, -c.z, c.y, "WarFront")
	bd.landscape = false
	cur = {"k": k, "a": a, "b": b, "c": c, "axis": axis, "root": bd.root, "nodes": {a: [], b: []}, "sent": {a: 0, b: 0}, "wave": 0.0}
	for side in [a, b]:
		var s := 1.0 if side == a else -1.0
		var cc := axis * CAMP_GAP * s
		_camp(bd, Vector3(cc.x, 0, -cc.z), side, axis * s)
	bd.finish()
	var home := Progress.home()
	var fr := String(WorldRelations.D()["war"][k].get("front", ""))
	if home in [a, b] and not Orgs.is_rogue():
		Hud.banner(LazyFx.g("Lang").t("CEPHE"), LazyFx.g("Lang").t("%s topraklarında %s ile savaş sürüyor. Köyünün ninjaları kampından çıkıyor.") % [WorldPeople.vname(fr), WorldPeople.vname(b if home == a else a)], Color(1.0, 0.5, 0.4))
	else:
		Hud.msg(LazyFx.g("Lang").t("%s topraklarında %s ile %s savaşıyor. Tarafsızsın: araya girmezsen sana dokunmazlar.") % [WorldPeople.vname(fr), WorldPeople.vname(a), WorldPeople.vname(b)], Color(1.0, 0.75, 0.55), 7.0)
	if Missions.active().is_empty() and Vector2(c.x - Game.player.global_position.x, c.z - Game.player.global_position.z).length() > 120.0:
		Game.profile["waypoint"] = [c.x, c.y, c.z, LazyFx.g("Lang").t("Cephe kampları")]   # köyden bakınca kamplar görünmüyor: yönü haritada
	_wave(a, 3)
	_wave(b, 3)


## Kamp: 3 çadır, sancak direği + köyün renginde bez ve kanjisi, yerde ateş çukuru (Builder koordinatı: x, y, n; n = −z)
static func _camp(bd: Builder, at: Vector3, side: String, face: Vector3) -> void:
	var col: Color = COL.get(side, Color(0.5, 0.5, 0.5))
	var yaw := rad_to_deg(atan2(face.x, face.z))
	var side_v := Vector3(face.z, 0, -face.x)
	for i in 3:
		var o: Vector3 = at + Vector3(side_v.x, 0, -side_v.z) * float(i - 1) * 7.0 + Vector3(face.x, 0, -face.z) * (6.0 if i == 1 else 2.0)
		bd.box(o + Vector3(0, 0.9, 0), Vector3(4.2, 1.8, 3.4), Color(0.78, 0.74, 0.62), yaw, true)
		bd.roof(o + Vector3(0, 1.8, 0), Vector3(4.8, 1.6, 4.0), Color(0.62, 0.58, 0.48).lerp(col, 0.25), yaw)
	var fp: Vector3 = at - Vector3(face.x, 0, -face.z) * 3.0
	bd.cyl(fp + Vector3(0, 3.5, 0), 0.25, 7.0, Color(0.32, 0.22, 0.14), true, 8)
	bd.box(fp + Vector3(0, 5.6, 0) + Vector3(side_v.x, 0, -side_v.z) * 1.1, Vector3(2.2, 2.6, 0.08), col, yaw, false)
	bd.kanji(fp + Vector3(0, 5.6, 0) + Vector3(side_v.x, 0, -side_v.z) * 1.1 - Vector3(face.x, 0, -face.z) * 0.06, String(KANJI.get(side, "")), 1.6, Color(0.95, 0.93, 0.88), yaw + 180.0)
	bd.cyl(at + Vector3(0, 0.15, 0), 1.4, 0.3, Color(0.25, 0.22, 0.2), false, 10)


static func _team_of(side: String) -> String:
	var home := Progress.home()
	if Orgs.is_rogue() or not home in [cur["a"], cur["b"]]:
		return "enemy"
	return "player" if side == home else "enemy"


## Bir taraftan n gerçek ninja kampından çıkar (sahadaki sayı ve bu ziyarette gönderilen üst sınırla)
static func _wave(side: String, n: int) -> void:
	var sent: int = int(cur["sent"][side])
	var used: Array = []
	for nd in cur["nodes"][side]:
		if is_instance_valid(nd):
			used.append(String(nd.arch.get("world_person", "")))
	var pool: Array = WorldRelations._people(side, 1).filter(func(p): return not String(p["id"]) in used and not p.get("missing", false))
	pool.shuffle()
	var s := 1.0 if side == cur["a"] else -1.0
	var base: Vector3 = cur["c"] + (cur["axis"] as Vector3) * CAMP_GAP * s * 0.8
	var team := _team_of(side)
	var neutral := team == "enemy" and not Progress.home() in [cur["a"], cur["b"]] or Orgs.is_rogue()
	for p in pool.slice(0, mini(n, SIDE_MAX - sent)):
		var a: Dictionary = WorldPeople.arch_of(p)
		a["respawn"] = false
		var e := Enemy.new()
		e.setup(a)
		Game.player.get_tree().current_scene.add_child(e)
		var q: Vector3 = Missions.open_ground(base + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 8.0)
		e.global_position = q + Vector3.UP * 0.3
		e.home = cur["c"]
		e.team = team
		e.set_meta("faction", side)
		e.set_meta("war_side", side)
		if neutral:
			e.set_meta("war_neutral", true)   # tarafsız oyuncuya dokunmaz (Combat.hostile)
		e.state = "chase"
		cur["nodes"][side].append(e)
		cur["sent"][side] = int(cur["sent"][side]) + 1


static func _live_tick() -> void:
	var k := String(cur["k"])
	var pp: Vector3 = Game.player.global_position
	var c: Vector3 = cur["c"]
	if not WorldRelations.D()["war"].has(k) or (Vector2(c.x - pp.x, c.z - pp.z).length() > DROP_R and not _in_front_land(k, pp)):
		close()
		return
	for side in [cur["a"], cur["b"]]:
		var alive: Array = []
		for nd in cur["nodes"][side]:
			if not is_instance_valid(nd):
				continue
			if nd.dead:
				if not nd.has_meta("war_counted"):
					nd.set_meta("war_counted", true)
					WorldRelations._add_dead(k, side, 1)
					var pid := String(nd.arch.get("world_person", ""))
					var pr: Dictionary = WorldPeople.get_p(pid)
					if not pr.is_empty():
						LazyFx.g("WarHome").on_war_dead(pr, side)
				continue
			alive.append(nd)
			# hedefi yoksa karşı tarafın en yakınına yürür (kamp önünde boş durmasın)
			if nd.target == null or not is_instance_valid(nd.target):
				var best = null
				var bd := 1e9
				for o in cur["nodes"][cur["b"] if side == cur["a"] else cur["a"]]:
					if is_instance_valid(o) and not o.dead:
						var dd: float = o.global_position.distance_to(nd.global_position)
						if dd < bd:
							bd = dd
							best = o
				if best != null:
					nd.target = best
					nd.state = "chase"
		cur["nodes"][side] = alive
	cur["wave"] = float(cur["wave"]) - 0.5
	if float(cur["wave"]) <= 0.0:
		cur["wave"] = randf_range(WAVE.x, WAVE.y)
		for side in [cur["a"], cur["b"]]:
			if (cur["nodes"][side] as Array).size() < 2:
				_wave(side, 2)


static func close() -> void:
	if cur.is_empty():
		return
	for side in cur["nodes"]:
		for nd in cur["nodes"][side]:
			if is_instance_valid(nd) and not nd.dead:
				nd.queue_free()   # sahadan çekilir (kişi dünyada yaşamaya devam eder)
	if is_instance_valid(cur["root"]):
		cur["root"].queue_free()
	cur = {}
