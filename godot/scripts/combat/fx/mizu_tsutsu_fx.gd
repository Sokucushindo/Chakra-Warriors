extends RefCounted
## Mizu Tsutsu (su matarası) — Hōzuki klanı. Kanon: Suigetsu bedenini sıvılaştırdıkça su kaybeder; yanında taşıdığı şişeden
## içerek bedenindeki suyu yerine koyar (Shippūden, Taka). 2026-12-09 kullanıcı: "Hōzukilere item olarak su ekle, Akimichi hapı
## gibi seçip [Y] ile içelim, su barını doldursun, içme animasyonu da yap".
## Mekanik: tükenmez, bekleme süreli (Akimichi haplarıyla aynı kayıt). Bir içiş su barını REFILL kadar doldurur.
## Animasyon: matara sağ elde belirir, el ağza kalkar, baş geriye atılıp yudumlanır (yutkunma sesleri), el iner, matara kaybolur.
## NPC Hōzuki aynı işlevle içer (ClanTrait: su azalınca, bekleme süresiyle).

const Yk = preload("res://scripts/combat/fx/yakin_kit.gd")

const REFILL := 60.0
const CD := 30.0
const DRINK_T := 1.5   # elin ağza kalkması + yudumlar + iniş


static func _bottle() -> Mesh:
	return Yk.mesh("mizu_tsutsu", func():
		var b = MB.new()
		var plastic = Color(0.62, 0.8, 0.92)
		var water = Color(0.3, 0.6, 0.9)
		b.add("cyl", Vector3.ZERO, Vector3(0.056, 0.15, 0.056), plastic, Vector3.ZERO, 12)                # gövde
		b.add("cyl", Vector3(0, -0.02, 0), Vector3(0.05, 0.1, 0.05), water, Vector3.ZERO, 12)          # içindeki su
		b.add("cyl", Vector3(0, 0.035, 0), Vector3(0.058, 0.012, 0.058), Color(0.85, 0.93, 1.0), Vector3.ZERO, 12)   # etiket bandı
		b.add("cyl", Vector3(0, 0.088, 0), Vector3(0.032, 0.03, 0.032), plastic, Vector3.ZERO, 10)    # boyun
		b.add("cyl", Vector3(0, 0.108, 0), Vector3(0.036, 0.016, 0.036), Color(0.2, 0.42, 0.85), Vector3.ZERO, 10)   # kapak
		return b.build(Props.toon()))


static func available() -> bool:
	return String(Game.profile.get("clan", "")) == "hozuki"


## Oyuncu: ClanMech.use_extra_pill çağırır (bekleme süresini o yazar). true = içildi.
static func use(who: Node3D) -> bool:
	if who is Player:
		var CM = LazyFx.g("ClanMech")
		if float(Game.profile.get("su", CM.SU_MAX)) >= CM.SU_MAX - 0.5:
			Hud.msg("Bedenindeki su zaten dolu.", Color(0.4, 0.75, 1.0))
			return false
		if who.combat and not who.combat.action in ["", "guard"]:
			return false
	drink(who)
	return true


## İçme animasyonu + suyun dolması (oyuncu ve NPC)
static func drink(who: Node3D) -> void:
	var m = who.get("model")
	if m != null and m.get("overlay") != null:
		CastAnim.play(who, "mizu_tsutsu")   # el ağza, baş geri (PathJutsu.PANIM)
	var ba: BoneAttachment3D = null
	var pj = LazyFx.g("PathJutsu").get_pinst()
	if pj:
		ba = pj.bone_attach(who, "RightHand")
	if ba:
		var mi = MeshInstance3D.new()
		mi.mesh = _bottle()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ba.add_child(mi)
		mi.position = Vector3(0.0, 0.08, 0.035)
		mi.rotation_degrees = Vector3(0, 0, -90)   # avuçta yatay kavranır, ağzı başparmak tarafında (dudağa)
		var s0: float = 1.0 / maxf(0.01, ba.global_transform.basis.get_scale().x)
		mi.scale = Vector3.ONE * 0.05
		var tw = mi.create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE * s0, 0.12)
		tw.tween_interval(DRINK_T - 0.24)
		tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.12)
		tw.tween_callback(ba.queue_free)
	# yudumlar: baş geriyken üç kısa yutkunma, su her yudumda biraz dolar
	for k in 3:
		Yk.after(who, 0.5 + k * 0.28, func():
			Sfx.play("water", who.global_position + Vector3.UP * 1.5, 1.45 + randf() * 0.15, 0.35)
			_add(who, REFILL / 3.0))
	Yk.after(who, DRINK_T, func():
		if who is Player:
			Hud.msg("Su içtin: bedenindeki su doldu (%d/%d)." % [int(Game.profile.get("su", 0.0)), int(LazyFx.g("ClanMech").SU_MAX)], Color(0.4, 0.75, 1.0), 2.0))


static func _add(who: Node3D, v: float) -> void:
	var CM = LazyFx.g("ClanMech")
	if who is Player:
		Game.profile["su"] = minf(CM.SU_MAX, float(Game.profile.get("su", CM.SU_MAX)) + v)
	else:
		who.set_meta("su", minf(CM.SU_MAX, float(who.get_meta("su", CM.SU_MAX)) + v))
