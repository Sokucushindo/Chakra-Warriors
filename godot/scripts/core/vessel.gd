extends RefCounted
## Fushi Tensei (Beden Değiştirme, kanon: Orochimaru). 2026-12-13 Discord (yaaani.png): teknik yalnız kısa bir güçlendirme
## veriyordu, beden çalınmıyordu. Kanon mekanik:
##  - Kap: direnci kırılmış (canı %30'un altında ya da sersem) bir insan ninja, 4 m içinde.
##  - İrade: kap senden güçlüyse ruhunu geri iter (Sasuke) — geçiş olmaz, ruhun hırpalanır (canın %25'i).
##  - Geçiş: görünüş, cinsiyet, yaş ve klan kanı kabın; ustalık, jutsular, anılar (profil) senin. Eski göz nakilleri eski bedende.
##  - Kabın kendi ruhu yok olur (ölür, cesedi kalmaz).
##  - Ret: beden ~3 yıl sonra ruhu reddetmeye başlar (kanon: Orochimaru 3 yılda bir beden değiştirir): can yavaşça erir,
##    chakra yenilenmez gibi olur — yeni kap bulunca biter. Yaşlılık ölümü yeni bedenin yaşından sayılır: ölümsüzlük yolu.

const REJECT_YEARS := 3.0


static func try_transfer(c: Node3D, t: Node3D) -> bool:
	if not c is Player:
		return false
	var v := _vessel(c, t)
	if v == null:
		Hud.msg(Lang.t("Fushi Tensei: direnci kırılmış bir ninja gerekir (canı az ya da sersem, yakınında)."), Color(1, 0.7, 0.6), 3.0)
		return false
	var p: Dictionary = Game.profile
	if int(v.level) > int(p.get("level", 1)) + 10:
		c.hp = maxf(1.0, c.hp - c.max_hp * 0.25)
		Hud.banner("FUSHI TENSEI", Lang.t("Kabın iradesi ruhunu geri itti!"), Color(0.9, 0.5, 0.6))
		return false
	var lk: Dictionary = (v.look as Dictionary).duplicate(true)
	var yrs := _years_of(lk)
	var vclan := String((v.arch as Dictionary).get("clan", lk.get("clan", ""))) if v.arch is Dictionary else String(lk.get("clan", ""))
	# kabın ruhu yok olur: ceset kalmaz (beden artık senin)
	if not v.dead:
		v.hp = 0.0
		v.die({"attacker": c, "kind": "light", "fushi": true})
	v.visible = false
	# yeni beden
	for k in ["age", "keep_hair", "years", "outfit", "weapon_r", "weapon_l"]:
		lk.erase(k)
	lk["village"] = p.get("village", lk.get("village", "konoha"))
	var old_look: Dictionary = p.get("look", {})
	for k in ["top", "top2", "pants", "top_style", "pants_style", "sandal", "band", "vest"]:   # giydiklerin üstünde kalır
		if old_look.has(k):
			lk[k] = old_look[k]
	p["look"] = lk
	p["gender"] = String(lk.get("gender", p.get("gender", "m")))
	Aging.set_years(p, yrs)
	if vclan != "" and vclan != "none":
		var bc: Array = p.get("blood_clans", [])
		if not vclan in bc:
			bc.append(vclan)
		p["blood_clans"] = bc
		p["clan"] = vclan   # kanın klanı (göz / klan tekniği şartları bu bedenden)
	# eski bedenin nakil gözleri eski bedende kalır
	var eq: Dictionary = p.get("equip", {})
	for slot in ["sag_goz", "sol_goz"]:
		eq.erase(slot)
	p["vessel_t"] = Aging.clock()
	p["vessels"] = int(p.get("vessels", 0)) + 1
	p.erase("vessel_warn")
	Aging._shown.clear()
	c.rebuild_model()
	c.hp = c.max_hp
	Hud.banner("FUSHI TENSEI", Lang.t("Ruhun yeni bedene geçti (%d yaşında).") % int(yrs), Color(0.85, 0.75, 0.95))
	LazyFx.g("Journal").add(Lang.t("Fushi Tensei ile yeni bir bedene geçtin. Bu beden yaklaşık üç yıl sonra seni reddetmeye başlayacak."), "milestone")
	Game.save_game()
	return true


static func _vessel(c: Node3D, t: Node3D) -> Enemy:
	var best: Enemy = null
	var bd := 4.0
	var cands: Array = [t] if t != null else []
	cands.append_array(c.get_tree().get_nodes_in_group("fighters"))
	for f in cands:
		if not is_instance_valid(f) or not (f is Enemy) or f.dead or f.hp <= 0.0 or not (f.look is Dictionary) or (f.look as Dictionary).is_empty():
			continue
		if f.has_meta("summon") or f.has_meta("beast") or f.has_meta("puppet") or f.has_meta("clone"):
			continue
		var weak: bool = f.hp <= f.max_hp * 0.3 or f.state in ["stun", "down", "knock", "hit"] or (f.statuses as Dictionary).has("stun") or (f.statuses as Dictionary).has("paralyze")
		if not weak:
			continue
		var d := c.global_position.distance_to(f.global_position)
		if d < bd:
			bd = d
			best = f
	return best


static func _years_of(lk: Dictionary) -> float:
	if lk.get("years") != null:
		return float(lk["years"])
	return {"child": 10.0, "teen": 14.0, "young": 17.0}.get(String(lk.get("age", "adult")), 24.0)


## Ret: Aging.tick'ten 4 sn'de bir
static func tick(pl: Node) -> void:
	var p: Dictionary = Game.profile
	if not p.has("vessel_t") or pl == null or not is_instance_valid(pl):
		return
	var y := (Aging.clock() - float(p["vessel_t"])) / Aging.YEAR
	if y < REJECT_YEARS:
		return
	if not p.get("vessel_warn", false):
		p["vessel_warn"] = true
		Hud.banner("FUSHI TENSEI", Lang.t("Beden ruhunu reddetmeye başladı: yeni bir kap bul."), Color(0.9, 0.55, 0.65))
	if pl.hp > pl.max_hp * 0.3:
		pl.hp -= pl.max_hp * 0.006   # 4 sn'de %0.6: savaşta fark edilir, kendi başına öldürmez
	pl.chakra = maxf(0.0, pl.chakra - pl.max_chakra * 0.01)
