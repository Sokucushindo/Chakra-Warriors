extends RefCounted
## Kurulumlar (Discord önerisi asdasdasd.png, 2026-12-13): dört ayrı jutsu çubuğu. Etkin çubuk her zaman profile["slots"];
## geçişte o anki çubuk kendi kurulumuna yazılır, yenisi yüklenir. Savaşta da geçilir (0 tuşu); peş peşe geçişe kısa ara.

const N := 4
const SWITCH_CD := 1.5
static var _last := -100.0


static func _p() -> Dictionary:
	return Game.profile


static func index() -> int:
	return clampi(int(_p().get("build_i", 0)), 0, N - 1)


static func label(i: int) -> String:
	return Lang.t("Kurulum %d") % (i + 1)


static func _ensure() -> Array:
	var p := _p()
	if not p.get("builds") is Array:
		p["builds"] = []
	var b: Array = p["builds"]
	while b.size() < N:
		b.append({})
	return b


## i. kuruluma geç. Boş kurulum ilk açılışta şimdiki çubuğun kopyasıyla başlar (oyuncu sonra değiştirir).
static func switch_to(i: int, from_key := false) -> bool:
	var p := _p()
	if p.is_empty():
		return false
	i = posmod(i, N)
	var cur := index()
	if i == cur:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if from_key and now - _last < SWITCH_CD:
		Hud.msg(Lang.t("Kurulum değiştirmek için biraz bekle."), Color(1, 0.7, 0.5), 1.0)
		return false
	_last = now
	var b := _ensure()
	b[cur] = {"slots": (p.get("slots", []) as Array).duplicate()}
	var nb: Dictionary = b[i]
	var learned: Array = (p.get("learned", []) as Array) + LazyFx.g("SpecialSlots").refresh(p)
	var sl: Array = (nb.get("slots", p.get("slots", [])) as Array).duplicate()
	for k in sl.size():
		if sl[k] != null and String(sl[k]) != "" and not String(sl[k]) in learned:
			sl[k] = ""   # artık bilinmeyen teknik (miras, göz çıkarma...) çubukta kalmaz
	while sl.size() < 9:
		sl.append("")
	p["slots"] = sl
	p["build_i"] = i
	Sfx.play("click", null, 1.2)
	Hud.msg(label(i), Color(0.75, 0.9, 1.0), 1.2)
	return true


static func next() -> void:
	switch_to(index() + 1, true)
