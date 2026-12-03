extends RefCounted
## İÇ MEKÂN EŞYA MODELLERİ (2026-12-02 kullanıcı: "kıyafet modelleyebiliyorsan eşya da modelleyebilirsin; kutu yığını Minecraft gibi").
## Kaynak: refs/furniture (Konoha arşiv kütüphanesi: tepesi pervazlı uzun ahşap kitaplık, dikmeli açık merdiven; Hokage makamı:
## kâğıt yığınlı masa; Ichiraku tahta kaplama). Her parça pahlı kenarlı (MB.add_bevel), paneller gömme, pervaz / kaide / kulp /
## bağlantı ayrı parça; yuvarlak parçalar profil boyunca döndürülmüş (Loft). Yerel eksen: x sağ, y yukarı, +z ÖN (oturan / bakan
## taraf). xf: yerleşim (orijin = zemin merkezi, ölçeksiz).

static func L():
	return LazyFx.g("Loft")


static func bev(mb: MB, xf: Transform3D, c: Vector3, s: Vector3, b: float, col: Color) -> void:
	mb.add_bevel(xf * c, s, b, col, xf.basis.orthonormalized())


## Döner parça: dikey eksende profil (alttan üste yarıçaplar) — tornalanmış ayak, dikme, çömlek
static func lathe(mb: MB, xf: Transform3D, base: Vector3, h: float, prof: Array, col, seg := 12) -> void:
	L().blob(mb, xf * (base + Vector3(0, h * 0.5, 0)), xf.basis.y, h, prof, col, seg)


## Döner yüzey: kesit profili (Vector2(yarıçap, yükseklik), alttan üste, açık uçlu) eksen etrafında; yumuşak normaller.
## Saksı, kâse, vazo, tornalanmış parça (kapalı kapsül değil: kenar / dudak / iç yüz profille çizilir).
static func revolve(mb: MB, xf: Transform3D, prof: Array, cols, seg := 18) -> void:
	var n := prof.size()
	var base := mb.verts.size()
	for i in n:
		var p: Vector2 = prof[i]
		var pa: Vector2 = prof[maxi(0, i - 1)]
		var pb: Vector2 = prof[mini(n - 1, i + 1)]
		var tng := (pb - pa).normalized()
		var nrm2 := Vector2(tng.y, -tng.x)   # profil dışa normal (r, y)
		var col: Color = cols[i] if cols is Array else cols
		for k in seg + 1:
			var a := TAU * k / seg
			var dirv := Vector3(cos(a), 0, sin(a))
			mb.verts.append(xf * (dirv * p.x + Vector3(0, p.y, 0)))
			mb.normals.append((xf.basis * (dirv * nrm2.x + Vector3(0, nrm2.y, 0))).normalized())
			mb.colors.append(col)
			mb.uvs.append(Vector2.ZERO)
	for i in n - 1:
		for k in seg:
			var a0 := base + i * (seg + 1) + k
			var a1 := a0 + 1
			var b0 := a0 + seg + 1
			var b1 := b0 + 1
			mb.idx.append_array(PackedInt32Array([a0, a1, b0, a1, b1, b0]))


## z ekseni boyunca ucuz silindir (rulo, çubuk): r yarıçap, ln boy
static func cylz(mb: MB, xf: Transform3D, c: Vector3, r: float, ln: float, col: Color, seg := 8) -> void:
	mb.add_xf("cyl", Transform3D(xf.basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(r * 2.0, ln, r * 2.0)), xf * c), col, seg)


static func _wood(c: Color, k: int) -> Color:   # tahta tonu oynaması (parça parça aynı olmasın)
	return c.darkened(0.04 * (k % 3)).lightened(0.03 * ((k / 3) % 2))


# ------------------------------------------------------------------ kitaplık
## Kitaplık: kaide + iki yan (ön yüzde çerçeve pervazı) + tepe pervazı (üç kademe) + gömme arka panel + ön dudaklı raflar +
## dolu raflar (değişen boy / en / renk, sırt bantları, yaslanan son kitap, yatık yığın, parşömen demeti, küçük kutu)
static func bookcase(mb: MB, xf: Transform3D, w := 1.8, h := 2.4, dp := 0.42, wood := Color(0.42, 0.27, 0.16), seed := 1, books := true) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var t := 0.05
	bev(mb, xf, Vector3(0, 0.06, 0.0), Vector3(w + 0.04, 0.12, dp + 0.03), 0.015, wood.darkened(0.2))     # kaide
	for sx in [-1.0, 1.0]:
		bev(mb, xf, Vector3(sx * (w * 0.5 - t * 0.5), h * 0.5, 0), Vector3(t, h, dp), 0.012, wood)          # yan
		bev(mb, xf, Vector3(sx * (w * 0.5 - t * 0.5), h * 0.5, dp * 0.5 + 0.008), Vector3(t + 0.03, h - 0.1, 0.02), 0.006, wood.lightened(0.06))   # yüz çerçevesi
	bev(mb, xf, Vector3(0, h * 0.5, -dp * 0.5 + 0.012), Vector3(w - t * 2.0, h - 0.14, 0.02), 0.004, wood.darkened(0.28))   # arka panel
	# tepe pervazı: üç kademe dışa taşar
	bev(mb, xf, Vector3(0, h - 0.03, 0), Vector3(w + 0.02, 0.06, dp + 0.02), 0.01, wood)
	bev(mb, xf, Vector3(0, h + 0.025, 0.01), Vector3(w + 0.08, 0.05, dp + 0.06), 0.012, wood.lightened(0.05))
	bev(mb, xf, Vector3(0, h + 0.07, 0.015), Vector3(w + 0.12, 0.04, dp + 0.09), 0.012, wood.darkened(0.05))
	var rows := maxi(3, int((h - 0.2) / 0.42))
	var sh := (h - 0.16) / rows
	var pal := [Color(0.55, 0.16, 0.12), Color(0.16, 0.22, 0.38), Color(0.22, 0.34, 0.22), Color(0.48, 0.36, 0.22), Color(0.82, 0.76, 0.6), Color(0.3, 0.2, 0.14), Color(0.6, 0.45, 0.2)]
	for ri in rows + 1:
		var y := 0.12 + ri * sh
		if ri > 0 and ri < rows + 1:
			bev(mb, xf, Vector3(0, y, 0.0), Vector3(w - t * 2.0, 0.035, dp - 0.04), 0.006, _wood(wood, ri))   # raf
			bev(mb, xf, Vector3(0, y - 0.01, dp * 0.5 - 0.03), Vector3(w - t * 2.0, 0.05, 0.025), 0.006, wood.lightened(0.04))   # ön dudak
		if not books or ri >= rows:
			continue
		# raf dolumu (soldan sağa)
		var x := -w * 0.5 + t + 0.02
		var xe := w * 0.5 - t - 0.02
		while x < xe - 0.05:
			var kind := r.randf()
			if kind < 0.08 and xe - x > 0.4:   # yatık kitap yığını
				var nb := r.randi_range(2, 4)
				var yy := y + 0.02
				for q in nb:
					var bh := r.randf_range(0.035, 0.05)
					var bw := r.randf_range(0.2, 0.28)
					var c: Color = pal[r.randi() % pal.size()]
					bev(mb, xf, Vector3(x + bw * 0.5 + r.randf_range(-0.01, 0.01), yy + bh * 0.5, 0.0), Vector3(bw, bh, 0.2), 0.006, c)
					bev(mb, xf, Vector3(x + bw * 0.5, yy + bh * 0.5, 0.0), Vector3(bw - 0.02, bh - 0.008, 0.205), 0.002, Color(0.92, 0.88, 0.76))   # sayfa
					yy += bh
				x += 0.32
			elif kind < 0.16 and xe - x > 0.25:   # parşömen demeti
				for q in 3:
					var py: float = y + 0.05 + (q / 2) * 0.08
					var px: float = x + 0.06 + (q % 2) * 0.09 + (q / 2) * 0.045
					cylz(mb, xf, Vector3(px, py, 0.0), 0.04, 0.22, Color(0.9, 0.85, 0.7), 8)
					cylz(mb, xf, Vector3(px, py, 0.0), 0.018, 0.25, Color(0.22, 0.14, 0.1), 6)   # rulo çubuğu (iki uçtan taşar)
				x += 0.24
			elif kind < 0.2 and xe - x > 0.2:   # küçük kutu
				bev(mb, xf, Vector3(x + 0.08, y + 0.07, 0.0), Vector3(0.15, 0.12, 0.2), 0.01, Color(0.36, 0.24, 0.16))
				bev(mb, xf, Vector3(x + 0.08, y + 0.135, 0.0), Vector3(0.16, 0.025, 0.21), 0.006, Color(0.28, 0.18, 0.12))
				x += 0.19
			else:   # dik kitap
				var bw2 := r.randf_range(0.028, 0.065)
				var bh2 := minf(sh - 0.07, r.randf_range(0.2, 0.33))
				var bd := r.randf_range(0.17, 0.24)
				var c2: Color = pal[r.randi() % pal.size()]
				var lean := 0.0
				if x + bw2 > xe - 0.12 and r.randf() < 0.5:
					lean = r.randf_range(8.0, 16.0)
				var bxf := xf * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-lean)), Vector3(x + bw2 * 0.5, y + 0.018, -0.02))
				bev(mb, bxf, Vector3(0, bh2 * 0.5, 0), Vector3(bw2, bh2, bd), 0.005, c2)
				if r.randf() < 0.45:   # sırt bandı (köşe bütçesi: kitap başına en çok iki kutu)
					bev(mb, bxf, Vector3(0, bh2 * 0.8, bd * 0.5 + 0.002), Vector3(bw2 + 0.002, 0.014, 0.004), 0.001, c2.lightened(0.35))
				x += bw2 + (0.004 if r.randf() < 0.8 else r.randf_range(0.01, 0.03)) + (bh2 * sin(deg_to_rad(lean)) if lean > 0.0 else 0.0)
				if lean > 0.0:
					x = xe


# ------------------------------------------------------------------ makam / çalışma masası
## Masa: pervazlı kalın tabla, iki yanda çekmeceli ayak (gömme çekmece yüzleri + pirinç kulp), önde gömme panelli etek, alt kaide.
## props: üstünde kâğıt yığınları, mürekkep taşı + fırça, parşömen
static func desk(mb: MB, xf: Transform3D, w := 2.2, dp := 0.95, wood := Color(0.4, 0.25, 0.15), props := true, seed := 2) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var H := 0.78
	var brass := Color(0.78, 0.62, 0.3)
	bev(mb, xf, Vector3(0, H - 0.03, 0), Vector3(w, 0.06, dp), 0.018, wood.lightened(0.06))                       # tabla
	bev(mb, xf, Vector3(0, H - 0.075, 0), Vector3(w - 0.04, 0.035, dp - 0.04), 0.01, wood.darkened(0.08))         # tabla altı pervaz
	var pw := minf(0.55, w * 0.27)
	for sx in [-1.0, 1.0]:
		var px: float = sx * (w * 0.5 - pw * 0.5 - 0.03)
		bev(mb, xf, Vector3(px, (H - 0.1) * 0.5 + 0.04, 0), Vector3(pw, H - 0.14, dp - 0.08), 0.015, wood)          # ayak gövdesi
		bev(mb, xf, Vector3(px, 0.03, 0), Vector3(pw + 0.04, 0.06, dp - 0.04), 0.012, wood.darkened(0.2))          # kaide
		for q in 3:   # çekmeceler (arkada, oturan tarafında: -z)
			var dy: float = 0.15 + q * 0.19
			bev(mb, xf, Vector3(px, dy, -(dp - 0.08) * 0.5 - 0.012), Vector3(pw - 0.07, 0.16, 0.025), 0.008, _wood(wood.lightened(0.05), q))
			L().blob(mb, xf * Vector3(px, dy + 0.02, -(dp - 0.08) * 0.5 - 0.04), xf.basis.x, 0.11, [0.008, 0.012, 0.012, 0.008], brass, 6)
		# ön yüzde gömme panel
		bev(mb, xf, Vector3(px, (H - 0.1) * 0.5 + 0.04, (dp - 0.08) * 0.5 + 0.008), Vector3(pw - 0.1, H - 0.3, 0.02), 0.01, wood.lightened(0.04))
	bev(mb, xf, Vector3(0, H * 0.55, dp * 0.5 - 0.06), Vector3(w - pw * 2.0 - 0.06, H * 0.5, 0.03), 0.01, wood.darkened(0.06))   # ön etek
	bev(mb, xf, Vector3(0, H * 0.55, dp * 0.5 - 0.04), Vector3(w - pw * 2.0 - 0.2, H * 0.36, 0.02), 0.008, wood.lightened(0.03))  # gömme panel
	if not props:
		return
	var paper := Color(0.95, 0.94, 0.88)
	for k in 3:   # kâğıt yığınları
		var sx2: float = [-0.62, 0.55, 0.78][k] * (w * 0.5)
		var n := r.randi_range(3, 9)
		for q in n:
			var py: float = H + 0.006 + q * 0.012
			var rot: float = r.randf_range(-6.0, 6.0)
			bev(mb, xf * Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), Vector3(sx2, py, r.randf_range(-0.12, 0.05))), Vector3.ZERO, Vector3(0.3, 0.01, 0.4), 0.002, paper.darkened(0.04 * (q % 3)))
	bev(mb, xf, Vector3(-0.1, H + 0.02, -0.15), Vector3(0.16, 0.04, 0.24), 0.01, Color(0.15, 0.15, 0.17))         # mürekkep taşı
	L().tube(mb, [xf * Vector3(0.12, H + 0.015, -0.2), xf * Vector3(0.3, H + 0.015, -0.12)], [0.008, 0.006], Color(0.36, 0.24, 0.12), 6, 2)   # fırça
	L().blob(mb, xf * Vector3(0.3, H + 0.016, -0.12), xf * Vector3(0.36, H + 0.016, -0.09) - xf * Vector3(0.3, H + 0.016, -0.12), 0.06, [0.01, 0.014, 0.004], Color(0.08, 0.08, 0.08), 6)
	L().blob(mb, xf * Vector3(0.05, H + 0.035, 0.1), xf.basis.x, 0.38, [0.03, 0.034, 0.034, 0.03], Color(0.9, 0.84, 0.66), 10)   # açılmamış parşömen


# ------------------------------------------------------------------ sandalye
## Sandalye: pahlı (hafif incelen) ayaklar + ayak bağı çıtaları, minderli oturak, arkalıkta iki dikme + kavisli tepe kirişi +
## üç dik çıta; arms: kolçaklar. Oturak üstü 0.46 m.
static func chair(mb: MB, xf: Transform3D, wood := Color(0.42, 0.27, 0.16), pad := Color(0.5, 0.16, 0.14), arms := false) -> void:
	var sw := 0.46
	var sy := 0.42
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var lx: float = sx * (sw * 0.5 - 0.03)
			var lz: float = sz * (sw * 0.5 - 0.03)
			bev(mb, xf, Vector3(lx, sy * 0.5, lz), Vector3(0.04, sy, 0.04), 0.008, wood)
		bev(mb, xf, Vector3(sx * (sw * 0.5 - 0.03), 0.14, 0), Vector3(0.025, 0.025, sw - 0.08), 0.005, wood.darkened(0.1))   # yan bağ
	bev(mb, xf, Vector3(0, 0.14, -(sw * 0.5 - 0.03)), Vector3(sw - 0.08, 0.025, 0.025), 0.005, wood.darkened(0.1))
	bev(mb, xf, Vector3(0, sy + 0.015, 0), Vector3(sw, 0.04, sw), 0.012, wood.lightened(0.04))                    # oturak tahtası
	L().blob(mb, xf * Vector3(0, sy + 0.05, 0.01), xf.basis.x, sw - 0.04, [Vector2(0.17, 0.02), Vector2(0.21, 0.035), Vector2(0.215, 0.04), Vector2(0.21, 0.035), Vector2(0.17, 0.02)],
		[pad.darkened(0.08), pad, pad.lightened(0.07), pad, pad.darkened(0.08)], 12)
	for sx2 in [-1.0, 1.0]:   # arkalık dikmeleri (hafif geriye)
		var b0: Vector3 = xf * Vector3(sx2 * (sw * 0.5 - 0.03), sy, -(sw * 0.5 - 0.03))
		var b1: Vector3 = xf * Vector3(sx2 * (sw * 0.5 - 0.035), sy + 0.5, -(sw * 0.5 + 0.03))
		mb.add_bevel((b0 + b1) * 0.5, Vector3(0.038, b0.distance_to(b1), 0.038), 0.008, wood, Basis(xf.basis.x.normalized(), (b1 - b0).normalized(), xf.basis.x.normalized().cross((b1 - b0).normalized())))
	L().tube(mb, [xf * Vector3(-sw * 0.5 + 0.02, sy + 0.47, -(sw * 0.5 + 0.02)), xf * Vector3(0, sy + 0.5, -(sw * 0.5 + 0.045)), xf * Vector3(sw * 0.5 - 0.02, sy + 0.47, -(sw * 0.5 + 0.02))],
		[Vector2(0.05, 0.02), Vector2(0.055, 0.022), Vector2(0.05, 0.02)], wood.lightened(0.05), 8, 4, true, true, Callable(), xf.basis.z)   # kavisli tepe kirişi
	for k in 3:   # dik çıtalar
		var cx: float = -0.1 + k * 0.1
		var c0: Vector3 = xf * Vector3(cx, sy + 0.05, -(sw * 0.5 - 0.02))
		var c1: Vector3 = xf * Vector3(cx, sy + 0.45, -(sw * 0.5 + 0.03))
		mb.add_bevel((c0 + c1) * 0.5, Vector3(0.035, c0.distance_to(c1), 0.014), 0.004, wood.darkened(0.04), Basis(xf.basis.x.normalized(), (c1 - c0).normalized(), xf.basis.x.normalized().cross((c1 - c0).normalized())))
	if arms:
		for sx3 in [-1.0, 1.0]:
			bev(mb, xf, Vector3(sx3 * (sw * 0.5 + 0.01), sy + 0.24, -0.02), Vector3(0.05, 0.03, sw - 0.02), 0.01, wood.lightened(0.06))
			bev(mb, xf, Vector3(sx3 * (sw * 0.5 - 0.0), sy + 0.12, sw * 0.5 - 0.06), Vector3(0.03, 0.22, 0.03), 0.006, wood)


# ------------------------------------------------------------------ merdiven
## Açık ahşap merdiven (arşiv kaynağı): burunlu basamak tahtası + geri çekik basamak yüzü + iki pahlı yan kiriş; rails tarafında
## tornalanmış dikmeler (her basamak), başta ve sonda başlıklı baba dikme, yuvarlak küpeşte. Yerel: alt uç z=0 (y=0), üst uç
## z=run (y=rise), x merkez. Çarpışma çağıranda (ramp_col).
static func stairs(mb: MB, xf: Transform3D, w: float, run: float, rise: float, wood := Color(0.44, 0.28, 0.16), rails := [-1.0, 1.0]) -> void:
	var n := maxi(3, roundi(rise / 0.19))
	var rh := rise / n
	var rd := run / n
	for k in n:
		var z := rd * (k + 0.5)
		var y := rh * (k + 1)
		bev(mb, xf, Vector3(0, y - 0.025, z - 0.015), Vector3(w, 0.05, rd + 0.04), 0.01, _wood(wood.lightened(0.07), k))   # basamak tahtası (öne 4 cm taşar)
		bev(mb, xf, Vector3(0, y - rh * 0.5 - 0.025, z - rd * 0.5 + 0.03), Vector3(w - 0.06, rh - 0.05, 0.025), 0.004, wood.darkened(0.1))   # basamak yüzü
	var hyp := sqrt(run * run + rise * rise)
	var dirv := Vector3(0, rise, run).normalized()
	var upv := Vector3(0, run, -rise).normalized()
	for sx in [-1.0, 1.0]:   # yan kirişler
		var mid: Vector3 = Vector3(sx * (w * 0.5 + 0.03), rise * 0.5 - 0.05, run * 0.5 - 0.04)
		mb.add_bevel(xf * mid, Vector3(0.06, 0.3, hyp + 0.22), 0.012, wood.darkened(0.15), xf.basis.orthonormalized() * Basis(Vector3(1, 0, 0), upv, dirv))
	for sx2 in rails:
		var rx: float = float(sx2) * (w * 0.5 - 0.04)
		var top := []
		for k in n + 1:
			var z2: float = rd * k - (0.0 if k < n else 0.0)
			var y2: float = rh * k
			if k > 0 and k < n:
				lathe(mb, xf, Vector3(rx, y2, z2 - rd * 0.5), 0.86, [0.02, 0.014, 0.02, 0.015], wood.darkened(0.25), 6)
			top.append(xf * Vector3(rx, y2 + 0.9, z2 - (rd * 0.5 if k > 0 else 0.0)))
		for e in [0, n]:   # baba dikmeler
			var ze: float = rd * e - (rd * 0.5 if e > 0 else 0.0)
			var ye: float = rh * e
			bev(mb, xf, Vector3(rx, ye + 0.5, ze), Vector3(0.09, 1.0, 0.09), 0.015, wood.darkened(0.1))
			bev(mb, xf, Vector3(rx, ye + 1.02, ze), Vector3(0.12, 0.04, 0.12), 0.01, wood.lightened(0.04))
			L().blob(mb, xf * Vector3(rx, ye + 1.08, ze), xf.basis.y, 0.08, [0.03, 0.05, 0.04, 0.01], wood.lightened(0.04), 10)
		L().tube(mb, top, top.map(func(_p): return Vector2(0.04, 0.03)), wood.lightened(0.05), 10, 3, true, true)


# ------------------------------------------------------------------ saksı bitkisi
## Sırlı çömlek (kaide halkası + karın + dudak) + toprak + yaprak demeti: yapraklar uçta sivrilen, ortası geniş yassı tüpler
## (orta damar daha açık), sapları ince; kind "leafy" (geniş yaprak), "fern" (çok ince uzun), "aloe" (kalın sivri)
static func potted(mb: MB, xf: Transform3D, s := 1.0, pot_col := Color(0.62, 0.34, 0.22), kind := "leafy", seed := 3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var ph := 0.4 * s
	var pr := 0.19 * s
	# saksı: kaide halkası -> aşağı daralan gövde -> dışa taşan kalın dudak -> iç kenar (toprağa iner)
	var pc := pot_col
	revolve(mb, xf, [Vector2(0.0, 0.0), Vector2(pr * 0.62, 0.0), Vector2(pr * 0.66, 0.035 * s), Vector2(pr * 0.63, 0.05 * s), Vector2(pr * 0.7, 0.07 * s),
		Vector2(pr * 0.86, ph * 0.5), Vector2(pr * 0.97, ph * 0.86), Vector2(pr * 1.1, ph * 0.89), Vector2(pr * 1.12, ph), Vector2(pr * 0.94, ph + 0.004 * s), Vector2(pr * 0.9, ph * 0.9)],
		[pc.darkened(0.3), pc.darkened(0.3), pc.darkened(0.2), pc.darkened(0.25), pc.darkened(0.1), pc, pc.lightened(0.06), pc.lightened(0.1), pc.lightened(0.12), pc.darkened(0.1), pc.darkened(0.3)], 20)
	revolve(mb, xf, [Vector2(pr * 0.9, ph * 0.9), Vector2(0.0, ph * 0.92)], Color(0.2, 0.14, 0.09), 20)   # toprak
	var base := xf * Vector3(0, ph * 0.92, 0)
	var n: int = {"leafy": 11, "fern": 22, "aloe": 13}.get(kind, 12)
	for i in n:
		var a := TAU * i / n + r.randf_range(-0.2, 0.2)
		var outv := (xf.basis * Vector3(cos(a), 0, sin(a))).normalized()
		var up := xf.basis.y.normalized()
		var Ls := s * r.randf_range(0.75, 1.1)
		var pts: Array
		var rad: Array
		var cols: Array
		match kind:
			"aloe":
				var lean := r.randf_range(0.25, 0.6)
				pts = [base + outv * 0.02 * s, base + outv * lean * 0.2 * Ls + up * 0.25 * Ls, base + outv * lean * 0.5 * Ls + up * 0.5 * Ls, base + outv * lean * 0.85 * Ls + up * 0.62 * Ls]
				rad = [Vector2(0.06, 0.03) * s, Vector2(0.055, 0.026) * s, Vector2(0.03, 0.016) * s, Vector2(0.003, 0.003) * s]
				cols = [Color(0.32, 0.44, 0.3), Color(0.44, 0.58, 0.42), Color(0.5, 0.64, 0.46), Color(0.6, 0.55, 0.38)]
			"fern":
				var dr := r.randf_range(0.4, 0.75)
				pts = [base, base + outv * 0.2 * Ls + up * 0.35 * Ls, base + outv * (0.35 + dr * 0.25) * Ls + up * 0.5 * Ls, base + outv * (0.5 + dr * 0.45) * Ls + up * (0.45 - dr * 0.3) * Ls]
				rad = [Vector2(0.008, 0.006) * s, Vector2(0.05, 0.006) * s, Vector2(0.045, 0.005) * s, Vector2(0.004, 0.003) * s]
				cols = [Color(0.24, 0.38, 0.2), Color(0.3, 0.52, 0.26), Color(0.36, 0.6, 0.3), Color(0.44, 0.66, 0.34)]
			_:
				var tilt := r.randf_range(0.3, 0.8)
				var stem_top := base + outv * 0.12 * Ls * tilt + up * r.randf_range(0.28, 0.5) * Ls
				L().tube(mb, [base, base + up * 0.15 * Ls + outv * 0.03, stem_top], [0.008 * s, 0.008 * s, 0.007 * s], Color(0.3, 0.42, 0.22), 4, 2)
				var ld := (outv * 0.8 + up * (0.4 - tilt * 0.4)).normalized()
				pts = [stem_top, stem_top + ld * 0.12 * Ls, stem_top + ld * 0.24 * Ls + up * -0.02, stem_top + ld * 0.34 * Ls + up * -0.06 * Ls]
				rad = [Vector2(0.02, 0.006) * s, Vector2(0.1, 0.008) * s, Vector2(0.085, 0.007) * s, Vector2(0.005, 0.004) * s]
				cols = [Color(0.26, 0.42, 0.22), Color(0.3, 0.5, 0.26), Color(0.34, 0.56, 0.28), Color(0.4, 0.6, 0.3)]
		var side := outv.cross(up).normalized()
		L().tube(mb, pts, rad, cols, 6, 2, true, true, Callable(), up.cross(side).normalized() if kind == "leafy" else outv)


# ------------------------------------------------------------------ kanepe
## Kanepe: pahlı ahşap kaide çerçevesi + dört kısa tornalı ayak, kabarık oturak minderleri (ayrık, aralarında çizgi), arkada
## yaslanma minderleri, iki yanda rulo kolçak, atılmış iki süs yastığı. w: genişlik
static func sofa(mb: MB, xf: Transform3D, w := 2.0, col := Color(0.3, 0.4, 0.36), wood := Color(0.36, 0.24, 0.15)) -> void:
	var dp := 0.85
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			lathe(mb, xf, Vector3(sx * (w * 0.5 - 0.06), 0.0, sz * (dp * 0.5 - 0.06)), 0.1, [0.03, 0.035, 0.03, 0.022], wood.darkened(0.2), 8)
	bev(mb, xf, Vector3(0, 0.2, 0), Vector3(w, 0.2, dp), 0.04, col.darkened(0.25))                       # kaide (döşeme)
	bev(mb, xf, Vector3(0, 0.105, 0), Vector3(w + 0.02, 0.03, dp + 0.02), 0.01, wood)                     # ahşap kuşak
	var n := maxi(2, roundi(w / 0.7))
	var cw := (w - 0.3) / n
	for k in n:
		var cx := -w * 0.5 + 0.15 + (k + 0.5) * cw
		L().blob(mb, xf * Vector3(cx, 0.37, 0.07), xf.basis.x, cw - 0.02, [Vector2(0.3, 0.06), Vector2(0.36, 0.08), Vector2(0.37, 0.085), Vector2(0.36, 0.08), Vector2(0.3, 0.06)],
			[col.darkened(0.06), col, col.lightened(0.06), col, col.darkened(0.06)], 14)
		L().blob(mb, xf * Vector3(cx, 0.66, -dp * 0.5 + 0.15), xf.basis.x, cw - 0.03, [Vector2(0.1, 0.2), Vector2(0.13, 0.25), Vector2(0.14, 0.26), Vector2(0.13, 0.25), Vector2(0.1, 0.2)],
			[col.darkened(0.1), col.darkened(0.02), col.lightened(0.04), col.darkened(0.02), col.darkened(0.1)], 14)
	bev(mb, xf, Vector3(0, 0.55, -dp * 0.5 + 0.06), Vector3(w, 0.5, 0.12), 0.04, col.darkened(0.18))     # arka gövde
	for sx2 in [-1.0, 1.0]:
		bev(mb, xf, Vector3(sx2 * (w * 0.5 - 0.07), 0.38, 0), Vector3(0.14, 0.36, dp), 0.04, col.darkened(0.15))
		L().blob(mb, xf * Vector3(sx2 * (w * 0.5 - 0.07), 0.57, 0.0), xf.basis.z, dp + 0.02, [0.07, 0.1, 0.105, 0.105, 0.1, 0.07], col.darkened(0.05), 12)   # rulo kolçak
	for k2 in 2:   # süs yastıkları (köşelere yaslı, hafif dönük)
		var sx3 := -1.0 if k2 == 0 else 1.0
		var pxf := xf * Transform3D(Basis(Vector3.UP, sx3 * 0.5) * Basis(Vector3(1, 0, 0), -0.35), Vector3(sx3 * (w * 0.5 - 0.35), 0.62, -0.12))
		L().blob(mb, pxf.origin, pxf.basis.x, 0.38, [Vector2(0.1, 0.03), Vector2(0.17, 0.06), Vector2(0.18, 0.065), Vector2(0.17, 0.06), Vector2(0.1, 0.03)], col.lightened(0.25) if k2 == 0 else Color(0.82, 0.74, 0.5), 10, Callable(), pxf.basis.y)


# ------------------------------------------------------------------ uzun masa
## Uzun masa (toplantı / görev masası): kalın pahlı tabla + pervaz, dört tornalı ayak, ayaklar arası etek tahtaları, alt kuşak.
static func table(mb: MB, xf: Transform3D, w := 3.0, dp := 1.1, H := 0.76, wood := Color(0.42, 0.27, 0.16)) -> void:
	bev(mb, xf, Vector3(0, H - 0.03, 0), Vector3(w, 0.06, dp), 0.02, wood.lightened(0.06))
	bev(mb, xf, Vector3(0, H - 0.07, 0), Vector3(w - 0.05, 0.03, dp - 0.05), 0.008, wood.darkened(0.06))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			lathe(mb, xf, Vector3(sx * (w * 0.5 - 0.1), 0.0, sz * (dp * 0.5 - 0.1)), H - 0.08, [0.035, 0.03, 0.045, 0.028, 0.03, 0.045, 0.04], wood.darkened(0.12), 10)
	for sz2 in [-1.0, 1.0]:
		bev(mb, xf, Vector3(0, H - 0.16, sz2 * (dp * 0.5 - 0.1)), Vector3(w - 0.3, 0.12, 0.03), 0.008, wood)
	for sx2 in [-1.0, 1.0]:
		bev(mb, xf, Vector3(sx2 * (w * 0.5 - 0.1), H - 0.16, 0), Vector3(0.03, 0.12, dp - 0.3), 0.008, wood)
	bev(mb, xf, Vector3(0, 0.12, 0), Vector3(w - 0.3, 0.04, 0.05), 0.01, wood.darkened(0.1))           # alt kuşak


# ------------------------------------------------------------------ dosya dolabı
## Dosya dolabı: pahlı gövde + kaide + tepe pervazı, sıra sıra çekmeceler (gömme yüz, etiket çerçevesi, kulp)
static func cabinet(mb: MB, xf: Transform3D, w := 1.0, h := 1.3, dp := 0.5, wood := Color(0.4, 0.26, 0.16), cols := 2) -> void:
	bev(mb, xf, Vector3(0, h * 0.5, 0), Vector3(w, h, dp), 0.015, wood)
	bev(mb, xf, Vector3(0, 0.04, 0.01), Vector3(w + 0.03, 0.08, dp + 0.02), 0.012, wood.darkened(0.2))
	bev(mb, xf, Vector3(0, h + 0.02, 0.01), Vector3(w + 0.05, 0.04, dp + 0.04), 0.012, wood.lightened(0.05))
	var rows := maxi(2, int((h - 0.15) / 0.28))
	var dh := (h - 0.15) / rows
	var dw := (w - 0.06) / cols
	for r in rows:
		for c in cols:
			var cx := -w * 0.5 + 0.03 + (c + 0.5) * dw
			var cy := 0.1 + (r + 0.5) * dh
			bev(mb, xf, Vector3(cx, cy, dp * 0.5 + 0.005), Vector3(dw - 0.03, dh - 0.03, 0.02), 0.008, _wood(wood.lightened(0.05), r + c))
			bev(mb, xf, Vector3(cx, cy + dh * 0.22, dp * 0.5 + 0.018), Vector3(0.11, 0.045, 0.006), 0.002, Color(0.92, 0.9, 0.82))   # etiket
			L().blob(mb, xf * Vector3(cx, cy - dh * 0.05, dp * 0.5 + 0.03), xf.basis.x, 0.1, [0.008, 0.012, 0.012, 0.008], Color(0.75, 0.6, 0.3), 6)


# ------------------------------------------------------------------ bank
## Arkalıklı ahşap bank: üç oturak çıtası, iki yan ayak çerçevesi (ön-arka ayak + alt bağ), kolçak, arkada iki eğik dikme ve iki
## yaslanma çıtası. Oturak 0.45 m.
static func bench(mb: MB, xf: Transform3D, w := 1.8, wood := Color(0.45, 0.3, 0.18), back := true) -> void:
	for k in 3:
		bev(mb, xf, Vector3(0, 0.45, -0.14 + k * 0.14), Vector3(w, 0.035, 0.12), 0.01, _wood(wood.lightened(0.05), k))
	for sx in [-1.0, 1.0]:
		var x: float = sx * (w * 0.5 - 0.08)
		bev(mb, xf, Vector3(x, 0.215, 0.18), Vector3(0.05, 0.43, 0.05), 0.01, wood.darkened(0.1))
		bev(mb, xf, Vector3(x, 0.215, -0.2), Vector3(0.05, 0.43, 0.05), 0.01, wood.darkened(0.1))
		bev(mb, xf, Vector3(x, 0.41, 0), Vector3(0.05, 0.05, 0.46), 0.01, wood.darkened(0.08))
		bev(mb, xf, Vector3(x, 0.1, 0), Vector3(0.035, 0.035, 0.4), 0.006, wood.darkened(0.15))
		if back:
			var p0 := xf * Vector3(x, 0.43, -0.2)
			var p1 := xf * Vector3(x, 0.95, -0.3)
			var dv := (p1 - p0).normalized()
			mb.add_bevel((p0 + p1) * 0.5, Vector3(0.05, p0.distance_to(p1), 0.05), 0.01, wood.darkened(0.1), Basis(xf.basis.x.normalized(), dv, xf.basis.x.normalized().cross(dv)))
			bev(mb, xf, Vector3(x, 0.66, 0.0), Vector3(0.05, 0.04, 0.4), 0.01, wood.lightened(0.04))   # kolçak
			bev(mb, xf, Vector3(x, 0.55, 0.18), Vector3(0.04, 0.2, 0.04), 0.008, wood.darkened(0.1))
	if back:
		for yy in [0.68, 0.86]:
			var z: float = -0.2 - (yy - 0.43) * 0.19
			var bxf := xf * Transform3D(Basis(Vector3(1, 0, 0), deg_to_rad(-11.0)), Vector3(0, yy, z))
			bev(mb, bxf, Vector3.ZERO, Vector3(w - 0.12, 0.09, 0.025), 0.008, wood.lightened(0.06))


# ------------------------------------------------------------------ duyuru panosu
## Duvar panosu: kalın pahlı çerçeve + mantar zemin + raptiyeli kâğıtlar (değişen boy / açı / renk) + üstte başlık levhası
static func board(mb: MB, xf: Transform3D, w := 2.4, h := 1.4, frame := Color(0.36, 0.23, 0.14), seed := 5) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	bev(mb, xf, Vector3(0, 0, 0.015), Vector3(w, h, 0.03), 0.004, Color(0.62, 0.45, 0.3))   # mantar
	for sx in [-1.0, 1.0]:
		bev(mb, xf, Vector3(sx * (w * 0.5 + 0.03), 0, 0.03), Vector3(0.07, h + 0.13, 0.06), 0.015, frame)
	for sy in [-1.0, 1.0]:
		bev(mb, xf, Vector3(0, sy * (h * 0.5 + 0.03), 0.03), Vector3(w + 0.13, 0.07, 0.06), 0.015, frame)
	var n := int(w * h * 5.0)
	for k in n:
		var pw := r.randf_range(0.18, 0.34)
		var ph := r.randf_range(0.22, 0.38)
		var px := r.randf_range(-w * 0.5 + pw * 0.6, w * 0.5 - pw * 0.6)
		var py := r.randf_range(-h * 0.5 + ph * 0.6, h * 0.5 - ph * 0.6)
		var pc: Color = [Color(0.95, 0.94, 0.88), Color(0.96, 0.9, 0.7), Color(0.9, 0.93, 0.95), Color(0.96, 0.82, 0.8)][r.randi() % 4]
		var pxf := xf * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(r.randf_range(-7.0, 7.0))), Vector3(px, py, 0.034 + k * 0.0006))
		bev(mb, pxf, Vector3.ZERO, Vector3(pw, ph, 0.002), 0.0005, pc)
		for q in 3:   # yazı satırları
			bev(mb, pxf, Vector3(r.randf_range(-0.02, 0.02), ph * 0.25 - q * ph * 0.18, 0.0015), Vector3(pw * r.randf_range(0.5, 0.75), 0.012, 0.001), 0.0002, Color(0.25, 0.22, 0.2))
		L().blob(mb, pxf * Vector3(0, ph * 0.42, 0.006), pxf.basis.z, 0.012, [0.012, 0.014, 0.008], [Color(0.8, 0.15, 0.12), Color(0.15, 0.3, 0.7), Color(0.85, 0.7, 0.15)][k % 3], 6)


# ------------------------------------------------------------------ fenerler
## Yer feneri (andon): kare ayaklı ahşap çerçeve, dört yanda kâğıt panel (ışıklı renk), üstte kapak. Işık çağıranda.
static func andon(mb: MB, glow: MB, xf: Transform3D, h := 1.1, wood := Color(0.3, 0.2, 0.13)) -> void:
	var s := 0.3
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bev(mb, xf, Vector3(sx * s * 0.5, h * 0.5, sz * s * 0.5), Vector3(0.03, h, 0.03), 0.006, wood)
	for yy in [0.18, h - 0.04]:
		bev(mb, xf, Vector3(0, yy, 0), Vector3(s + 0.04, 0.03, s + 0.04), 0.006, wood)
	bev(mb, xf, Vector3(0, h + 0.02, 0), Vector3(s + 0.1, 0.03, s + 0.1), 0.008, wood.lightened(0.05))
	glow.add_bevel(xf * Vector3(0, (h + 0.18) * 0.5, 0), Vector3(s - 0.01, h - 0.24, s - 0.01), 0.004, Color(1.0, 0.86, 0.62), xf.basis.orthonormalized())
	for yy2 in [0.42, 0.66, 0.9]:
		bev(mb, xf, Vector3(0, yy2, 0), Vector3(s + 0.005, 0.012, s + 0.005), 0.002, wood.darkened(0.2))


## Asma kâğıt fener (chōchin): üst ve alt siyah ağız halkası, kaburgalı şişkin kâğıt gövde (ışıklı), kâğıtta kanji yerine kırmızı bant
static func chochin(mb: MB, glow: MB, xf: Transform3D, s := 1.0, col := Color(1.0, 0.85, 0.6), band := Color(0.75, 0.15, 0.12)) -> void:
	var h := 0.6 * s
	var rr := 0.2 * s
	glow.add_xf("sphere", xf * Transform3D(Basis.from_scale(Vector3(rr * 2.0, h, rr * 2.0)), Vector3(0, -h * 0.5, 0)), col, 14)
	for q in 5:   # kaburgalar
		var yq := -h * 0.12 - q * h * 0.19
		var rq := rr * sqrt(maxf(0.05, 1.0 - pow((yq + h * 0.5) / (h * 0.5), 2.0)))
		L().tube(mb, [xf * Vector3(rq, yq, 0), xf * Vector3(0, yq, rq), xf * Vector3(-rq, yq, 0), xf * Vector3(0, yq, -rq), xf * Vector3(rq, yq, 0)], [0.006, 0.006, 0.006, 0.006, 0.006], col.darkened(0.25), 5, 4, false, false)
	revolve(mb, xf, [Vector2(rr * 0.55, -0.04 * s), Vector2(rr * 0.6, 0.0), Vector2(rr * 0.6, 0.04 * s), Vector2(rr * 0.5, 0.05 * s)], Color(0.1, 0.1, 0.1), 14)
	revolve(mb, xf, [Vector2(rr * 0.5, -h - 0.05 * s), Vector2(rr * 0.6, -h - 0.04 * s), Vector2(rr * 0.6, -h + 0.02 * s), Vector2(rr * 0.55, -h + 0.04 * s)], Color(0.1, 0.1, 0.1), 14)
	revolve(mb, xf, [Vector2(rr * 1.005, -h * 0.62), Vector2(rr * 1.005, -h * 0.4)], band, 14)


# ------------------------------------------------------------------ kilim
## Kilim: ince zemin halısı, kenar bordürü + iç bordür + orta madalyon (iki renk), uçlarda püskül sırası. w (x) × l (z)
static func rug(mb: MB, xf: Transform3D, w := 2.4, l := 3.4, base := Color(0.55, 0.16, 0.13), trim := Color(0.86, 0.74, 0.5)) -> void:
	bev(mb, xf, Vector3(0, 0.006, 0), Vector3(w, 0.012, l), 0.004, trim.darkened(0.25))
	bev(mb, xf, Vector3(0, 0.009, 0), Vector3(w - 0.16, 0.012, l - 0.16), 0.003, base)
	bev(mb, xf, Vector3(0, 0.011, 0), Vector3(w - 0.42, 0.012, l - 0.42), 0.003, trim)
	bev(mb, xf, Vector3(0, 0.013, 0), Vector3(w - 0.52, 0.012, l - 0.52), 0.003, base.darkened(0.12))
	var m := minf(w, l) * 0.34
	mb.add_bevel(xf * Vector3(0, 0.016, 0), Vector3(m, 0.012, m), 0.003, trim, xf.basis.orthonormalized() * Basis(Vector3.UP, PI * 0.25))
	mb.add_bevel(xf * Vector3(0, 0.019, 0), Vector3(m * 0.6, 0.012, m * 0.6), 0.003, base.lightened(0.15), xf.basis.orthonormalized() * Basis(Vector3.UP, PI * 0.25))
	for e in [-1.0, 1.0]:
		var n := int(w / 0.06)
		for k in n:
			bev(mb, xf, Vector3(-w * 0.5 + (k + 0.5) * w / n, 0.004, e * (l * 0.5 + 0.04)), Vector3(0.018, 0.006, 0.08), 0.001, trim.lightened(0.1))


# ------------------------------------------------------------------ asma parşömen (kakejiku)
## Duvara asılı parşömen: üst çubuk + ip, kumaş kenar (hyōgu), açık zemin üzerinde mürekkep yazısı (Label3D), alt ağırlık çubuğu
## uçları topuzlu. Yerel: arka yüz z=0 (duvar), ön +z. text boşsa mürekkep fırça lekeleri (manzara).
static func kakejiku(mb: MB, xf: Transform3D, h := 1.6, w := 0.55, cloth := Color(0.3, 0.36, 0.3), text := "", parent: Node3D = null) -> void:
	bev(mb, xf, Vector3(0, 0, 0.012), Vector3(w, h, 0.01), 0.002, cloth)
	bev(mb, xf, Vector3(0, -h * 0.03, 0.018), Vector3(w * 0.78, h * 0.68, 0.006), 0.001, Color(0.93, 0.9, 0.8))
	for e in [h * 0.5 + 0.01, -h * 0.5 - 0.015]:
		L().blob(mb, xf * Vector3(0, e, 0.02), xf.basis.x, w + 0.08, [0.012, 0.015, 0.015, 0.015, 0.012], Color(0.25, 0.16, 0.1), 8)
	for sx in [-1.0, 1.0]:
		L().blob(mb, xf * Vector3(sx * (w * 0.5 + 0.05), -h * 0.5 - 0.015, 0.02), xf.basis.x, 0.03, [0.018, 0.022, 0.018], Color(0.75, 0.62, 0.42), 8)
	L().tube(mb, [xf * Vector3(-w * 0.3, h * 0.5 + 0.01, 0.02), xf * Vector3(0, h * 0.5 + 0.16, 0.01), xf * Vector3(w * 0.3, h * 0.5 + 0.01, 0.02)], [0.004, 0.004, 0.004], Color(0.5, 0.4, 0.3), 4, 3)
	if text != "" and parent != null:
		var lb := Label3D.new()
		lb.text = "\n".join(Array(text.split("")))
		lb.font = LazyFx.g("KageAttire")._font()
		lb.font_size = 64
		lb.pixel_size = (h * 0.6 / maxf(1.0, text.length())) / 64.0 * 0.9
		lb.modulate = Color(0.08, 0.07, 0.06)
		lb.shaded = true
		lb.double_sided = false
		parent.add_child(lb)
		lb.global_transform = Transform3D(xf.basis.orthonormalized(), xf * Vector3(0, -h * 0.03, 0.024))
	else:
		var r := RandomNumberGenerator.new()
		r.seed = int(h * 1000.0 + w * 77.0)
		for k in 6:   # sumi-e dağ / ağaç fırça lekeleri
			var px := r.randf_range(-w * 0.28, w * 0.28)
			var py := r.randf_range(-h * 0.3, h * 0.2)
			L().blob(mb, xf * Vector3(px, py, 0.023), xf.basis.y, r.randf_range(0.06, 0.2), [0.004, r.randf_range(0.03, 0.07), 0.004], Color(0.15, 0.16, 0.15).lightened(r.randf_range(0.0, 0.3)), 6, Callable(), xf.basis.z)


# ------------------------------------------------------------------ sütun
## Yuvarlak ahşap sütun: taş kaide (iki kademe), tornalı alt bilezik, hafif şişkin gövde, üstte bilezik + kare başlık (kiriş yatağı)
static func column(mb: MB, xf: Transform3D, h := 4.4, r := 0.22, wood := Color(0.5, 0.18, 0.13), stone := Color(0.62, 0.6, 0.56)) -> void:
	bev(mb, xf, Vector3(0, 0.08, 0), Vector3(r * 3.2, 0.16, r * 3.2), 0.03, stone.darkened(0.1))
	revolve(mb, xf, [Vector2(r * 1.4, 0.16), Vector2(r * 1.4, 0.24), Vector2(r * 1.15, 0.3)], stone, 18)
	revolve(mb, xf, [Vector2(r * 1.15, 0.3), Vector2(r * 1.18, 0.36), Vector2(r * 1.05, 0.42), Vector2(r * 1.02, h * 0.4), Vector2(r * 1.0, h - 0.4), Vector2(r * 1.12, h - 0.34), Vector2(r * 1.12, h - 0.28), Vector2(r * 1.0, h - 0.22)],
		[wood.darkened(0.2), wood.darkened(0.1), wood, wood.lightened(0.04), wood, wood.darkened(0.15), wood.darkened(0.15), wood], 18)
	bev(mb, xf, Vector3(0, h - 0.11, 0), Vector3(r * 2.8, 0.22, r * 2.8), 0.03, wood.darkened(0.08))


# ------------------------------------------------------------------ alçak masa + minder
## Alçak masa (chabudai / zashiki): kalın tabla, dört kısa pahlı ayak, ayak arası etek; zabuton: kare kabarık minder (köşeleri
## dikişli). seats: masanın etrafındaki minder sayısı (iki uzun kenara dağıtılır)
static func low_table(mb: MB, xf: Transform3D, w := 1.8, dp := 0.9, wood := Color(0.36, 0.22, 0.13), cush := Color(0.55, 0.2, 0.16), seats := 4) -> Array:
	var H := 0.34
	bev(mb, xf, Vector3(0, H - 0.025, 0), Vector3(w, 0.05, dp), 0.015, wood.lightened(0.06))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			bev(mb, xf, Vector3(sx * (w * 0.5 - 0.08), (H - 0.05) * 0.5, sz * (dp * 0.5 - 0.08)), Vector3(0.07, H - 0.05, 0.07), 0.01, wood)
		bev(mb, xf, Vector3(sx * (w * 0.5 - 0.08), H - 0.08, 0), Vector3(0.04, 0.05, dp - 0.2), 0.008, wood.darkened(0.1))
	var spots := []
	if seats <= 0:
		return spots   # minder istenmedi (eskiden 0'da da iki minder çıkıyordu: kapı önünde yassı disk)
	var per := maxi(1, seats / 2)
	for e in [-1.0, 1.0]:
		for k in per:
			var cx := -w * 0.5 + (k + 0.5) * w / per
			var cz: float = e * (dp * 0.5 + 0.38)
			zabuton(mb, xf * Transform3D(Basis.IDENTITY, Vector3(cx, 0, cz)), cush)
			spots.append(Vector3(cx, 0, cz))
	return spots


static func zabuton(mb: MB, xf: Transform3D, cush := Color(0.55, 0.2, 0.16)) -> void:
	# kare yer minderi: kalın, kenarları yuvarlak, ortası kabarık; ortada dikiş düğmesi, dört köşede püskül
	bev(mb, xf, Vector3(0, 0.055, 0), Vector3(0.56, 0.1, 0.56), 0.045, cush)
	L().blob(mb, xf * Vector3(0, 0.1, 0), xf.basis.y, 0.03, [Vector2(0.22, 0.22), Vector2(0.2, 0.2)], cush.lightened(0.05), 12)
	L().blob(mb, xf * Vector3(0, 0.118, 0), xf.basis.y, 0.014, [0.022, 0.024, 0.02], cush.darkened(0.35), 6)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			L().blob(mb, xf * Vector3(sx * 0.275, 0.06, sz * 0.275), xf.basis.y, 0.04, [0.012, 0.016, 0.01], cush.darkened(0.3), 5)


# ================================================================== SUNA (çöl kerpici) eşyaları
## Sivri / yuvarlak kemer (iki ayak + kavisli üst): w açıklık, h ayak boyu (kemer başlangıcı), t kalınlık, d derinlik. pointed: sivri
## (Suna kapıları). Yerel: açıklık x boyunca, z = duvar kalınlığı, taban y=0.
static func arch(mb: MB, xf: Transform3D, w := 2.4, h := 2.2, t := 0.45, d := 0.5, col := Color(0.84, 0.72, 0.54), pointed := true) -> void:
	for sx in [-1.0, 1.0]:
		bev(mb, xf, Vector3(sx * (w * 0.5 + t * 0.5), h * 0.5, 0), Vector3(t, h, d), 0.04, col)
		bev(mb, xf, Vector3(sx * (w * 0.5 + t * 0.5), 0.1, 0), Vector3(t + 0.12, 0.2, d + 0.08), 0.03, col.darkened(0.12))   # ayak kaidesi
		bev(mb, xf, Vector3(sx * (w * 0.5 + t * 0.5), h - 0.06, 0), Vector3(t + 0.1, 0.12, d + 0.06), 0.03, col.darkened(0.08))   # başlık
	var seg := 12
	var rr := w * 0.5 + t * 0.5
	for k in seg:
		var a0 := PI * float(k) / seg
		var a1 := PI * float(k + 1) / seg
		var am := (a0 + a1) * 0.5
		var lift := (sin(am) * 0.35 * w) if pointed else 0.0   # sivri kemer: tepeye doğru uzar
		var p := Vector3(cos(am) * rr, h + sin(am) * rr * (0.75 if pointed else 1.0) + lift * sin(am), 0)
		var ln := rr * (a1 - a0) * 1.25 + 0.04
		var tang := Vector3(-sin(am), cos(am) * (0.75 if pointed else 1.0) + (0.35 * w / rr * cos(am) if pointed else 0.0), 0).normalized()
		var bas := Basis(tang, Vector3(0, 0, 1).cross(tang).normalized() * -1.0, Vector3(0, 0, 1))
		mb.add_bevel(xf * p, Vector3(ln, t, d), 0.02, col.lightened(0.03 * (k % 2)), xf.basis.orthonormalized() * bas)


## Toprak küp (testi): geniş karın, dar boyun, dudak; isteğe bağlı iki kulp. s ölçek
static func jar(mb: MB, xf: Transform3D, s := 1.0, col := Color(0.66, 0.42, 0.28), handles := true) -> void:
	revolve(mb, xf, [Vector2(0.0, 0.0), Vector2(0.14 * s, 0.0), Vector2(0.2 * s, 0.06 * s), Vector2(0.27 * s, 0.25 * s), Vector2(0.28 * s, 0.36 * s),
		Vector2(0.22 * s, 0.52 * s), Vector2(0.12 * s, 0.62 * s), Vector2(0.1 * s, 0.7 * s), Vector2(0.14 * s, 0.74 * s), Vector2(0.13 * s, 0.76 * s), Vector2(0.09 * s, 0.72 * s)],
		[col.darkened(0.3), col.darkened(0.2), col.darkened(0.05), col, col.lightened(0.06), col, col.darkened(0.05), col.darkened(0.1), col.lightened(0.05), col.darkened(0.1), col.darkened(0.4)], 16)
	bev(mb, xf, Vector3(0, 0.3 * s, 0.275 * s), Vector3(0.18 * s, 0.03 * s, 0.01), 0.002, col.darkened(0.25))   # boya bandı
	if handles:
		for sx in [-1.0, 1.0]:
			L().tube(mb, [xf * Vector3(sx * 0.12 * s, 0.6 * s, 0), xf * Vector3(sx * 0.24 * s, 0.6 * s, 0), xf * Vector3(sx * 0.25 * s, 0.45 * s, 0)], [0.018 * s, 0.02 * s, 0.018 * s], col.darkened(0.08), 6, 3)


## Kaktüs (saksıda): ana gövde + 1-3 kol, dikey oluklar (koyu şerit), tepede çiçek; s ölçek
static func cactus(mb: MB, xf: Transform3D, s := 1.0, seed := 4, pot := Color(0.7, 0.45, 0.3)) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	revolve(mb, xf, [Vector2(0.0, 0.0), Vector2(0.16 * s, 0.0), Vector2(0.2 * s, 0.26 * s), Vector2(0.22 * s, 0.28 * s), Vector2(0.17 * s, 0.26 * s), Vector2(0.0, 0.25 * s)],
		[pot.darkened(0.3), pot.darkened(0.2), pot, pot.lightened(0.1), pot.darkened(0.2), Color(0.3, 0.22, 0.14)], 14)
	var g := Color(0.34, 0.52, 0.3)
	var hgt := r.randf_range(0.7, 1.0) * s
	lathe(mb, xf, Vector3(0, 0.24 * s, 0), hgt, [0.08 * s, 0.1 * s, 0.1 * s, 0.1 * s, 0.09 * s, 0.05 * s], [g.darkened(0.1), g, g.lightened(0.05), g, g, g.lightened(0.1)], 10)
	var arms := r.randi_range(1, 3)
	for k in arms:
		var a := TAU * k / arms + r.randf_range(-0.4, 0.4)
		var dv := Vector3(cos(a), 0, sin(a))
		var y0 := 0.24 * s + hgt * r.randf_range(0.35, 0.6)
		var p0 := xf * (Vector3(0, y0, 0) + dv * 0.08 * s)
		var p1 := xf * (Vector3(0, y0, 0) + dv * 0.22 * s)
		var p2 := xf * (Vector3(0, y0 + hgt * 0.35, 0) + dv * 0.24 * s)
		L().tube(mb, [p0, p1, p2], [0.055 * s, 0.06 * s, 0.045 * s], g.darkened(0.05), 8, 3)
	L().blob(mb, xf * Vector3(0, 0.24 * s + hgt + 0.02 * s, 0), xf.basis.y, 0.06 * s, [0.03 * s, 0.05 * s, 0.02 * s], Color(0.95, 0.5, 0.6), 8)


## İçten görünen kubbe (çöl salonu tavanı): yarıçap R, taban yüksekliği y0, tepe h; tepede açıklık (ışık kuyusu) yarıçapı hole
static func dome_in(mb: MB, xf: Transform3D, R: float, h: float, col: Color, hole := 0.0, rings := 10) -> void:
	var prof := []
	var cols := []
	for i in rings + 1:
		var a := PI * 0.5 * float(rings - i) / rings   # tepeden tabana: iç yüze bakan sarım
		var rr := R * cos(a)
		if rr < hole:
			rr = hole
		prof.append(Vector2(rr, h * sin(a)))
		cols.append(col.darkened(0.12 * float(rings - i) / rings))
	revolve(mb, xf, prof, cols, 40)


## Asılı çöl halısı (duvar): geometrik bordürlü dikdörtgen, alt kenarda püskül; yerel: duvar z=0, ön +z
static func wall_rug(mb: MB, xf: Transform3D, w := 1.4, h := 2.0, base := Color(0.6, 0.2, 0.14), trim := Color(0.9, 0.75, 0.45)) -> void:
	bev(mb, xf, Vector3(0, 0, 0.01), Vector3(w, h, 0.012), 0.003, trim.darkened(0.2))
	bev(mb, xf, Vector3(0, 0, 0.016), Vector3(w - 0.12, h - 0.12, 0.01), 0.002, base)
	for k in 4:   # elmas desen sırası
		var y := -h * 0.3 + k * h * 0.2
		mb.add_bevel(xf * Vector3(0, y, 0.022), Vector3(w * 0.28, w * 0.28, 0.008), 0.002, trim if k % 2 == 0 else base.lightened(0.25), xf.basis.orthonormalized() * Basis(Vector3(0, 0, 1), PI * 0.25))
	bev(mb, xf, Vector3(0, h * 0.5 - 0.02, 0.03), Vector3(w + 0.1, 0.04, 0.04), 0.008, Color(0.35, 0.24, 0.15))   # asma çıtası
	var n := int(w / 0.07)
	for k in n:
		bev(mb, xf, Vector3(-w * 0.5 + (k + 0.5) * w / n, -h * 0.5 - 0.06, 0.016), Vector3(0.02, 0.12, 0.006), 0.001, trim)


## Kukla (Suna kukla birliği): askıda sallanan eklemli ahşap gövde — kafa, gövde, kollar, bacaklar ayrık parçalar; ipler yukarı
## Parşömen rulosu: kâğıt gövde (dış kapak kumaş renkli), uçta iç sarımın kâğıt halkası, iki uçta dışa taşan ahşap / lake çubuk başı
## (jiku), ortada bağ ipi. c: merkez, ax: rulo ekseni (dünya), ln: boy, rd: yarıçap.
static func scroll(mb: MB, c: Vector3, ax: Vector3, ln: float, rd: float, cover: Color, knob := Color(0.25, 0.14, 0.08), tie := Color(0.75, 0.2, 0.15)) -> void:
	var a := ax.normalized()
	L().tube(mb, [c - a * ln * 0.5, c + a * ln * 0.5], [rd, rd], cover, 10, 1)
	for e in [-1.0, 1.0]:
		L().blob(mb, c + a * e * (ln * 0.5 + 0.002), a, 0.006, [rd * 0.96, rd * 0.96], Color(0.93, 0.89, 0.78), 10)   # kâğıt sarımı
		L().tube(mb, [c + a * e * (ln * 0.5 - 0.01), c + a * e * (ln * 0.5 + rd * 0.75)], [rd * 0.32, rd * 0.32], knob, 8, 1)
		L().blob(mb, c + a * e * (ln * 0.5 + rd * 0.8), a, rd * 0.3, [rd * 0.42, rd * 0.45, rd * 0.36], knob, 8)        # çubuk başı
	L().blob(mb, c, a, rd * 0.5, [rd * 1.07, rd * 1.07], tie, 10)   # bağ ipi


## Savaş kuklası (ref refs/kukla/Karasu.png + Kuroari.png ortak dili; kanon kukla kopyası değil): ahşap uzuvlar segment segment,
## her segmentin uçlarında koyu halka oluk, bilye eklemler; oyma parmaklı yumruk eller; maske yüz (dik bakan yuvarlak gözler, kaş
## çizgisi, menteşeli alt çene + diş sırası); seed'e göre saç (sivri tutamlar) / boynuz / dazlak alın bandı; koyu gri yırtık pelerin
## (kenarı sarkık yırtık şeritler). Askıda: başın ve bileklerin chakra ipleri tavana. Yerel: ayak tabanı y=0, ön +z.
static func puppet(mb: MB, xf: Transform3D, s := 1.0, wood := Color(0.62, 0.48, 0.32), cloth := Color(0.2, 0.22, 0.3), seed := 7) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var groove := wood.darkened(0.45)
	var P := func(v: Vector3) -> Vector3:
		return xf * (v * s)
	# segmentli uzuv: her parça silindir + iki ucunda oluk halkası; bilye eklem
	var limb := func(a: Vector3, b: Vector3, ra: float, rb: float) -> void:
		L().tube(mb, [P.call(a), P.call(b)], [ra * s, rb * s], wood, 8, 2)
		var dv: Vector3 = (b - a)
		for t in [0.1, 0.9]:
			var c: Vector3 = a + dv * t
			L().blob(mb, P.call(c), xf.basis * dv.normalized(), 0.018 * s, [ra * s * 1.06, ra * s * 1.08, ra * s * 1.06], groove, 8)
		L().blob(mb, P.call(a), xf.basis.y, ra * 2.2 * s, [ra * 0.7 * s, ra * 1.15 * s, ra * 0.7 * s], wood.darkened(0.15), 8)
	# oyma yumruk: avuç + 4 kıvrık parmak (iki boğum) + başparmak
	var fist := func(w: Vector3, dirv: Vector3, side: float) -> void:
		var f := dirv.normalized()
		var sd := Vector3(side, 0, 0)
		var pc: Vector3 = w + f * 0.07
		L().blob(mb, P.call(pc), xf.basis * f, 0.11 * s, [Vector2(0.035, 0.03) * s, Vector2(0.05, 0.035) * s, Vector2(0.045, 0.03) * s], wood, 8)
		for k in 4:
			var o: Vector3 = pc + f * 0.05 + sd * (-0.03 + k * 0.02) * side
			L().tube(mb, [P.call(o), P.call(o + f * 0.03 + Vector3(0, 0, 0.02)), P.call(o + Vector3(0, -0.02, 0.035))], [0.011 * s, 0.01 * s, 0.009 * s], wood.lightened(0.04), 5, 1)
		L().tube(mb, [P.call(pc - sd * 0.04 * side), P.call(pc - sd * 0.05 * side + f * 0.04 + Vector3(0, 0, 0.02))], [0.012 * s, 0.01 * s], wood, 5, 1)
	# gövde: ahşap fıçı göğüs (pelerin altında) + pelerin
	L().blob(mb, P.call(Vector3(0, 1.15, 0)), xf.basis.y, 0.55 * s, [Vector2(0.12, 0.09) * s, Vector2(0.17, 0.12) * s, Vector2(0.16, 0.11) * s, Vector2(0.12, 0.09) * s], wood, 10)
	var shred := cloth.darkened(0.15)
	L().blob(mb, P.call(Vector3(0, 1.08, 0)), xf.basis.y, 0.7 * s, [Vector2(0.15, 0.12) * s, Vector2(0.24, 0.17) * s, Vector2(0.27, 0.2) * s, Vector2(0.28, 0.21) * s], [cloth, cloth.darkened(0.06), cloth, cloth.darkened(0.08)], 14)
	for k in 14:   # yırtık etek şeritleri (düzensiz boy, hafif kıvrık)
		var a := TAU * k / 14.0 + r.randf_range(-0.1, 0.1)
		var ln := r.randf_range(0.12, 0.34)
		var rp := Vector3(cos(a) * 0.27, 0.74, sin(a) * 0.2)
		bev(mb, Transform3D(xf.basis * Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, r.randf_range(-0.15, 0.15)), P.call(rp - Vector3(0, ln * 0.5, 0))), Vector3.ZERO, Vector3(r.randf_range(0.05, 0.1), ln, 0.012) * s, 0.003, shred)
	L().blob(mb, P.call(Vector3(0, 1.44, 0)), xf.basis.y, 0.1 * s, [Vector2(0.16, 0.13) * s, Vector2(0.12, 0.1) * s], cloth.darkened(0.1), 12)   # yaka
	# boyun + kafa (maske yüz)
	limb.call(Vector3(0, 1.45, 0), Vector3(0, 1.56, 0.01), 0.035, 0.035)
	var hc := Vector3(0, 1.7, 0.01)
	L().blob(mb, P.call(hc), xf.basis.y, 0.27 * s, [Vector2(0.08, 0.08) * s, Vector2(0.11, 0.115) * s, Vector2(0.105, 0.11) * s, Vector2(0.08, 0.085) * s], wood.lightened(0.06), 12)
	for sx in [-1.0, 1.0]:   # dik bakan yuvarlak gözler + kaş oluğu
		L().blob(mb, P.call(hc + Vector3(sx * 0.045, 0.03, 0.1)), xf.basis.z, 0.025 * s, [0.03 * s, 0.03 * s], Color(0.95, 0.93, 0.88), 10)
		L().blob(mb, P.call(hc + Vector3(sx * 0.045, 0.03, 0.115)), xf.basis.z, 0.012 * s, [0.012 * s, 0.012 * s], Color(0.08, 0.06, 0.05), 8)
		bev(mb, xf, (hc + Vector3(sx * 0.045, 0.075, 0.1)) * s, Vector3(0.06, 0.012, 0.02) * s, 0.003, groove)
	# alt çene (menteşe oluğu + diş sırası)
	bev(mb, xf, (hc + Vector3(0, -0.075, 0.07)) * s, Vector3(0.13, 0.05, 0.08) * s, 0.01, wood.darkened(0.05))
	bev(mb, xf, (hc + Vector3(0, -0.05, 0.106)) * s, Vector3(0.1, 0.008, 0.01) * s, 0.002, groove)
	for k in 6:
		bev(mb, xf, (hc + Vector3(-0.04 + k * 0.016, -0.04, 0.108)) * s, Vector3(0.012, 0.016, 0.008) * s, 0.002, Color(0.92, 0.9, 0.84))
	match seed % 3:
		0:   # sivri saç tutamları
			for k in 16:
				var a2 := r.randf_range(-PI, PI)
				var el := r.randf_range(-0.2, 1.2)
				var dv2 := Vector3(cos(a2) * cos(el), sin(el), sin(a2) * cos(el) * 0.8 - 0.25).normalized()
				L().tube(mb, [P.call(hc + dv2 * 0.08), P.call(hc + dv2 * r.randf_range(0.2, 0.3))], [0.035 * s, 0.002 * s], Color(0.28, 0.2, 0.14), 5, 1)
		1:   # kıvrık kızıl boynuzlar
			for sx in [-1.0, 1.0]:
				L().tube(mb, [P.call(hc + Vector3(sx * 0.07, 0.08, 0)), P.call(hc + Vector3(sx * 0.14, 0.22, -0.02)), P.call(hc + Vector3(sx * 0.12, 0.36, 0.04))], [0.028 * s, 0.018 * s, 0.003 * s], Color(0.6, 0.16, 0.12), 6, 2)
		2:   # dazlak + bez alın bandı
			L().blob(mb, P.call(hc + Vector3(0, 0.05, 0)), xf.basis.y, 0.04 * s, [Vector2(0.112, 0.118) * s, Vector2(0.112, 0.118) * s], cloth.lightened(0.15), 12)
	# kollar ve bacaklar (segmentli), hafif sarkık askı duruşu
	for sx in [-1.0, 1.0]:
		var sh := Vector3(sx * 0.2, 1.38, 0)
		var el2 := sh + Vector3(sx * 0.05, -0.3, r.randf_range(-0.02, 0.08))
		var wr := el2 + Vector3(sx * 0.02, -0.28, 0.06)
		limb.call(sh, el2, 0.042, 0.038)
		limb.call(el2, wr, 0.038, 0.032)
		fist.call(wr, Vector3(0, -1, 0.25), sx)
		var hp := Vector3(sx * 0.1, 0.82, 0)
		var kn := hp + Vector3(sx * 0.01, -0.4, r.randf_range(0.0, 0.07))
		var an := kn + Vector3(0, -0.38, -0.03)
		limb.call(hp, kn, 0.05, 0.045)
		limb.call(kn, an, 0.045, 0.036)
		bev(mb, xf, (an + Vector3(0, -0.03, 0.06)) * s, Vector3(0.08, 0.05, 0.16) * s, 0.015, wood)
		bev(mb, xf, (an + Vector3(0, -0.035, 0.145)) * s, Vector3(0.08, 0.03, 0.01) * s, 0.002, groove)
		# chakra ipi (bilekten tavana)
		L().tube(mb, [P.call(wr), P.call(wr + Vector3(0, 1.6, 0))], [0.002, 0.002], Color(0.75, 0.85, 0.95), 3, 1)
	L().tube(mb, [P.call(hc + Vector3(0, 0.12, 0)), P.call(hc + Vector3(0, 0.95, 0))], [0.002, 0.002], Color(0.75, 0.85, 0.95), 3, 1)


# ================================================================== KIRI eşyaları
## Yedi Kılıç Ustası'nın kılıçları (duvar levhası üstünde, dik): her biri kendi biçimi. kind 0..6:
## 0 Kubikiribōchō (geniş satır + yuvarlak delik + yarım ay oyuk), 1 Samehada (sargılı pullu gövde), 2 Hiramekarei (ikiz kabzalı geniş
## kılıç, sargılı), 3 Kabutowari (balta + çekiç zincirle), 4 Shibuki (parşömen tomarlı kılıç), 5 Nuibari (uzun iğne + tel), 6 Kiba (ikiz
## şimşek kılıcı). Yerel: levha z=0, ön +z, kılıç y ekseninde dik.
static func kiri_sword(mb: MB, xf: Transform3D, kind: int) -> void:
	var steel := Color(0.72, 0.75, 0.8)
	var dark := Color(0.18, 0.17, 0.2)
	var wrap := Color(0.85, 0.82, 0.74)
	match kind:
		0:
			bev(mb, xf, Vector3(0, 0.15, 0.06), Vector3(0.62, 1.5, 0.03), 0.01, steel)
			L().blob(mb, xf * Vector3(0.1, 0.72, 0.08), xf.basis.z, 0.04, [0.12, 0.12, 0.12], dark, 14)   # baş deliği
			L().blob(mb, xf * Vector3(-0.31, 0.1, 0.08), xf.basis.z, 0.04, [0.16, 0.16, 0.16], dark, 14)  # yarım ay oyuk (kenarda)
			L().tube(mb, [xf * Vector3(0, -0.6, 0.06), xf * Vector3(0, -1.05, 0.06)], [0.035, 0.035], dark, 6, 2)
		1:
			L().tube(mb, [xf * Vector3(0, -0.95, 0.1), xf * Vector3(0, -0.6, 0.1), xf * Vector3(0, 0.3, 0.1), xf * Vector3(0, 0.85, 0.1)], [0.03, 0.05, 0.16, 0.14], wrap, 8, 3)
			for k in 9:
				var y := -0.45 + k * 0.15
				L().blob(mb, xf * Vector3(0, y, 0.24), xf.basis.z, 0.04, [0.05, 0.06, 0.02], Color(0.35, 0.45, 0.55), 6)   # pul uçları
		2:
			bev(mb, xf, Vector3(0, 0.2, 0.06), Vector3(0.42, 1.3, 0.03), 0.01, steel)
			for sx in [-1.0, 1.0]:
				L().tube(mb, [xf * Vector3(sx * 0.07, -0.5, 0.06), xf * Vector3(sx * 0.07, -0.95, 0.06)], [0.03, 0.03], dark, 6, 2)
			for k in 6:
				bev(mb, xf, Vector3(0, -0.1 + k * 0.18, 0.08), Vector3(0.44, 0.06, 0.01), 0.002, wrap)
		3:
			bev(mb, xf, Vector3(-0.18, 0.35, 0.06), Vector3(0.4, 0.55, 0.04), 0.01, steel)   # balta
			L().tube(mb, [xf * Vector3(-0.18, 0.0, 0.06), xf * Vector3(-0.18, -0.8, 0.06)], [0.04, 0.035], dark, 6, 2)
			L().blob(mb, xf * Vector3(0.28, 0.1, 0.08), xf.basis.x, 0.38, [0.12, 0.15, 0.15, 0.12], Color(0.3, 0.3, 0.32), 10)   # çekiç
			var pts := []
			for k in 8:
				pts.append(xf * Vector3(-0.18 + 0.46 * k / 7.0, -0.8 + 0.1 * sin(PI * k / 7.0) - 0.2 * sin(PI * k / 7.0), 0.07))
			L().tube(mb, pts, pts.map(func(_p): return 0.012), Color(0.55, 0.55, 0.58), 4, 2)
		4:
			bev(mb, xf, Vector3(0, 0.25, 0.06), Vector3(0.18, 1.2, 0.03), 0.01, steel)
			L().blob(mb, xf * Vector3(0, -0.45, 0.1), xf.basis.x, 0.36, [0.1, 0.12, 0.12, 0.1], Color(0.88, 0.8, 0.6), 10)   # patlayıcı tomar
			L().tube(mb, [xf * Vector3(0, -0.5, 0.06), xf * Vector3(0, -0.95, 0.06)], [0.03, 0.03], dark, 6, 2)
		5:
			L().tube(mb, [xf * Vector3(0, -0.9, 0.06), xf * Vector3(0, 0.95, 0.06)], [0.03, 0.006], steel, 6, 3)
			L().blob(mb, xf * Vector3(0, 0.88, 0.07), xf.basis.z, 0.02, [0.012, 0.016, 0.012], dark, 6)   # iğne gözü
			var wp := []
			for k in 10:
				wp.append(xf * Vector3(0.12 * sin(k * 0.9), 0.85 - k * 0.2, 0.06))
			L().tube(mb, wp, wp.map(func(_p): return 0.004), Color(0.8, 0.8, 0.85), 3, 2)
		6:
			for sx in [-1.0, 1.0]:
				var b0 := xf * Transform3D(Basis(Vector3(0, 0, 1), sx * 0.12), Vector3(sx * 0.16, 0, 0))
				bev(mb, b0, Vector3(0, 0.25, 0.06), Vector3(0.12, 1.15, 0.03), 0.01, Color(0.7, 0.76, 0.86))
				L().blob(mb, b0 * Vector3(0, 0.83, 0.06), b0.basis.y, 0.12, [0.05, 0.03, 0.0], Color(0.7, 0.76, 0.86), 6)
				L().tube(mb, [b0 * Vector3(0, -0.36, 0.06), b0 * Vector3(0, -0.8, 0.06)], [0.03, 0.03], Color(0.2, 0.25, 0.4), 6, 2)


## Nilüfer yaprağı + çiçek (havuz yüzeyi)
static func lily(mb: MB, xf: Transform3D, s := 1.0, flower := true) -> void:
	revolve(mb, xf, [Vector2(0.0, 0.012), Vector2(0.3 * s, 0.0), Vector2(0.32 * s, 0.01)], Color(0.24, 0.42, 0.22), 14)
	if flower:
		for k in 6:
			var a := TAU * k / 6.0
			L().blob(mb, xf * Vector3(cos(a) * 0.05 * s, 0.05 * s, sin(a) * 0.05 * s), (xf.basis * Vector3(cos(a), 1.2, sin(a))).normalized(), 0.12 * s, [0.01, 0.04 * s, 0.01], Color(0.95, 0.82, 0.88), 6)
		L().blob(mb, xf * Vector3(0, 0.07 * s, 0), xf.basis.y, 0.04 * s, [0.02 * s, 0.03 * s, 0.01], Color(0.98, 0.85, 0.3), 6)


## Av ninjası (Oinin) maskesi: oval yüz + göz yarıkları + Kiri işareti bandı; duvar askısı için
static func oinin_mask(mb: MB, xf: Transform3D, s := 1.0, tint := Color(0.95, 0.95, 0.93)) -> void:
	L().blob(mb, xf * Vector3(0, 0, 0.03 * s), xf.basis.y, 0.32 * s, [0.06 * s, 0.11 * s, 0.12 * s, 0.11 * s, 0.07 * s], tint, 12, Callable(), xf.basis.z)
	for sx in [-1.0, 1.0]:
		bev(mb, xf, Vector3(sx * 0.045 * s, 0.04 * s, 0.12 * s), Vector3(0.05 * s, 0.015 * s, 0.01), 0.002, Color(0.08, 0.08, 0.1))
	for k in 4:
		bev(mb, xf, Vector3(-0.06 * s + k * 0.04 * s, 0.11 * s, 0.11 * s), Vector3(0.012 * s, 0.05 * s, 0.01), 0.002, Color(0.45, 0.6, 0.75))


# ================================================================== KUMO eşyaları (antrenman)
## Yumruk direği (makiwara): yere gömülü ahşap direk, vuruş yerinde hasır sargı + ip bağları, tepesi pahlı
static func makiwara(mb: MB, xf: Transform3D, h := 1.5, wood := Color(0.5, 0.36, 0.22)) -> void:
	bev(mb, xf, Vector3(0, 0.05, 0), Vector3(0.5, 0.1, 0.5), 0.02, wood.darkened(0.3))
	bev(mb, xf, Vector3(0, h * 0.5, 0), Vector3(0.14, h, 0.12), 0.02, wood)
	L().blob(mb, xf * Vector3(0, h * 0.78, 0.0), xf.basis.y, 0.34, [0.1, 0.12, 0.12, 0.1], Color(0.78, 0.68, 0.42), 10)
	for k in 3:
		revolve(mb, xf, [Vector2(0.125, h * 0.66 + k * 0.12), Vector2(0.125, h * 0.68 + k * 0.12)], Color(0.35, 0.22, 0.14), 12)


## Halter sehpası: iki dikme + halter (iki yanda kalın plakalar), yanında dambıl rafı (üç çift)
static func weights(mb: MB, xf: Transform3D, metal := Color(0.22, 0.22, 0.24)) -> void:
	for sx in [-1.0, 1.0]:
		bev(mb, xf, Vector3(sx * 0.7, 0.6, 0), Vector3(0.08, 1.2, 0.08), 0.01, metal.lightened(0.2))
		bev(mb, xf, Vector3(sx * 0.7, 0.03, 0), Vector3(0.4, 0.06, 0.4), 0.01, metal)
		bev(mb, xf, Vector3(sx * 0.7, 1.1, 0.06), Vector3(0.08, 0.04, 0.12), 0.005, metal.lightened(0.3))
	L().tube(mb, [xf * Vector3(-1.1, 1.16, 0.06), xf * Vector3(1.1, 1.16, 0.06)], [0.02, 0.02], Color(0.7, 0.72, 0.75), 8, 1)
	for sx2 in [-1.0, 1.0]:
		for q in 3:
			L().blob(mb, xf * Vector3(sx2 * (0.88 + q * 0.06), 1.16, 0.06), xf.basis.x, 0.05, [0.2 - q * 0.04, 0.2 - q * 0.04], metal, 14)
	# dambıl rafı
	bev(mb, xf, Vector3(2.0, 0.45, 0), Vector3(1.2, 0.06, 0.45), 0.01, metal.lightened(0.15))
	for sx3 in [-1.0, 1.0]:
		bev(mb, xf, Vector3(2.0 + sx3 * 0.55, 0.22, 0), Vector3(0.06, 0.45, 0.4), 0.01, metal.lightened(0.15))
	for q in 3:
		var dx := 1.6 + q * 0.4
		L().tube(mb, [xf * Vector3(dx - 0.12, 0.55, 0), xf * Vector3(dx + 0.12, 0.55, 0)], [0.015, 0.015], Color(0.65, 0.66, 0.7), 6, 1)
		for e in [-1.0, 1.0]:
			L().blob(mb, xf * Vector3(dx + e * 0.12, 0.55, 0), xf.basis.x, 0.06, [0.05 + q * 0.015, 0.05 + q * 0.015], metal, 10)


## Ağırlık sehpası (yatay bank): yastıklı üst, metal ayaklar
static func gym_bench(mb: MB, xf: Transform3D, pad := Color(0.2, 0.3, 0.5)) -> void:
	bev(mb, xf, Vector3(0, 0.45, 0), Vector3(0.36, 0.1, 1.3), 0.03, pad)
	for sz in [-1.0, 1.0]:
		bev(mb, xf, Vector3(0, 0.2, sz * 0.5), Vector3(0.3, 0.4, 0.06), 0.01, Color(0.25, 0.25, 0.27))
		bev(mb, xf, Vector3(0, 0.02, sz * 0.5), Vector3(0.5, 0.04, 0.1), 0.01, Color(0.25, 0.25, 0.27))


## Halat çevrili dövüş minderi (dojo): kalın minder + köşe dikmeleri + iki sıra halat
static func ring_mat(mb: MB, xf: Transform3D, w := 6.0, mat := Color(0.25, 0.4, 0.6), rope := Color(0.92, 0.78, 0.25)) -> void:
	bev(mb, xf, Vector3(0, 0.06, 0), Vector3(w, 0.12, w), 0.04, mat)
	bev(mb, xf, Vector3(0, 0.125, 0), Vector3(w - 0.4, 0.01, w - 0.4), 0.002, mat.lightened(0.12))
	var hw := w * 0.5 - 0.1
	var corners := [Vector3(-hw, 0, -hw), Vector3(hw, 0, -hw), Vector3(hw, 0, hw), Vector3(-hw, 0, hw)]
	for c in corners:
		lathe(mb, xf, c + Vector3(0, 0.12, 0), 1.2, [0.06, 0.05, 0.05, 0.07], Color(0.85, 0.85, 0.88), 8)
	for row in 2:
		var y := 0.6 + row * 0.45
		for i in 4:
			var a: Vector3 = corners[i]
			var b: Vector3 = corners[(i + 1) % 4]
			L().tube(mb, [xf * (a + Vector3(0, y, 0)), xf * ((a + b) * 0.5 + Vector3(0, y - 0.05, 0)), xf * (b + Vector3(0, y, 0))], [0.025, 0.025, 0.025], rope, 6, 2)


# ================================================================== IWA eşyaları
## Taş fener (tōrō): altıgen kaide, tornalı direk, oyuk ışık kutusu (ışıklı kâğıt pencereler), kalkık köşeli çatı, tepe topuzu.
## glow: ışık kutusunun parlayan iç yüzleri ayrı ağa
static func toro(mb: MB, glow: MB, xf: Transform3D, s := 1.0, stone := Color(0.6, 0.58, 0.54)) -> void:
	revolve(mb, xf, [Vector2(0.0, 0.0), Vector2(0.34 * s, 0.0), Vector2(0.34 * s, 0.12 * s), Vector2(0.26 * s, 0.16 * s), Vector2(0.0, 0.16 * s)], stone.darkened(0.1), 6)
	lathe(mb, xf, Vector3(0, 0.16 * s, 0), 0.62 * s, [0.11 * s, 0.09 * s, 0.1 * s, 0.13 * s], stone, 8)
	revolve(mb, xf, [Vector2(0.0, 0.78 * s), Vector2(0.3 * s, 0.78 * s), Vector2(0.3 * s, 0.86 * s), Vector2(0.0, 0.86 * s)], stone.lightened(0.04), 6)
	for k in 4:   # ışık kutusu köşe dikmeleri
		var a := TAU * k / 4.0 + PI * 0.25
		bev(mb, xf, Vector3(cos(a) * 0.17 * s, 1.03 * s, sin(a) * 0.17 * s), Vector3(0.07 * s, 0.34 * s, 0.07 * s), 0.01, stone)
	glow.add_bevel(xf * Vector3(0, 1.03 * s, 0), Vector3(0.26 * s, 0.3 * s, 0.26 * s), 0.004, Color(1.0, 0.82, 0.5), xf.basis.orthonormalized())
	revolve(mb, xf, [Vector2(0.0, 1.2 * s), Vector2(0.46 * s, 1.2 * s), Vector2(0.48 * s, 1.24 * s), Vector2(0.3 * s, 1.34 * s), Vector2(0.08 * s, 1.44 * s), Vector2(0.0, 1.46 * s)], [stone.darkened(0.2), stone.darkened(0.1), stone, stone.lightened(0.04), stone, stone], 6)
	L().blob(mb, xf * Vector3(0, 1.52 * s, 0), xf.basis.y, 0.14 * s, [0.03 * s, 0.07 * s, 0.05 * s, 0.01], stone.lightened(0.05), 8)


## Patlatma birliği kil fıçısı: çember bantlı ahşap fıçı, kapağında kil topu + mühür kâğıdı
static func clay_barrel(mb: MB, xf: Transform3D, s := 1.0) -> void:
	var w := Color(0.5, 0.36, 0.22)
	revolve(mb, xf, [Vector2(0.0, 0.0), Vector2(0.26 * s, 0.0), Vector2(0.3 * s, 0.3 * s), Vector2(0.26 * s, 0.6 * s), Vector2(0.0, 0.6 * s)], [w.darkened(0.2), w, w.lightened(0.05), w, w.darkened(0.1)], 14)
	for y in [0.08, 0.3, 0.52]:
		var rr: float = 0.26 + 0.04 * (1.0 - absf(y - 0.3) / 0.3)
		revolve(mb, xf, [Vector2(rr * s + 0.008, (y - 0.02) * s), Vector2(rr * s + 0.008, (y + 0.02) * s)], Color(0.22, 0.22, 0.24), 14)
	L().blob(mb, xf * Vector3(0, 0.66 * s, 0), xf.basis.y, 0.14 * s, [0.06 * s, 0.1 * s, 0.06 * s], Color(0.86, 0.8, 0.7), 8)
	bev(mb, xf, Vector3(0, 0.3 * s, 0.29 * s), Vector3(0.12 * s, 0.2 * s, 0.01), 0.002, Color(0.95, 0.9, 0.75))
	bev(mb, xf, Vector3(0, 0.3 * s, 0.3 * s), Vector3(0.05 * s, 0.12 * s, 0.005), 0.001, Color(0.7, 0.12, 0.1))


# ================================================================== DÜKKÂN eşyaları (2026-12-03: tüm iç mekânların ortak tezgâh / rafı)
## Satış tezgâhı: kaide, tahta kaplama ön yüz (dikey tahtalar, ton oynaması), üst pervaz, taşkın pahlı tabla; arka (satıcı) yüzde
## raf gözleri; tablada soroban (abaküs) + hesap defteri. Yerel: ön (müşteri) +z, taban y=0, merkez x=0.
static func counter(mb: MB, xf: Transform3D, w := 3.0, wood := Color(0.5, 0.34, 0.2), seed := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	bev(mb, xf, Vector3(0, 0.05, -0.01), Vector3(w - 0.04, 0.1, 0.62), 0.01, wood.darkened(0.3))
	bev(mb, xf, Vector3(0, 0.5, 0), Vector3(w, 0.86, 0.64), 0.015, wood.darkened(0.08))
	var n := maxi(3, int(w / 0.17))
	for k in n:
		bev(mb, xf, Vector3(-w * 0.5 + (k + 0.5) * w / n, 0.5, 0.326), Vector3(w / n - 0.012, 0.74, 0.014), 0.003, _wood(wood, k + seed))
	for y in [0.115, 0.9]:
		bev(mb, xf, Vector3(0, y, 0.33), Vector3(w + 0.02, 0.05, 0.03), 0.008, wood.darkened(0.2))
	bev(mb, xf, Vector3(0, 0.965, 0.04), Vector3(w + 0.12, 0.06, 0.8), 0.02, wood.lightened(0.15))
	# satıcı tarafı: iki raf gözü (koyu iç), raf tahtaları, içinde kutular
	bev(mb, xf, Vector3(0, 0.5, -0.31), Vector3(w - 0.12, 0.72, 0.01), 0.002, wood.darkened(0.45))
	for y in [0.4, 0.68]:
		bev(mb, xf, Vector3(0, y, -0.3), Vector3(w - 0.12, 0.025, 0.06), 0.004, wood)
	for k in int(w / 0.5):
		bev(mb, xf, Vector3(-w * 0.5 + 0.3 + k * 0.5, 0.48, -0.29), Vector3(0.28, 0.14, 0.05), 0.006, Color(0.7, 0.6, 0.42).darkened(r.randf() * 0.2))
	# soroban
	var sx := w * 0.32
	bev(mb, xf, Vector3(sx, 1.01, 0.05), Vector3(0.34, 0.03, 0.14), 0.006, Color(0.2, 0.13, 0.08))
	bev(mb, xf, Vector3(sx, 1.025, 0.02), Vector3(0.32, 0.012, 0.01), 0.002, Color(0.25, 0.16, 0.1))
	for k in 9:
		var bx2 := sx - 0.14 + k * 0.035
		for q in 4:
			L().blob(mb, xf * Vector3(bx2, 1.03, 0.04 + q * 0.022 + (0.01 if q == 0 else 0.02)), xf.basis.z, 0.016, [0.006, 0.012, 0.006], Color(0.32, 0.2, 0.12), 6)
	# hesap defteri (açık) + fırça
	bev(mb, xf, Vector3(-sx, 1.005, 0.1), Vector3(0.36, 0.02, 0.24), 0.004, Color(0.92, 0.88, 0.76))
	bev(mb, xf, Vector3(-sx, 1.016, 0.1), Vector3(0.004, 0.004, 0.24), 0.001, Color(0.6, 0.55, 0.45))
	L().tube(mb, [xf * Vector3(-sx + 0.12, 1.02, 0.02), xf * Vector3(-sx + 0.26, 1.025, 0.06)], [0.006, 0.005], Color(0.2, 0.15, 0.1), 5, 1)


## Dükkân rafı: kaide, iki yan pano, arka pano, taç pervazı, ön dudaklı raf tahtaları; mallar 4 türden karışık (kapaklı kavanoz,
## mantar tıpalı şişe, etiketli kutu, bağlı bohça), boy / renk oynar. goods: renk listesi. Yerel: arka z=-dp/2, ön +z, taban y=0.
static func shop_shelf(mb: MB, xf: Transform3D, w := 2.0, h := 2.2, dp := 0.45, goods := [], seed := 1, wood := Color(0.45, 0.31, 0.19)) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	if goods.is_empty():
		goods = [Color(0.7, 0.6, 0.42)]
	bev(mb, xf, Vector3(0, 0.06, 0), Vector3(w, 0.12, dp), 0.01, wood.darkened(0.25))
	for e in [-1.0, 1.0]:
		bev(mb, xf, Vector3(e * (w * 0.5 - 0.02), h * 0.5 + 0.06, 0), Vector3(0.04, h + 0.12, dp), 0.008, wood)
	bev(mb, xf, Vector3(0, h * 0.5 + 0.06, -dp * 0.5 + 0.01), Vector3(w - 0.06, h, 0.015), 0.002, wood.darkened(0.35))
	bev(mb, xf, Vector3(0, h + 0.15, 0.01), Vector3(w + 0.08, 0.06, dp + 0.04), 0.01, wood.darkened(0.1))
	bev(mb, xf, Vector3(0, h + 0.2, 0.02), Vector3(w + 0.14, 0.04, dp + 0.08), 0.01, wood.darkened(0.2))
	var rows := maxi(1, int(h / 0.55))
	for row in rows + 1:
		var y := 0.15 + row * 0.55
		bev(mb, xf, Vector3(0, y, 0), Vector3(w - 0.06, 0.03, dp - 0.02), 0.004, _wood(wood, row + seed))
		bev(mb, xf, Vector3(0, y + 0.012, dp * 0.5 - 0.01), Vector3(w - 0.06, 0.045, 0.018), 0.004, wood.darkened(0.12))
		if row == rows:
			continue
		var cnt := maxi(1, int(w / 0.28))
		for k in cnt:
			var col: Color = goods[(k + row * 3) % goods.size()]
			var o := -w * 0.5 + 0.06 + (k + 0.5) * (w - 0.12) / cnt
			var hh := r.randf_range(0.18, 0.36)
			var b := Vector3(o, y + 0.016, r.randf_range(-0.04, 0.04))
			match (k + row * 2 + seed) % 4:
				0:   # kapaklı seramik kavanoz
					lathe(mb, xf, b, hh * 0.8, [0.05, 0.08, 0.085, 0.07, 0.05], col, 12)
					lathe(mb, xf, b + Vector3(0, hh * 0.8, 0), 0.03, [0.055, 0.058], col.darkened(0.25), 12)
					L().blob(mb, xf * (b + Vector3(0, hh * 0.8 + 0.045, 0)), xf.basis.y, 0.03, [0.012, 0.018, 0.01], col.darkened(0.35), 6)
				1:   # şişe + mantar tıpa
					lathe(mb, xf, b, hh, [0.05, 0.055, 0.055, 0.05, 0.02, 0.018], col, 10)
					lathe(mb, xf, b + Vector3(0, hh, 0), 0.03, [0.017, 0.019], Color(0.62, 0.48, 0.3), 8)
				2:   # etiketli kutu
					var bw := r.randf_range(0.14, 0.22)
					bev(mb, xf, b + Vector3(0, hh * 0.35, 0), Vector3(bw, hh * 0.7, 0.2), 0.008, col)
					bev(mb, xf, b + Vector3(0, hh * 0.38, 0.101), Vector3(bw * 0.6, hh * 0.3, 0.004), 0.001, Color(0.93, 0.9, 0.8))
				3:   # kumaş bohça, ipli
					L().blob(mb, xf * (b + Vector3(0, 0.08, 0)), xf.basis.x, 0.24, [Vector2(0.04, 0.03), Vector2(0.09, 0.08), Vector2(0.1, 0.085), Vector2(0.08, 0.07), Vector2(0.03, 0.025)], col, 10)
					L().blob(mb, xf * (b + Vector3(0, 0.09, 0)), xf.basis.x, 0.02, [0.09, 0.092], col.darkened(0.4), 10)
