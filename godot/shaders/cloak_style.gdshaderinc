// Jinchūriki pelerini: canavara özgü yüzey (CloakLook). Her canavarın kendi chakra dokusu:
// 0 tilki (Kurama, kaynayan kabarcıklar)   1 mavi alev (Matatabi)   2 buhar (Kokuō)   3 lav (Son Gokū)   4 sümük (Saiken)
// 5 böcek ışıltısı (Chōmei)   6 mürekkep (Gyūki)   7 mercan (Isobu)   8 kum (Shukaku, mavi desenli)   9 altın (Kurama Bağ Modu)
uniform int style = 0;
uniform vec4 col : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform vec4 dark_col : source_color = vec4(0.35, 0.02, 0.02, 1.0);
uniform float dark = 0.0;        // Sürüm 2: koyu, yoğun katman
uniform float strength = 1.0;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), u.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + 3.7) * 0.3 + vn(p * 4.3 - 1.3) * 0.15; }
// Voronoi: x = en yakın uzaklık, y = kenar (ikinci - birinci)
vec2 vor(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float d1 = 8.0, d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = h22(i + g);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return vec2(d1, d2 - d1);
}

// rim: kenar parlaklığı (0 ön .. 1 kenar), wp: dünya konumu (doku), lp: yerel konum (akış yönü)
vec4 cloak_shade(float rim, vec3 wp, vec3 lp, float tm) {
	vec3 c = col.rgb;
	vec3 dk = dark_col.rgb;
	vec2 uv = vec2(wp.x + wp.z, wp.y);
	vec3 o;
	float a;
	if (style == 0 || style == 9) {
		// kaynayan chakra: yukarı yürüyen kabarcık hücreleri, hücre kenarları açık, kenarda alev dili
		vec2 v = vor(uv * 5.5 + vec2(0.0, -tm * 1.3));
		float cell = smoothstep(0.0, 0.08, v.y);
		float bub = 1.0 - smoothstep(0.0, 0.35, v.x);
		float lick = fbm(vec2(uv.x * 4.0, uv.y * 3.0 - tm * 3.2));
		vec3 core = mix(c, dk, dark);
		vec3 hi = mix(c * 1.6 + vec3(0.25, 0.15, 0.0), dk * 1.8 + vec3(0.12, 0.0, 0.0), dark);
		core = mix(core, dk * 0.18, dark);   // Sürüm 2: kara-kızıl gövde, koyu kızıl kabarcık kenarları
		if (style == 9) { hi = vec3(1.0, 0.95, 0.6); core = c; }
		o = mix(hi, core, mix(cell * 0.7, 0.9 + 0.1 * cell, dark)) + bub * 0.18 * (1.0 - dark) * hi;   // Sürüm 2: hücre kenarı çatlak gibi kızıl çizgi bırakmaz (anime: düz kara-kızıl)
		o = mix(o, vec3(0.03, 0.0, 0.0), dark * (1.0 - rim * rim) * 0.85);   // Sürüm 2 iç kısmı neredeyse kara
		o = mix(o, hi, pow(rim, mix(2.2, 5.0, dark)) * mix(0.8, 0.6, dark));   // Sürüm 2: yalnız siluet kenarı kızıl
		a = mix(0.42 + bub * 0.18, 0.98, dark) + rim * 0.45 + (lick - 0.5) * 0.25 * (1.0 - dark);   // Sürüm 2: kara-kızıl, içi görünmez
		a *= step(0.22, lick + (1.0 - rim) * 0.6);   // kenarlar alev dili gibi yırtık
	} else if (style == 1) {
		// mavi alev: yukarı akan diller, beyaz çekirdek, koyu mavi uç
		float f = fbm(vec2(uv.x * 3.0, uv.y * 2.2 - tm * 4.0));
		float g = fbm(vec2(uv.x * 7.0 + 2.0, uv.y * 5.0 - tm * 6.5));
		float heat = clamp(f * 0.7 + g * 0.5 - rim * 0.45, 0.0, 1.0);
		o = mix(dk * 1.3, c, smoothstep(0.25, 0.6, heat));
		o = mix(o, vec3(0.85, 0.95, 1.0), smoothstep(0.62, 0.9, heat));
		a = smoothstep(0.18, 0.4, heat) * (0.75 + dark * 0.2);
	} else if (style == 2) {
		// buhar: beyaz, kıvrılan sis bantları, yumuşak
		float f = fbm(vec2(uv.x * 2.5 + tm * 0.4, uv.y * 2.0 - tm * 1.6));
		o = mix(vec3(0.82, 0.84, 0.86), vec3(1.0), f) * mix(vec3(1.0), c * 1.2, 0.25);
		o = mix(o, dk, dark * 0.5);
		// beyaz buhar bedeninde anime gölge kademesi (On Kuyruk gibi): kenara doğru soğuk gri-mavi, düz beyaz siluet olmasın
		o = mix(o, vec3(0.6, 0.64, 0.72), smoothstep(0.4, 0.6, rim) * 0.7);
		o = mix(o, vec3(0.32, 0.34, 0.4), smoothstep(0.82, 0.95, rim) * 0.8);
		a = (0.2 + smoothstep(0.4, 0.8, f) * 0.5 + rim * 0.4) * (1.0 + dark * 0.4);
	} else if (style == 3) {
		// lav: koyu kabuk, akkor çatlaklar, çatlaklar nabız gibi parlar
		vec2 v = vor(uv * 4.0 + vec2(0.0, -tm * 0.25));
		float crack = 1.0 - smoothstep(0.0, 0.07, v.y);
		float glow = crack * (0.75 + 0.25 * sin(tm * 3.0 + v.x * 9.0));
		vec3 crust = mix(vec3(0.16, 0.07, 0.04), vec3(0.32, 0.12, 0.05), fbm(uv * 8.0));
		o = mix(crust, mix(vec3(1.0, 0.45, 0.05), vec3(1.0, 0.9, 0.4), glow), glow);
		o = mix(o, c * 1.4, rim * 0.5);
		a = 0.96;
	} else if (style == 4) {
		// sümük: süt beyazı yarı saydam, ıslak parlama, içinde küçük kabarcıklar
		vec2 v = vor(uv * 9.0 + vec2(0.0, -tm * 0.5));
		float bub = 1.0 - smoothstep(0.0, 0.2, v.x);
		float spec = pow(clamp(1.0 - rim, 0.0, 1.0), 14.0);
		o = mix(c, vec3(1.0, 1.0, 0.95), 0.25 + bub * 0.3 + spec * 0.8);
		o = mix(o, dk, dark * 0.6);
		a = 0.5 + rim * 0.35 + bub * 0.1 + dark * 0.25;
	} else if (style == 5) {
		// böcek ışıltısı: zümrüt, ince petek parıltısı
		vec2 v = vor(uv * 14.0);
		float hex = 1.0 - smoothstep(0.0, 0.05, v.y);
		float sh = 0.5 + 0.5 * sin(tm * 2.0 + uv.y * 6.0 + uv.x * 4.0);
		o = mix(c, vec3(0.7, 1.0, 0.65), hex * 0.5 + rim * 0.6) * (0.85 + sh * 0.3);
		o = mix(o, dk, dark * 0.6);
		a = 0.38 + rim * 0.45 + hex * 0.15 + dark * 0.3;
	} else if (style == 6) {
		// mürekkep: koyu mor-kızıl, dönen koyu girdaplar, menekşe kenar
		float f = fbm(vec2(uv.x * 2.8 + sin(uv.y * 2.0 + tm) * 0.6, uv.y * 2.4 - tm * 1.1));
		o = mix(dk * 0.8, c, smoothstep(0.35, 0.75, f));
		o = mix(o, vec3(0.85, 0.45, 0.85), pow(rim, 2.0) * 0.6);
		a = 0.6 + f * 0.2 + rim * 0.3 + dark * 0.2;
	} else if (style == 7) {
		// mercan: soluk mavi-gri, pembe benekli, kalın
		vec2 v = vor(uv * 7.0);
		float spot = 1.0 - smoothstep(0.1, 0.3, v.x);
		o = mix(c, vec3(0.95, 0.55, 0.55), spot * 0.75);
		o = mix(o, vec3(1.0), rim * 0.35);
		o = mix(o, dk, dark * 0.5);
		a = 0.7 + rim * 0.25 + dark * 0.2;
	} else if (style == 10) {
		// On Kuyruk jinchūriki (ref _tmp/ref/jubi_jin: Obito / Madara Altı Yol): kemik beyazı beden, yukarı süzülen soluk gri
		// chakra akıntısı, gövdede kara damar çizgileri; dark = 1 kara parçalar (boynuz, Gudōdama, kuyruk) beyaz kenarlı mürekkep
		float f = fbm(vec2(uv.x * 2.2, uv.y * 1.6 - tm * 0.6));
		float w = sin((uv.x * 1.3 + fbm(uv * 1.7) * 2.2) * 11.0);
		float vein = (1.0 - smoothstep(0.0, 0.12, abs(w))) * smoothstep(0.55, 0.72, fbm(uv * 2.6 + 5.0));
		o = mix(c * (0.9 + f * 0.12), vec3(0.05, 0.05, 0.06), vein * 0.8 * (1.0 - dark));
		o = mix(o, vec3(0.03, 0.03, 0.035) + vec3(0.04) * f, dark);
		// beyaz bedende anime gölge kademesi: kenara doğru soğuk gri, en dışta ince koyu çizgi (düz beyaz siluet olmasın)
		o = mix(o, vec3(0.58, 0.58, 0.66), smoothstep(0.42, 0.62, rim) * 0.75 * (1.0 - dark));
		o = mix(o, vec3(0.12, 0.12, 0.16), smoothstep(0.86, 0.95, rim) * (1.0 - dark));
		o = mix(o, vec3(0.7, 0.68, 0.75), pow(rim, 2.5) * 0.55 * dark);
		a = 1.0;
	} else {
		// kum (Shukaku): mat ten-kum, kıvrımlı lacivert desen çizgileri, taneli
		float grain = vn(uv * 60.0) * 0.12;
		float w = sin(uv.y * 9.0 + sin(uv.x * 5.0) * 1.6 + fbm(uv * 2.0) * 3.0);
		float line = 1.0 - smoothstep(0.0, 0.12, abs(w));
		o = mix(c * (0.92 + grain), vec3(0.18, 0.24, 0.5), line * 0.8);
		a = 1.0;
	}
	return vec4(o, clamp(a * strength, 0.0, 1.0));
}

// Kuyruklu chakra modu mühür işaretleri (KCM'nin kara çizgileri gibi; BijuModes): karında mühür halkası, boyunda kuyruk sayısı kadar
// magatama, bacak önünde dikey çizgiler. p: iskelet uzayı konum (beden pozuna göre biraz kayar), y'ler iskeletin dinlenme pozundan.
uniform int marks = 0;          // 0 kapalı, 1+ açık (kuyruk sayısı)
uniform float hip_y = 0.95;
uniform float chest_y = 1.25;
uniform float neck_y = 1.45;
uniform vec4 mark_col : source_color = vec4(0.05, 0.02, 0.02, 1.0);
uniform int mark_tier = 1;      // 2: Bağ Modu (omuz halkaları)
// p: DİNLENME pozundaki konum (CloakLook._rest_mesh köşeye CUSTOM0 olarak yazar) — desen beden hareket edince kaymaz.
// Ref _tmp/ref/bmode/sheet.jpg (Kyūbi Chakra Modu / Bağ Modu): yakada magatama gerdanlığı, yakadan karına inen iki çizgi,
// karında mühür halkası + merkez, iki bacağın önünden bileğe inen çizgi; Bağ Modunda omuzlarda halka.
float seal_marks(vec3 p) {
	if (marks <= 0) return 0.0;
	float m = 0.0;
	float front = smoothstep(0.0, 0.03, p.z);
	float lw = 0.008;
	// karın halkası + merkez nokta
	vec2 bc = vec2(0.0, mix(hip_y, chest_y, 0.4));
	float r = length(p.xy - bc);
	m = max(m, (1.0 - smoothstep(0.01, 0.017, abs(r - 0.07))) * front);
	m = max(m, (1.0 - smoothstep(0.014, 0.02, r)) * front);
	if (mark_tier >= 3) {   // Altı Yol: iç içe ikinci halka (kaynak: karında iki halka + nokta)
		m = max(m, (1.0 - smoothstep(0.01, 0.017, abs(r - 0.115))) * front * step(p.y, bc.y + 0.08));
	}
	// yaka magatamaları: köprücük hizasında önde yay boyunca kuyruk sayısı kadar benek
	float ny = neck_y - 0.11;
	if (abs(p.y - ny) < 0.06 && p.z > -0.02) {
		float ang = atan(p.x, p.z + 0.03);
		float n = float(marks);
		float span = min(2.2, 0.32 * n);
		float step_a = span / max(1.0, n);
		float k = clamp(floor((ang + span * 0.5) / step_a), 0.0, n - 1.0);
		float ca = -span * 0.5 + (k + 0.5) * step_a;
		float yy = ny + abs(ca) * 0.035;
		vec2 d = vec2((ang - ca) * 0.1, p.y - yy);
		vec2 tl = d - vec2(0.0, 0.017);   // magatamanın kuyruğu (aşağı kıvrık)
		float dot_ = 1.0 - smoothstep(0.011, 0.016, length(d));
		float tail = (1.0 - smoothstep(0.004, 0.007, length(vec2(tl.x + tl.y * 0.4, 0.0)))) * step(0.0, -tl.y) * step(tl.y, 0.0) * step(-0.02, tl.y);
		m = max(m, max(dot_, tail) * step(abs(ang), span * 0.5 + 0.05));
	}
	// yakadan karın halkasına inen iki çizgi
	float top = ny - 0.03;
	float bot = bc.y + 0.07;
	if (p.y < top && p.y > bot) {
		float u = (top - p.y) / max(0.01, top - bot);
		float xo = mix(0.03, 0.012, u);
		m = max(m, (1.0 - smoothstep(lw * 0.6, lw, abs(abs(p.x) - xo))) * front);
	}
	// bacak önünde bileğe inen çizgi (her bacağın ortası; dinlenme pozunda bacak dik)
	if (p.y < hip_y - 0.1 && p.y > 0.1) {
		float lx = abs(abs(p.x) - 0.095 - (hip_y - p.y) * 0.03);
		m = max(m, (1.0 - smoothstep(lw * 0.6, lw, lx)) * smoothstep(0.02, 0.05, p.z));
	}
	// Bağ Modu: omuz halkaları (omzun dış yüzünde)
	if (mark_tier >= 2) {
		vec2 sc = vec2(abs(p.x) - 0.2, p.y - (neck_y - 0.12));
		float rr = length(vec2(sc.x, sc.y));
		m = max(m, (1.0 - smoothstep(0.008, 0.014, abs(rr - 0.04))) * smoothstep(0.12, 0.17, abs(p.x)));
	}
	return m;
}
