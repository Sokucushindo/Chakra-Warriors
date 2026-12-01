class_name TenroClanFX
extends RefCounted
## Tenrō klanı (Mui'nin klanı; Narutopedia "Fire Release: Heavenly Prison — imprisonment technique used by Mui's clan").
## Kaynak: refs/mui/*.json (Narutopedia), refs/kusa/Heavenly_Prison_Fire_Sword.png, Great_Fire_Heavenly_Prison.png (Naruto the Movie: Blood Prison).
##  · Kusakage-ryū Happa Shō: göz takip edemeyecek hızda açık el + yumruk + tekme dizisi; son darbe baskı noktasına -> bayılma (Mui, Naruto'yu böyle bayılttı)
##  · Tenrō Kaken: sağ elde büyük alev, kılıç biçimini alır; eti kolayca deler, saplanan alev alır. Süreli dönüşüm, çok uzun bekleme (filmde 2 kez)
##  · Katon: Gōka Tenrō: Tenrō'nun büyük hedeflerde de işleyen güçlü sürümü; damgalanırken bütün beden alev alır. Satori'yi bastırıp Muku'yu
##    insan hâline döndürdü -> karşıdakinin dönüşümünü / canavar pelerinini / lanetli mührünü bastırır (Sennin modu Tenrō'ya zaten direnir: dokunmaz)
## Ateş görselleri Katon'un kendi dili (KatonLib: alev dili, topak, Storm patlaması, yanık; kullanıcı 2026-12-01 "bizim ateşten farklı"); damga, iz, tüy, kutu kendi gölgelendiricileri. AI eşitliği: oyuncu ve NPC aynı işlev (yakın dövüş kancası Combat.hit_sphere).

const KAKEN_DUR := 12.0
const HAPPA_HITS := 9

static var _streak_mat: ShaderMaterial = null
static var _point_mat: ShaderMaterial = null

## Happa Shō hız izi: darbe yönünde kavisli, uçta incelen krem-beyaz iz (yumruğun / tekmenin geçtiği yay)
const STREAK := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float i_t = 0.0;
instance uniform float i_bend = 0.0;
void fragment() {
	vec2 p = UV;
	float y = p.y - 0.5 - i_bend * (p.x - 0.5) * (p.x - 0.5) * 1.6;   // yay
	float w = mix(0.03, 0.2, p.x);                                     // kuyruk ince, baş kalın
	float body = smoothstep(w, w * 0.25, abs(y));
	float head = smoothstep(0.0, 0.35, p.x) * (1.0 - smoothstep(0.92, 1.0, p.x));
	float sweep = smoothstep(i_t * 1.6 - 0.6, i_t * 1.6, p.x);        // iz baştan kuyruğa söner
	vec3 col = mix(vec3(0.95, 0.88, 0.72), vec3(1.0), smoothstep(w * 0.6, 0.0, abs(y)));
	ALBEDO = col;
	ALPHA = body * head * (1.0 - sweep) * (1.0 - smoothstep(0.7, 1.0, i_t)) * 0.85;
}
"""

## Baskı noktası: tek parlak nokta + dört kısa ışın (temas anı), hemen söner
const POINT := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
instance uniform float i_t = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float rays = max(smoothstep(0.06, 0.0, abs(p.x)) * smoothstep(1.0, 0.0, abs(p.y)), smoothstep(0.06, 0.0, abs(p.y)) * smoothstep(1.0, 0.0, abs(p.x)));
	float core = smoothstep(0.25, 0.0, r);
	float a = max(core, rays * (1.0 - i_t)) * (1.0 - smoothstep(0.5, 1.0, i_t));
	ALBEDO = mix(vec3(0.7, 0.85, 1.0), vec3(1.0), core);
	ALPHA = a;
}
"""

static func _mats() -> void:
	if _streak_mat != null:
		return
	var mk := func(code: String) -> ShaderMaterial:
		var sh := Shader.new()
		sh.code = code
		var m := ShaderMaterial.new()
		m.shader = sh
		return m
	_streak_mat = mk.call(STREAK)
	_point_mat = mk.call(POINT)


static func _quad(sz: Vector2, mat: Material) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = sz
	q.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _scene(c: Node) -> Node:
	return c.get_tree().current_scene


# ================================================================== Kusakage-ryū Happa Shō
static func kusakage_happasho(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mats()
	var tt = pj.tg(c, t, 9.0)
	if tt == null or not pj.live(tt):
		if c is Player:
			Hud.msg(LazyFx.g("Lang").t("Happa Shō: vuracak kimse yok (yakın menzil)."), Color(1.0, 0.8, 0.5))
		return
	pj.busy(c, 1.35)
	var to: Vector3 = tt.global_position - c.global_position
	to.y = 0.0
	if to.length() > 1.4:   # bir adımda dibine (göz takip edemez)
		var stop: Vector3 = tt.global_position - to.normalized() * 1.0
		var tw := c.create_tween()
		tw.tween_property(c, "global_position", Vector3(stop.x, c.global_position.y, stop.z), 0.1)
	if c.has_method("face_to"):
		c.face_to(tt.global_position)
	var moves := ["jab", "cross", "kick", "hook", "jab", "kick", "cross", "hook", "cross"]
	var m: float = Jutsu._mult(c)
	for k in HAPPA_HITS:
		pj.after(0.1 + k * 0.095, func():
			if not pj.live(c) or not pj.live(tt):
				return
			if c.has_method("face_to"):
				c.face_to(tt.global_position)
			pj.anim(c, moves[k], 3.4)
			var fw: Vector3 = (tt.global_position - c.global_position)
			fw.y = 0.0
			fw = fw.normalized() if fw.length() > 0.01 else Vector3.FORWARD
			var kick: bool = moves[k] == "kick"
			var at: Vector3 = tt.global_position + Vector3.UP * (0.8 if kick else 1.3) - fw * 0.3
			_streak(c, at, fw, k)
			pj.hit(c, at, 1.2, pj.inf(c, "kusakage_happasho", 0.16 * m, {"knock": 0.25, "kind": "light", "hitstop": 0.015, "melee": true}))
			Sfx.play("punch", at, randf_range(1.2, 1.6), 0.5))
	# son darbe: boyundaki baskı noktası -> bayılma (büyük gövdeli canavarda yalnız sersemlik)
	pj.after(0.1 + HAPPA_HITS * 0.095 + 0.08, func():
		if not pj.live(c) or not pj.live(tt):
			return
		pj.anim(c, "cross", 2.4)
		var neck: Vector3 = tt.global_position + Vector3.UP * 1.55
		var pt := _quad(Vector2(0.9, 0.9), _point_mat)
		_scene(c).add_child(pt)
		pt.global_position = neck + (c.global_position - tt.global_position).normalized() * 0.25
		var tk := [0.0]
		pj.every(0.35, 0.02, func(_i, _k):
			tk[0] += 0.02
			if is_instance_valid(pt):
				pt.set_instance_shader_parameter("i_t", tk[0] / 0.35), func():
			if is_instance_valid(pt):
				pt.queue_free())
		pj.hit(c, neck, 1.2, pj.inf(c, "kusakage_happasho", 0.55 * m, {"knock": 5.0, "kind": "heavy", "hitstop": 0.08, "melee": true}))
		var big: bool = float(tt.get("size") if tt.get("size") != null else 1.0) >= 2.0
		if pj.live(tt):
			pj.st(tt, "stun", 1.2 if big else 2.6)   # bayılma = sersem (oyunun işlediği durum; "sleep" düşman AI'da işlenmiyor)
			Combat.popup_text(tt.global_position + Vector3.UP * 2.4, LazyFx.g("Lang").t("Baskı noktası!"), Color(0.8, 0.9, 1.0))
		Sfx.play("hit_heavy", neck, 1.1, 0.8)
		pj.shake(0.2))


## Darbe izi: hedefe doğru, sırayla sağdan / soldan / aşağıdan gelen yaylar
static func _streak(c: Node3D, at: Vector3, fw: Vector3, k: int) -> void:
	var q := _quad(Vector2(1.7, 0.55), _streak_mat)
	_scene(c).add_child(q)
	var side: Vector3 = fw.cross(Vector3.UP).normalized()
	var roll: float = [0.0, 0.5, -0.9, 0.3, -0.4, 1.0, -0.2, 0.7, 0.0][k % 9]
	var xdir: Vector3 = fw
	var ydir: Vector3 = (Vector3.UP * cos(roll) + side * sin(roll)).normalized()
	var zdir: Vector3 = xdir.cross(ydir).normalized()
	q.global_transform = Transform3D(Basis(xdir, ydir, zdir), at - fw * 0.6)
	q.set_instance_shader_parameter("i_bend", [0.4, -0.5, 0.7, -0.3, 0.5, -0.7, 0.3, -0.4, 0.0][k % 9])
	var tw := q.create_tween()
	tw.tween_method(func(v: float): if is_instance_valid(q): q.set_instance_shader_parameter("i_t", v), 0.0, 1.0, 0.22)
	tw.tween_callback(q.queue_free)


# ================================================================== Tenrō Kaken
static func tenro_kaken(pj: PathJutsu, c: Node3D, _t: Node3D) -> void:
	_mats()
	pj.busy(c, 0.6)
	var hand: Node3D = pj.bone_attach(c, "RightHand")
	if hand == null:
		return
	var old = c.get_meta("tenro_kaken_node", null)
	if old is Node and is_instance_valid(old):
		(old as Node).queue_free()
	# alev kılıcı: Katon'un kendi alev dili (KatonLib tongue_mi, Storm tonları) parmak yönünde (+Y) uzanır; iki kat dil = kalın kılıç
	var blade := Node3D.new()
	hand.add_child(blade)
	blade.position = Vector3(0, 0.08, 0.02)
	var sc: float = float(c.get_meta("fit_body", 1.0)) if c.has_meta("fit_body") else 1.0
	var cards: Array = []
	for k in 3:
		var tm: MeshInstance3D = KatonLib.tongue_mi(1.5 * sc * (1.0 - k * 0.12), 0.42 * sc * (1.0 - k * 0.2), Vector3.UP, KatonLib.PAL_FIRE, 5 + k, 0.0, 1.2)
		tm.rotation.y = k * 1.05
		blade.add_child(tm)
		tm.scale = Vector3.ONE * 0.01
		cards.append(tm)
	c.set_meta("tenro_kaken_node", blade)
	var until: float = Game.now() + KAKEN_DUR
	c.set_meta("tenro_kaken", until)
	if c is Player:
		Buffs.add("tenro_kaken", KAKEN_DUR, {"melee": 1.55, "reach": 1.6, "_name": "Tenrō Kaken", "_desc": "alev kılıç: saplanan alev alır, korumayı deler"})
	elif c.has_method("add_buff"):
		c.add_buff("tenro_kaken", KAKEN_DUR, {"melee": 1.55, "reach": 1.6})
	Sfx.play("fire", c.global_position, 0.9, 0.8)
	var tk := [0.0]
	var done := func():
		if is_instance_valid(blade):
			blade.queue_free()
		if is_instance_valid(c) and float(c.get_meta("tenro_kaken", 0.0)) == until:
			c.remove_meta("tenro_kaken")
			c.remove_meta("tenro_kaken_node")
	pj.every(KAKEN_DUR, 0.05, func(_i, _k):
		tk[0] += 0.05
		if not is_instance_valid(blade) or not pj.live(c):
			done.call()
			return
		var g: float = clampf(tk[0] / 0.45, 0.0, 1.0) * (1.0 - smoothstep(KAKEN_DUR - 0.5, KAKEN_DUR, tk[0]))
		var heat: float = maxf(0.0, float(blade.get_meta("heat", 0.0)) - 0.1)
		blade.set_meta("heat", heat)
		blade.scale = Vector3.ONE * maxf(g, 0.01)
		if int(tk[0] * 20.0) % 6 == 0:   # kılıçtan yukarı kopan alev topakları
			KatonLib.fire_puff(c.get_tree().current_scene, blade.global_position + blade.global_transform.basis.y * randf_range(0.3, 1.2), 0.08, 0.2, 0.35, Vector3.UP * 1.8, KatonLib.PAL_FIRE, 1.15, 0.7)
		for q in cards:
			if is_instance_valid(q):
				q.scale = Vector3.ONE
				q.set_instance_shader_parameter("heat", 1.15 + heat * 0.3), done)


## Yakın dövüş kancası (Combat.hit_sphere, oyuncu + NPC): kılıç açıkken darbe ateşli, korumayı deler, saplanan yanar
static func kaken_on_hit(attacker: Node3D, f: Node3D, inf: Dictionary) -> void:
	if Game.now() > float(attacker.get_meta("tenro_kaken", 0.0)):
		return
	_mats()
	inf["element"] = "katon"
	inf["burn"] = maxf(float(inf.get("burn", 0.0)), 4.0)
	inf["pierce_guard"] = true
	inf["blade"] = true
	var bn = attacker.get_meta("tenro_kaken_node", null)
	if bn is Node3D and is_instance_valid(bn):
		(bn as Node3D).set_meta("heat", 1.0)
	# saplanan yerde Katon alevi: gövdeden yükselen dil + kopan topaklar
	var hp: Vector3 = f.global_position + Vector3.UP * 1.0
	var host: Node = _scene(attacker)
	KatonLib.tongue(host, hp, 1.3, 0.5, 0.6, Vector3.UP, Vector3.UP * 0.8, KatonLib.PAL_FIRE, 4, 1.2)
	for k in 3:
		KatonLib.fire_puff(host, hp + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.4), randf_range(-0.3, 0.3)), 0.12, 0.3, 0.45, Vector3.UP * 2.2, KatonLib.PAL_FIRE, 1.15, 0.6)


# ================================================================== Katon: Gōka Tenrō
static func katon_goka_tenro(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mats()
	var tt = pj.tg(c, t, 18.0)
	if tt == null or not pj.live(tt):
		if c is Player:
			Hud.msg(LazyFx.g("Lang").t("Gōka Tenrō: damgalanacak hedef yok."), Color(1.0, 0.7, 0.4))
		return
	pj.busy(c, 1.0)
	var to: Vector3 = tt.global_position - c.global_position
	to.y = 0.0
	var tr: float = float(tt.get("radius") if tt.get("radius") != null else 0.5)
	if to.length() > tr + 1.6:   # büyük hedefe de avuç: gövde kenarına atılır
		var stop: Vector3 = tt.global_position - to.normalized() * (tr + 1.0)
		var tw := c.create_tween()
		tw.tween_property(c, "global_position", Vector3(stop.x, c.global_position.y, stop.z), clampf(to.length() / 32.0, 0.08, 0.35)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if c.has_method("face_to"):
		c.face_to(tt.global_position)
	pj.anim(c, "push", 1.6)
	pj.after(0.36, func():
		if not pj.live(tt) or not pj.live(c):
			return
		var hgt: float = float(tt.get("height") if tt.get("height") != null else 1.8)
		var wd: float = maxf(0.9, tr * 1.3)
		# bütün beden alev alır (Katon dili): gövdenin çevresinde dikey alev dilleri, yükselen topaklar, yerde yanık; sonunda Storm patlaması
		var host: Node = _scene(c)
		var at: Vector3 = pj.gp(tt.global_position)
		var R: float = maxf(0.9, tr * 1.1)
		KatonLib.scorch(host, at, R * 1.8, 4.0)
		KatonLib.light(host, at + Vector3.UP * hgt * 0.6, Color(1.0, 0.55, 0.2), 6.0, 10.0, 1.8)
		for i in 10:
			var a := TAU * i / 10.0
			var bp: Vector3 = KatonLib.floor_at(at + Vector3(cos(a), 0, sin(a)) * R)
			KatonLib.tongue(host, bp, hgt * randf_range(1.1, 1.45), maxf(0.55, R * 0.45), 1.8, Vector3.UP, Vector3.ZERO, KatonLib.PAL_FIRE, 3, 1.2)
		pj.every(1.8, 0.08, func(_i, _k):
			if not is_instance_valid(tt):
				return
			for q in 3:
				var a := TAU * randf()
				KatonLib.fire_puff(host, tt.global_position + Vector3(cos(a) * R * 0.7, randf_range(0.2, hgt), sin(a) * R * 0.7), 0.15 * R, 0.4 * R, 0.45, Vector3.UP * 2.8, KatonLib.PAL_FIRE, 1.15, 0.7), func():
			KatonLib.fire_burst(host, at + Vector3.UP * hgt * 0.5, 0.5 * R, 1.6 * R, 0.7, 8, KatonLib.PAL_FIRE))
		Sfx.play("fire", tt.global_position, 0.6, 1.0)
		pj.shake(0.45)
		var m: float = Jutsu._mult(c) * Jutsu._elem_bonus(c, "katon")
		pj.hit(c, tt.global_position + Vector3.UP * hgt * 0.5, tr + 1.4, pj.inf(c, "katon_goka_tenro", 1.0 * m, {"knock": 0.0, "launch": 0.0, "kind": "heavy", "burn": 3.0}))
		if pj.live(tt):
			var jh = tt.get("jin_host")
			suppress(tt)
			var who: Node3D = tt
			if jh != null and is_instance_valid(jh) and pj.live(jh):
				who = jh   # canavar formu dağıldı: damga geri dönen jinchūriki'ye
			if pj.live(who):
				LazyFx.g("TenroFX").brand(pj, c, who))


## Bastırma (kanon: Gōka Tenrō Satori'yi bastırıp Muku'yu insan hâline döndürdü): canavar pelerini / tam dönüşüm, lanetli mühür söner.
## Oyuncu ve NPC aynı kural. Sennin modu dokunulmaz (Tenrō'ya zaten kısmen direnir).
static func suppress(tt: Node) -> void:
	var gone := false
	if tt is Player:
		var md = tt.combat.modes if tt.get("combat") != null else null
		if md != null and bool(md.get("beast")):
			md._end_beast()
			gone = true
		for b in ["juin1", "juin2"]:
			if Buffs.has(b):
				Buffs.remove(b)
				gone = true
	elif tt.get("jin_host") != null and is_instance_valid(tt.get("jin_host")):
		LazyFx.g("EnemyJin").form_broken(tt)   # düşman jinchūriki'nin tam dönüşümü: form dağılır, jinchūriki bitkin geri gelir
		gone = true
	else:
		var form = tt.get_meta("jin_form", null)
		if form != null and is_instance_valid(form):
			LazyFx.g("EnemyJin").form_broken(form)
			gone = true
		if int(tt.get_meta("jin_lvl", 0)) > 0:
			LazyFx.g("EnemyJin").clear_cloak(tt)
			tt.set_meta("jin_lvl", 0)
			tt.set_meta("jin_spent", true)
			gone = true
		var bf = tt.get("buffs")
		if bf is Dictionary:
			for b in ["juin1", "juin2", "beast"]:
				if (bf as Dictionary).has(b):
					(bf as Dictionary).erase(b)
					gone = true
	if gone and is_instance_valid(tt):
		Combat.popup_text((tt as Node3D).global_position + Vector3.UP * 2.6, LazyFx.g("Lang").t("Dönüşüm bastırıldı!"), Color(1.0, 0.55, 0.3))


# ================================================================== Kuchiyose: Sōtō Kaenken (Hōzuki Kalesi bekçi köpeği)
## Kanon (Narutopedia "Hōzuki Castle's Ninken"; Mui / Mujō / Benga): müdürden müdüre geçen çağrı. Dev ama çok hızlı, iki bağımsız baş,
## ağızlardan güçlü alev, kayayı yarıp geçer, kokudan iz sürer -> önce çağıranın Tenrō damgası vurduğu kaçağın peşine düşer.
const HOUND_DEF := {"name": "Hōzuki no Bannin", "model": "hozuki_hound", "h": 5.0, "hp": 1100.0, "role": "giant", "dmg": 45.0, "speed": 24.0,
	"lines": ["Kokusu burnumda. Zindandan kaçan olmaz.", "İki ağzım da aç!"]}

static func kuchiyose_sototo_kaenken(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mats()
	pj.busy(c, 0.8)
	for s in c.get_tree().get_nodes_in_group("summons"):   # tek bekçi: eskisi döner
		if s.get("owner_f") == c and String(s.def.get("model", "")) == "hozuki_hound":
			s.dismiss()
	var fw: Vector3 = pj.fwd(c, t)
	var pos: Vector3 = pj.gp(c.global_position + fw * 4.5)
	# avuç yere: ateşten mühür halkası, alev dilleri yükselir, köpek içinden çıkar
	pj.anim(c, "push", 1.4)
	var host: Node = _scene(c)
	KatonLib.scorch(host, pos, 3.4, 5.0)
	for k in 12:
		var a := TAU * k / 12.0
		KatonLib.tongue(host, KatonLib.floor_at(pos + Vector3(cos(a), 0, sin(a)) * 2.6), randf_range(2.0, 2.8), 0.7, 1.0, Vector3.UP, Vector3.ZERO, KatonLib.PAL_FIRE, 3, 1.2)
	pj.after(0.3, func(): KatonLib.fire_burst(host, pos + Vector3.UP * 1.4, 0.8, 2.6, 0.7, 10, KatonLib.PAL_FIRE))
	Sfx.play("fire", pos, 0.7, 0.9)
	pj.after(0.35, func():
		if not pj.live(c):
			return
		var sm = Summon.new()
		sm.contract = "köpek"
		sm.tier = 1
		sm.def = HOUND_DEF.duplicate(true)
		sm.owner_f = c
		sm.team = c.team
		_scene(c).add_child(sm)
		sm.global_position = pos
		sm.facing = c.facing if c.get("facing") != null else 0.0
		pj.shake(0.5)
		Sfx.play("boom", pos, 0.7)
		sm.say(HOUND_DEF["lines"].pick_random(), 3.0)
		# iz sürme: çağıranın damgaladığı (kaçan) hedef önce
		var prey: Node3D = null
		for f in c.get_tree().get_nodes_in_group("fighters"):
			var rc = f.get_meta("tenro", null)
			if rc is Dictionary and rc.get("by") == c and pj.live(f):
				prey = f
		if prey == null and pj.live(t):
			prey = t
		if prey != null:
			sm.tgt = prey)


## Bekçinin iki ağzından ateş: her başın ağzından hedefe doğru akan alev dilleri; yol boyunca vurur, yakar
static func hound_breath(s: Node3D, tgt: Node3D, dmg: float) -> void:
	_mats()
	var parts: Dictionary = s.get("parts")
	if parts == null or not parts.has("root"):
		return
	var to: Vector3 = (tgt.global_position + Vector3.UP) if tgt != null and is_instance_valid(tgt) else s.global_position + s.face_dir() * 14.0
	var froms: Array = []
	for hd in parts.get("heads", []):   # her baş kendi ağzından (baş o an nereye bakıyorsa)
		if is_instance_valid(hd):
			froms.append((hd as Node3D).global_transform * (parts.get("mouth_local", Vector3.ZERO) as Vector3))
	if froms.is_empty():
		froms.append((parts["root"] as Node3D).global_transform * (parts.get("mouth", Vector3.UP) as Vector3))
	var host: Node = _scene(s)
	for from in froms:
		var dir: Vector3 = (to - from).normalized()
		for k in 10:   # ağızdan akan Katon seli: topaklar sırayla doğup hedefe akar, büyüyüp söner
			var d0: float = 0.6 + k * 0.25
			s.get_tree().create_timer(k * 0.04).timeout.connect(func():
				KatonLib.fire_puff(host, from + dir * d0, 0.35, 1.3 + k * 0.08, 0.55, dir * 16.0 + Vector3.UP * 1.5, KatonLib.PAL_FIRE, 1.2, 0.55))
		for k in 6:
			Combat.hit_sphere(s, from + dir * (2.0 + k * 2.4), 1.6, {"dmg": dmg * 0.35, "knock": 2.0, "kind": "light", "element": "katon", "burn": 3.0, "dir": dir})
	Sfx.play("fire", s.global_position, 0.7, 1.0)


# ================================================================== Tenrō Kai (damga çözme)
## Kanon (Benga; Narutopedia: "başkasının vurduğu Tenrō çözülebilir"): kendi bedenindeki ya da yanındaki dostundaki Tenrō damgasını, chakra
## mührünü ve mühür bağını çözer. Bantlar akkor olup kül gibi dağılır.
static func tenro_kai(pj: PathJutsu, c: Node3D, _t: Node3D) -> void:
	_mats()
	pj.busy(c, 0.6)
	pj.anim(c, "cast_out", 1.4)
	var who: Array = []
	for f in c.get_tree().get_nodes_in_group("fighters"):
		if not pj.live(f) or f.global_position.distance_to(c.global_position) > 8.0:
			continue
		if f != c and Combat.hostile(c, f):
			continue
		var sealed: bool = f.has_meta("tenro") or (f.has_method("has_status") and (f.has_status("sealed") or f.has_status("bind")))
		if sealed:
			who.append(f)
	if who.is_empty():
		if c is Player:
			Hud.msg(LazyFx.g("Lang").t("Tenrō Kai: çözülecek bir mühür yok."), Color(1.0, 0.8, 0.5))
		return
	for f in who:
		var rc = f.get_meta("tenro", null)
		if rc is Dictionary and is_instance_valid(rc.get("node")):
			var hn: Node = rc["node"]
			for q in hn.get_children():
				if q is MeshInstance3D:
					q.set_instance_shader_parameter("i_glow", 1.0)
			c.get_tree().create_timer(0.35).timeout.connect(func():
				if is_instance_valid(hn):
					hn.queue_free())
		f.remove_meta("tenro")
		var st = f.get("statuses")
		if st is Dictionary:
			(st as Dictionary).erase("sealed")
			(st as Dictionary).erase("bind")
		# kül gibi dağılan mühür kırıntıları (yukarı)
		for k in 8:
			var e := _quad(Vector2(0.18, 0.18), _point_mat)
			_scene(c).add_child(e)
			var st0: Vector3 = f.global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.8, 1.6), randf_range(-0.3, 0.3))
			e.global_position = st0
			var tw := e.create_tween()
			tw.set_parallel(true)
			tw.tween_property(e, "global_position", st0 + Vector3(randf_range(-0.4, 0.4), randf_range(1.0, 1.8), randf_range(-0.4, 0.4)), 0.7)
			tw.tween_method(func(v: float): if is_instance_valid(e): e.set_instance_shader_parameter("i_t", v), 0.0, 1.0, 0.7)
			tw.chain().tween_callback(e.queue_free)
		Combat.popup_text(f.global_position + Vector3.UP * 2.3, LazyFx.g("Lang").t("Mühür çözüldü"), Color(1.0, 0.75, 0.45))
	Sfx.play("fire", c.global_position, 1.5, 0.4)


# ================================================================== Katon: Enben (ateş kırbacı)
## Kanon (Benga: "kırbaç gibi uzun bir ateş akıntısı yönetir"): elden çıkan esnek alev akıntısı önde geniş bir yay çizerek savrulur;
## yay boyunca herkesi yakar, tek hedefe dolanırsa onu kullanıcıya doğru çeker.
const WHIP_N := 16
const WHIP_LEN := 13.0

static func katon_enben(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mats()
	pj.busy(c, 0.9)
	var tt = pj.tg(c, t, WHIP_LEN + 1.0)
	if tt != null and c.has_method("face_to"):
		c.face_to(tt.global_position)
	pj.anim(c, "slash_b", 1.3)
	var fw: Vector3 = pj.fwd(c, tt)
	var side: Vector3 = fw.cross(Vector3.UP).normalized()
	var host: Node = _scene(c)
	var hit_done := {}
	var m: float = Jutsu._mult(c) * Jutsu._elem_bonus(c, "katon")
	var tk := [0.0]
	var DUR := 0.7
	var wrapped := [false]
	pj.every(DUR, 0.02, func(_i, _k):
		tk[0] += 0.02
		if not pj.live(c):
			return
		var u: float = tk[0] / DUR
		var hand: Vector3 = c.global_position + Vector3.UP * 1.3 + fw * 0.5
		var sweep: float = lerpf(-1.1, 1.1, smoothstep(0.1, 0.75, u))
		var pts: Array = [hand]
		for k in WHIP_N:
			var s: float = float(k + 1) / WHIP_N
			var a: float = sweep - s * 0.55 * sin(u * PI)   # uç geriden gelir (dalga)
			var reach: float = WHIP_LEN * s * smoothstep(0.0, 0.25, u + s * 0.05) * (1.0 - smoothstep(0.82, 1.0, u) * s)
			pts.append(hand + (fw * cos(a) - side * sin(a)) * reach + Vector3.UP * (sin(s * 6.0 + u * 12.0) * 0.3 - s * 0.7))
		# kırbaç gövdesi: eğri boyunca Katon alev topakları (kısa ömürlü, uca doğru küçülen); kesintisiz akan alev ipi okunur
		for k2 in range(1, pts.size(), 2):
			var s2: float = float(k2) / (pts.size() - 1)
			KatonLib.fire_puff(host, pts[k2], lerpf(0.4, 0.14, s2), lerpf(0.7, 0.26, s2), 0.18, Vector3.UP * 0.6, KatonLib.PAL_FIRE, 1.2, 0.8)
		if u > 0.12:
			for k in range(4, pts.size(), 3):
				var p: Vector3 = pts[k]
				var s: float = float(k) / (pts.size() - 1)
				for e in pj.enemies_near(c, p, 1.4):
					if not hit_done.has(e):
						hit_done[e] = true
						e.take_hit(pj.inf(c, "katon_enben", 0.45 * m, {"knock": 3.0, "kind": "heavy", "burn": 4.0, "dir": (e.global_position - c.global_position).normalized()}))
						# tek hedefe dolanma: ucu değen hedef kullanıcıya çekilir (kanon kırbaç)
						if e == tt and not wrapped[0] and s > 0.6:
							wrapped[0] = true
							var to: Vector3 = c.global_position + fw * 2.0
							var tw: Tween = e.create_tween()
							tw.tween_property(e, "global_position", Vector3(to.x, e.global_position.y, to.z), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
							pj.st(e, "stun", 0.6))
	Sfx.play("whoosh", c.global_position, 0.8, 0.8)
	Sfx.play("fire", c.global_position + fw * 4.0, 1.1, 0.7)


# ================================================================== Katon: Tenka (mühürle tutuşturma)
## Kanon (Benga: el mühürleriyle tutuşturma yaratır — Kokuri'nin şartlı tahliye belgesini yaktı): mermi yok; mühür biter bitmez hedefin
## bulunduğu yer alev alır: kaçılacak mermi yok. Küçük hasar, uzun yanık.
static func katon_tenka(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mats()
	var tt = pj.tg(c, t, 22.0)
	if tt == null or not pj.live(tt):
		if c is Player:
			Hud.msg(LazyFx.g("Lang").t("Tenka: tutuşturacak hedef yok."), Color(1.0, 0.8, 0.5))
		return
	pj.busy(c, 0.4)
	if c.has_method("face_to"):
		c.face_to(tt.global_position)
	var at: Vector3 = pj.gp(tt.global_position)
	# kıvılcım: önce tek parlak nokta, sonra ayak dibinden yükselen alev dilleri
	var sp := _quad(Vector2(0.7, 0.7), _point_mat)
	_scene(c).add_child(sp)
	sp.global_position = tt.global_position + Vector3.UP * 1.0
	var tw0 := sp.create_tween()
	tw0.tween_method(func(v: float): if is_instance_valid(sp): sp.set_instance_shader_parameter("i_t", v), 0.0, 1.0, 0.2)
	tw0.tween_callback(sp.queue_free)
	pj.after(0.12, func():
		if not pj.live(tt):
			return
		var host: Node = _scene(c)
		KatonLib.scorch(host, at, 1.4, 3.0)
		for k in 6:
			var a := TAU * k / 6.0
			KatonLib.tongue(host, KatonLib.floor_at(at + Vector3(cos(a), 0, sin(a)) * 0.55), randf_range(1.8, 2.4), 0.5, 1.0, Vector3.UP, Vector3.ZERO, KatonLib.PAL_FIRE, 3, 1.2)
		KatonLib.fire_burst(host, at + Vector3.UP * 0.8, 0.3, 1.1, 0.5, 6, KatonLib.PAL_FIRE)
		var m: float = Jutsu._mult(c) * Jutsu._elem_bonus(c, "katon")
		tt.take_hit(pj.inf(c, "katon_tenka", 0.35 * m, {"knock": 0.5, "kind": "light", "burn": 7.0}))
		Sfx.play("fire", at, 1.3, 0.8))


# ================================================================== Gokuraku no Hako (Box of Ultimate Bliss)
## Kanon (Narutopedia "Box of Ultimate Bliss", "Satori"; refs/mui/Box_of_Ultimate_Bliss.png, Satori.png): her yüzünde ağzı ardına kadar açık
## şeytan maskesi olan dev kömür karası kutu. Açmak muazzam chakra ister (Muku'nunki yetmedi; bir jinchūriki'nin chakrası açtı).
## Açılınca kutunun kuklası Satori çıkar: başsız, göğsünde kemik dişli ağız, kara tüylü kanatlar; düşmanları yakalayıp kutuya atar,
## kutuya atılanlar müttefik olur. Kimse kontrol etmezse çılgına döner ve her şeyi içine çeker. Kukla geri itilince ya da aracı (çağıran)
## ölünce kutu kapanır. Oyunda: jinchūriki ya da 2500+ azami chakra şart; kutu 14 sn açık; chakra bedeli sürer; chakra biterse çılgın.
const BOX_DUR := 14.0
const BOX_R := 15.0
const BOX_CHAKRA := 2500.0
const BOX_COL := Color(0.2, 0.19, 0.21)

static var _void_mat: ShaderMaterial = null
static var _feather_mat: ShaderMaterial = null

## Satori tüyü: kara, ortası koyu damarlı, uçları sivri tüy (UV.y boyuna)
const FEATHER_SH := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = UV.y;
	float w = sin(y * 3.14159) * 0.95;
	if (abs(x) > w) discard;
	float vane = step(0.5, fract((y + abs(x) * 0.35) * 14.0));
	vec3 c = mix(vec3(0.08, 0.07, 0.1), vec3(0.18, 0.15, 0.22), vane * 0.6);
	c = mix(c, vec3(0.5, 0.45, 0.5), smoothstep(0.08, 0.0, abs(x)));
	ALBEDO = c;
}
"""

## Ağızların içi: dönerek içe akan kara-mor boşluk
const VOID_SH := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;   // oval ağız (dudak halkasının içi)
	float a = atan(p.y, p.x) + TIME * 2.5 - r * 6.0;
	float arms = 0.5 + 0.5 * sin(a * 3.0);
	vec3 c = mix(vec3(0.02, 0.0, 0.04), vec3(0.32, 0.1, 0.42), arms * smoothstep(1.0, 0.2, r) * 0.7);
	ALBEDO = c;
}
"""


static func _box_mesh() -> ArrayMesh:
	var b := MB.new()
	var S := 6.0
	b.add("box", Vector3(0, S * 0.5, 0), Vector3(S, S, S), BOX_COL)
	var relief := BOX_COL.lightened(0.12)
	for k in 4:
		var yaw := k * 90.0
		var bs := Basis(Vector3.UP, deg_to_rad(yaw))
		var f := func(v: Vector3) -> Vector3: return bs * v
		var z := -S * 0.5 - 0.05
		# kaş çıkıntısı yanlara kanat gibi açılır, göz çukurları, burun, ardına kadar açık oval ağız (içi ayrı: boşluk)
		b.add("box", f.call(Vector3(0, S * 0.74, z - 0.12)), Vector3(S * 0.72, S * 0.09, 0.3), relief, Vector3(0, yaw, 0))
		for sx in [-1.0, 1.0]:
			b.add("box", f.call(Vector3(sx * S * 0.3, S * 0.8, z - 0.1)), Vector3(S * 0.24, S * 0.07, 0.24), relief, Vector3(0, yaw, -18.0 * sx))
			b.add("sphere", f.call(Vector3(sx * S * 0.15, S * 0.66, z - 0.02)), Vector3(S * 0.14, S * 0.07, 0.12), BOX_COL.darkened(0.6), Vector3(0, yaw, 0), 10)
			b.add("box", f.call(Vector3(sx * S * 0.47, S * 0.5, z - 0.08)), Vector3(0.35, S * 0.9, 0.3), relief.darkened(0.05), Vector3(0, yaw, 0))   # kenar sütunu
			for j in 9:
				b.add("sphere", f.call(Vector3(sx * S * 0.47, S * 0.1 + j * S * 0.1, z - 0.26)), Vector3(0.28, 0.2, 0.18), relief.lightened(0.05), Vector3(0, yaw, 0), 6)   # boncuk
		b.add("sphere", f.call(Vector3(0, S * 0.58, z - 0.18)), Vector3(S * 0.1, S * 0.1, 0.35), relief, Vector3(0, yaw, 0), 10)   # burun
		b.add("torus", f.call(Vector3(0, S * 0.34, z - 0.1)), Vector3(S * 0.5, S * 0.42, 0.5), relief, Vector3(90, yaw, 0), 20)    # ağız dudağı
	return b.build(Props.toon())


static func _satori_mesh() -> ArrayMesh:
	var b := MB.new()
	var dk := Color(0.24, 0.21, 0.27)
	var bone := Color(0.93, 0.9, 0.82)
	var claw := Color(0.75, 0.6, 0.45)
	b.add("sphere", Vector3(0, 0, 0), Vector3(2.2, 2.4, 1.6), dk, Vector3.ZERO, 14)          # başsız gövde (tüylü)
	b.add("sphere", Vector3(0, 0.1, -0.7), Vector3(1.1, 0.55, 0.4), Color(0.05, 0.02, 0.04), Vector3.ZERO, 12)   # göğüsteki ağız
	for k in 6:
		var u := (k / 5.0) * 2.0 - 1.0
		b.add("cone", Vector3(u * 0.45, -0.05 - absf(u) * 0.08, -0.85), Vector3(0.12, 0.45 + (0.25 if absf(u) > 0.6 else 0.0), 0.12), bone, Vector3(180, 0, 0), 6)   # kemik dişler
	for sx in [-1.0, 1.0]:
		# kanat: omuzdan açılan uzun tüy yelpazesi
		for j in 7:
			var a := deg_to_rad(20.0 + j * 14.0)
			var L := 4.2 - j * 0.3
			b.add("box", Vector3(sx * (1.0 + cos(a) * L * 0.5), 0.8 + sin(a) * L * 0.5, 0.3), Vector3(L, 0.5, 0.06), dk.darkened(0.1 + j * 0.03), Vector3(0, 0, sx * rad_to_deg(a)))
		# sıska kollar ve kemiksi pençeler
		b.add("cyl", Vector3(sx * 0.9, -1.3, -0.2), Vector3(0.18, 1.8, 0.18), dk, Vector3(0, 0, sx * 12.0), 6)
		for f in 3:
			b.add("cone", Vector3(sx * (1.1 + f * 0.1), -2.35, -0.25 + f * 0.12), Vector3(0.08, 0.5, 0.08), claw, Vector3(180, 0, 0), 5)
		b.add("cyl", Vector3(sx * 0.4, -2.0, 0.2), Vector3(0.14, 1.6, 0.14), dk, Vector3.ZERO, 6)   # bacak
	b.add("cyl", Vector3(0, -1.0, 0.9), Vector3(0.08, 2.6, 0.08), dk, Vector3(40, 0, 0), 5)        # ince kuyruk
	return b.build(Props.toon())


static func gokuraku_no_hako(pj: PathJutsu, c: Node3D, t: Node3D) -> void:
	_mats()
	if _void_mat == null:
		var sh := Shader.new()
		sh.code = VOID_SH
		_void_mat = ShaderMaterial.new()
		_void_mat.shader = sh
	var mc: float = float(c.get("max_chakra")) if c.get("max_chakra") != null else 0.0
	var jin: bool = (c is Player and String(Game.profile.get("jinchuriki", "")) != "") or (c.get("arch") is Dictionary and (c.arch as Dictionary).has("beast"))
	if not jin and mc < BOX_CHAKRA:
		if c is Player:
			Hud.msg(LazyFx.g("Lang").t("Kutuyu açmaya chakran yetmiyor: bir jinchūriki'nin chakrası ya da 2500 azami chakra gerekir."), Color(1.0, 0.6, 0.5))
		return
	pj.busy(c, 1.2)
	pj.anim(c, "cast_in", 1.0)
	var fw: Vector3 = pj.fwd(c, t)
	var at: Vector3 = pj.gp(c.global_position + fw * 11.0)
	var box := Node3D.new()
	_scene(c).add_child(box)
	box.global_position = at - Vector3.UP * 7.0
	box.look_at(box.global_position - fw, Vector3.UP)
	var bm := MeshInstance3D.new()
	bm.mesh = _box_mesh()
	box.add_child(bm)
	for k in 4:   # ağızların içi: dönen boşluk
		var q := _quad(Vector2(2.6, 2.2), _void_mat)
		box.add_child(q)
		var bs := Basis(Vector3.UP, deg_to_rad(k * 90.0))
		q.transform = Transform3D(bs, bs * Vector3(0, 2.04, -3.08))
	var col := StaticBody3D.new()   # kutu katı (üstüne çıkılır, içinden geçilmez)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(6, 6, 6)
	cs.shape = bx
	cs.position = Vector3(0, 3, 0)
	col.add_child(cs)
	box.add_child(col)
	var sat := MeshInstance3D.new()
	sat.mesh = _satori_mesh()
	box.add_child(sat)
	sat.position = Vector3(0, 10.5, 0)
	sat.scale = Vector3.ONE * 0.01
	# yerden yükselir
	var tw := box.create_tween()
	tw.tween_property(box, "global_position", at, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(sat, "scale", Vector3.ONE * 1.6, 0.5).set_trans(Tween.TRANS_BACK)
	pj.shake(1.0)
	Sfx.play("earth", at, 0.5, 1.0)
	if c is Player:
		Hud.banner(LazyFx.g("Lang").t("GOKURAKU NO HAKO"), LazyFx.g("Lang").t("Kutu açıldı. Satori düşmanları içine çekiyor; chakran tükenirse kutu çılgına döner!"), Color(0.75, 0.55, 0.95))
	var captured := {}
	var tk := [0.0]
	var feather_t := [0.0]
	var close := func():
		if not is_instance_valid(box):
			return
		var tc := box.create_tween()
		tc.tween_property(sat, "scale", Vector3.ONE * 0.01, 0.3)
		tc.tween_property(box, "global_position", at - Vector3.UP * 7.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tc.tween_callback(box.queue_free)
	pj.after(1.0, func():
		pj.every(BOX_DUR, 0.1, func(_i, _k):
			tk[0] += 0.1
			if not is_instance_valid(box):
				return
			if not pj.live(c):   # aracı öldü: kutu kapanır
				close.call()
				tk[0] = BOX_DUR + 1.0
				return
			sat.position.y = 10.5 + sin(tk[0] * 3.0) * 0.6
			sat.rotation.y += 0.05
			# bedel: kutu açık kaldıkça chakra emer; biterse çılgın (kimse kontrol etmiyor)
			if c.get("chakra") != null:
				c.chakra = maxf(0.0, float(c.chakra) - mc * 0.012)
			var berserk: bool = c.get("chakra") != null and float(c.chakra) <= 1.0
			var center: Vector3 = at + Vector3.UP * 2.0
			for f in c.get_tree().get_nodes_in_group("fighters"):
				if not pj.live(f) or f == box:
					continue
				var dv: Vector3 = center - f.global_position
				var d := dv.length()
				if d > BOX_R:
					continue
				var foe: bool = Combat.hostile(c, f)
				if not foe and not berserk:
					continue
				if f == c and not berserk:
					continue
				if f.get("size") != null and float(f.get("size")) >= 2.5:
					continue   # dev canavar çekilmez (kutu kendinden büyüğü yutamaz)
				# çekim: kutunun ağzına doğru
				var pull: Vector3 = dv.normalized() * lerpf(9.0, 3.0, d / BOX_R) * 0.1
				pull.y = 0.0
				f.global_position += pull
				var dh: float = Vector2(dv.x, dv.z).length()   # kutu katı: çekilen duvarın dibinde kalır (yarı genişlik 3 m + gövde)
				if dh < 4.4 and not captured.has(f):
					captured[f] = true
					_box_swallow(pj, c, f, foe and not berserk)
			# Satori'nin tüy atışı (kanon Feather Launching): en yakın düşmana tüy yağmuru
			feather_t[0] -= 0.1
			if feather_t[0] <= 0.0:
				feather_t[0] = 1.2
				var near: Node3D = null
				var bd := 30.0
				for e in pj.enemies_near(c, center, 30.0):
					var dd: float = e.global_position.distance_to(center)
					if dd < bd:
						bd = dd
						near = e
				if near != null:
					_feathers(pj, c, sat.global_position, near)
			, close))


## Kutunun ağzına düşen: kısa süre yok olur (kutunun içinde), sonra çağıranın safında geri çıkar (kanon: kutuya atılan müttefik olur).
## Çılgın kutuda ya da dostsa: yalnız ağır hasar alıp tükürülür.
static func _box_swallow(pj: PathJutsu, c: Node3D, f: Node3D, convert: bool) -> void:
	var boss: bool = f is Boss or (f.get("arch") is Dictionary and (f.arch as Dictionary).has("boss"))
	f.take_hit(pj.inf(c, "gokuraku_no_hako", 1.2, {"knock": 0.0, "kind": "heavy"}))
	if not pj.live(f):
		return
	var keep: Vector3 = f.global_position
	f.visible = false
	pj.st(f, "stun", 2.2)
	Combat.popup_text(keep + Vector3.UP * 2.4, LazyFx.g("Lang").t("Kutuya çekildi!"), Color(0.75, 0.55, 0.95))
	pj.after(2.0, func():
		if not is_instance_valid(f):
			return
		f.visible = true
		if not pj.live(f):
			return
		if convert and not boss and f is Enemy and not f is Player:
			f.team = c.team
			f.target = null
			Combat.popup_text(f.global_position + Vector3.UP * 2.6, LazyFx.g("Lang").t("Kutudan müttefik olarak çıktı"), Color(0.8, 0.6, 1.0))
			pj.after(30.0, func():
				if pj.live(f):
					f.team = "enemy"
					f.target = null
					pj.st(f, "stun", 2.0)))


## Satori'nin tüyleri: hedefe doğru uçan kara tüyler; delip geçer
static func _feathers(pj: PathJutsu, c: Node3D, from: Vector3, tt: Node3D) -> void:
	if _feather_mat == null:
		var fsh := Shader.new()
		fsh.code = FEATHER_SH
		_feather_mat = ShaderMaterial.new()
		_feather_mat.shader = fsh
	for k in 6:
		var q := _quad(Vector2(0.3, 1.2), _feather_mat)
		_scene(c).add_child(q)
		var to: Vector3 = tt.global_position + Vector3.UP + Vector3(randf_range(-1, 1), randf_range(-0.5, 0.5), randf_range(-1, 1))
		var p0: Vector3 = from + Vector3(randf_range(-2, 2), randf_range(-1, 1), randf_range(-2, 2))
		q.global_position = p0
		q.look_at(to, Vector3.UP)
		q.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var tw := q.create_tween()
		tw.tween_interval(k * 0.06)
		tw.tween_property(q, "global_position", to, 0.28)
		tw.tween_callback(func():
			if is_instance_valid(q):
				q.queue_free()
			if pj.live(tt) and pj.live(c):
				tt.take_hit(pj.inf(c, "gokuraku_no_hako", 0.12, {"knock": 1.0, "kind": "light", "pierce_guard": true})))
