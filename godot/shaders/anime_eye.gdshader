// Çizilmiş anime gözü: göz deliği deriyle kapatılır, bu katman üstüne gözü ÇİZER (göz biçimi, kirpik çizgisi, iris, bebek, parlama).
// Her göz tasarımı ayrı eğrilerle tanımlı (çekiştirilmiş tek göz değil). Dōjutsu desenleri vroid_eye ile aynı (iris uzayı iq).
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
#include "res://shaders/mangekyo.gdshaderinc"

uniform vec4 eye_color : source_color = vec4(0.3, 0.5, 0.9, 1.0);
uniform int dojutsu = 0;
uniform int sage_eyes = 0;
uniform int beast_eyes = 0;   // canavar gözü (BeastEyes): 1 dikey yarık (tilki/kedi) 2 yatay çubuk (at/öküz) 3 küçük yuvarlak (kaplumbağa/sümüklü)
                              // 4 Shukaku (yıldız bebek + dört nokta) 5 böcek peteği 6 On Kuyruk (halkalar + tomoe) 7 Baryon (yarık + koyu kızıl)
uniform vec4 beast_iris : source_color = vec4(1.0, 0.55, 0.1, 1.0);
vec3 beast_eye_col(vec2 q, float r, int k, vec3 ic) {
	vec3 col = mix(ic * 1.15, ic * 0.55, smoothstep(0.35, 1.0, r));
	col = mix(col, ic * 0.35, smoothstep(0.86, 1.0, r));
	bool pup = false;
	if (k == 1 || k == 7) pup = abs(q.x) < 0.14 * (1.0 - q.y * q.y * 0.85) && abs(q.y) < 0.8;
	else if (k == 2) pup = abs(q.y) < 0.13 && abs(q.x) < 0.6;
	else if (k == 3) pup = r < 0.24;
	else if (k == 8) pup = (abs(q.x) < 0.11 && abs(q.y) < 0.5) || (abs(q.y) < 0.11 && abs(q.x) < 0.5);   // Altı Yol: artı biçimli bebek
	else if (k == 4) {
		float a = atan(q.y, q.x);
		pup = r < 0.2 + 0.12 * pow(abs(cos(a * 2.0)), 6.0);
		for (int i = 0; i < 4; i++) {
			float b = float(i) * 1.5708 + 0.785;
			if (length(q - vec2(cos(b), sin(b)) * 0.55) < 0.1) pup = true;
		}
	} else if (k == 5) {
		vec2 h = fract(q * 3.2) - 0.5;
		col = mix(col, col * 0.55, step(0.36, length(h)));
		pup = r < 0.16;
	} else if (k == 6) {
		float ring = abs(fract(r * 3.0) - 0.5);
		col = mix(col, vec3(0.08, 0.02, 0.03), step(ring, 0.06) * step(0.3, r));
		for (int i = 0; i < 3; i++) {
			float b = float(i) * 2.094 + 0.5;
			if (length(q - vec2(cos(b), sin(b)) * 0.5) < 0.09) pup = true;
		}
		pup = pup || r < 0.13;
	}
	if (k == 7) col = mix(col, vec3(0.55, 0.05, 0.03), 0.35);
	return pup ? vec3(0.02) : col;
}
uniform int tomoe = 3;
uniform int dojutsu_l = 0;
uniform int tomoe_l = 3;
uniform vec4 ms_r_a = vec4(0.0, 3.0, 1.5, 0.5);
uniform vec4 ms_r_b = vec4(0.22, 0.0, 0.0, 0.6);
uniform vec4 ms_l_a = vec4(0.0, 3.0, 1.5, 0.5);
uniform vec4 ms_l_b = vec4(0.22, 0.0, 0.0, 0.6);
uniform vec4 ms_col_r : source_color = vec4(0.9, 0.05, 0.06, 1.0);
uniform vec4 ms_col_l : source_color = vec4(0.9, 0.05, 0.06, 1.0);
uniform vec4 ms_r_c = vec4(0.0, 0.0, 0.0, 1.0); uniform vec4 ms_r_a2 = vec4(0.0); uniform vec4 ms_r_b2 = vec4(0.0); uniform vec4 ms_r_c2 = vec4(0.0, 0.0, 0.0, 1.0); uniform vec4 ms_r_a3 = vec4(0.0); uniform vec4 ms_r_b3 = vec4(0.0); uniform vec4 ms_r_c3 = vec4(0.0, 0.0, 0.0, 1.0);   // ek desen katmanları (b.y = 0 kapalı)
uniform vec4 ms_l_c = vec4(0.0, 0.0, 0.0, 1.0); uniform vec4 ms_l_a2 = vec4(0.0); uniform vec4 ms_l_b2 = vec4(0.0); uniform vec4 ms_l_c2 = vec4(0.0, 0.0, 0.0, 1.0); uniform vec4 ms_l_a3 = vec4(0.0); uniform vec4 ms_l_b3 = vec4(0.0); uniform vec4 ms_l_c3 = vec4(0.0, 0.0, 0.0, 1.0);
uniform float hit_flash = 0.0;
uniform float simple_hl = 0.0;
uniform vec3 eye_c_r = vec3(-0.032, 1.62, 0.08);
uniform vec3 eye_c_l = vec3(0.032, 1.62, 0.08);
uniform float iris_r3 = 0.011;
uniform vec2 iris_r2 = vec2(0.0);
// göz akı (eski vroid_sclera ile aynı adlar: Rinnegan / Ketsuryūgan tüm gözü boyar)
uniform vec4 tint_r : source_color = vec4(1.0);
uniform vec4 tint_l : source_color = vec4(1.0);
uniform float rings_r = 0.0;
uniform float rings_l = 0.0;
// tasarım (hepsi göz arası mesafe biriminde)
uniform float eye_d = 0.08;
uniform vec2 shut = vec2(0.0);   // x: sağ göz, y: sol göz — 1 = göz çıkarılmış: kapak kapalı, kapaktan kan süzülür
uniform vec4 iris_p = vec4(0.10, 0.0, 0.32, 0.0);     // iris yarıçapı, iris dikey kayma, bebek oranı (0 = bebeksiz), 1 = düz koyu nokta göz
uniform vec4 line_col : source_color = vec4(0.07, 0.05, 0.06, 1.0);
uniform float use_uv = 0.0;   // yeni beden: göz katmanı deriyle birlikte bükülür, yer bağlama pozundan (UV / UV2.x)
uniform float blink = 0.0;    // göz kırpma: üst kapak alt kapağa iner
varying vec3 lp;

void vertex() {
	lp = use_uv > 0.5 ? vec3(UV.x, UV.y, UV2.x) : VERTEX;
}

// 2026-12-06 (Discord referansı, kullanıcı onayıyla): siyah bebek, koyu mor iç disk, dışında geniş aralıklı kalın siyah halkalar.
// Ölçüler referans gözden (yarı yükseklik 250 px, yarı genişlik 410 px) oyun gözüne (85 x 235 px, ir ~ yarı yükseklik) oranlandı:
// bebek 0.24 ir, iç disk 0.62 ir, halka aralığı 0.72 ir, çizgi 0.08 ir (ilk denemede 0.36 hâlâ sıktı) -> göz yarısında 4-5 halka (eskiden 10-12 ince halka).
vec3 rinne_col(vec3 p, vec3 c, float ir) {
	float d = length((p - c).xy) / ir;
	float aa = fwidth(d) * 0.8 + 0.002;
	vec3 col = mix(vec3(0.34, 0.23, 0.47), vec3(0.30, 0.20, 0.42), clamp((d - 0.62) / 2.5, 0.0, 1.0));
	col = mix(vec3(0.19, 0.10, 0.29), col, smoothstep(0.62 - aa, 0.62 + aa, d));
	float rr = d - 0.62;
	float dl = rr < -0.03 ? 1e3 : abs(rr - round(rr / 0.72) * 0.72);
	col = mix(col, vec3(0.05, 0.03, 0.07), 1.0 - smoothstep(0.05 - aa, 0.05 + aa, dl));
	col = mix(vec3(0.02, 0.01, 0.03), col, smoothstep(0.24 - aa, 0.24 + aa, d));
	return col;
}

// ===== 2026-12-12 göz çizimi SIFIRDAN (refs/yuzler, 24 anime yüzü; kural eye-style-refs) =====
// Ortak dil: üst kapak düze yakın kalın siyah çizgi, iç uçta aşağı kanca, dış uçta kapağın devamı sivri kuyruk;
// üstte paralel ince kapak kıvrımı; alt kapak yalnız dış kısımda ince çizgi (iç taraf açık); göz akında üst kapak gölge bandı;
// iri koyu iris alt kapağa oturur, üstü kapakla kesilir; kadında sivri kirpik uçları + alt kirpik çentikleri.
uniform vec4 ey_a = vec4(-0.22, 0.26, 0.01, 0.0);    // iç köşe x, dış köşe x, iç köşe y, dış köşe y (göz uzayı)
uniform vec4 ey_b = vec4(0.10, 0.35, 0.055, 0.3);    // üst kapak yüksekliği, üst tepe yeri (0..1), alt kapak derinliği, alt çizginin başladığı yer
uniform vec4 ey_c = vec4(0.03, 0.08, 0.25, 0.045);   // üst çizgi kalınlığı, kuyruk boyu, kuyruk eğimi (+ yukarı), kapak kıvrımı aralığı (0 = yok)
uniform vec4 ey_d = vec4(0.0);                       // kirpik ucu sayısı, kirpik ucu boyu, alt çentik sayısı, -

float bump(float t, float pk, float k) {
	float w = t < pk ? 0.5 * t / max(pk, 0.001) : 0.5 + 0.5 * (t - pk) / max(1.0 - pk, 0.001);
	return pow(max(sin(3.14159 * clamp(w, 0.0, 1.0)), 0.0), k);
}
float eu(float t) { return mix(ey_a.z, ey_a.w, clamp(t, 0.0, 1.0)) + ey_b.x * bump(t, ey_b.y, 0.55); }
float el(float t) { return mix(ey_a.z, ey_a.w, clamp(t, 0.0, 1.0)) - ey_b.z * bump(t, 0.45, 0.6); }
// p'nin a noktasından d yönünde L boyunda, kökte yarı genişliği w olup uca sivrilen çizgiye uzaklığı (<0 içeride)
float taper(vec2 p, vec2 a, vec2 d, float L, float w, float bend) {
	vec2 q = p - a;
	float u = dot(q, d);
	float k = clamp(u / L, 0.0, 1.0);
	float n = abs(dot(q, vec2(-d.y, d.x)) - bend * L * k * k);
	float hw = w * (1.0 - k);
	return (u < 0.0 || u > L) ? 1.0 : n - hw;
}

void fragment() {
	bool left = lp.x > 0.0;
	float eye_side = left ? 1.0 : -1.0;
	vec3 ec = left ? eye_c_l : eye_c_r;
	vec2 p = vec2((lp.x - ec.x) * eye_side, lp.y - ec.y) / eye_d;   // +x şakağa, +y yukarı
	float aa = fwidth(p.x) * 1.2 + 0.0015;
	float W = ey_a.y - ey_a.x;
	float t = (p.x - ey_a.x) / W;
	float T = ey_c.x;
	float yl = el(t);
	float yu0 = eu(t);
	float yu = mix(yu0, yl + 0.004, clamp(blink, 0.0, 1.0));
	bool gone = (left ? shut.y : shut.x) > 0.5;
	if (gone) yu = yl + 0.004;
	float in_t = step(0.0, t) * step(t, 1.0);
	// --- çizgiler ---
	float th = T * (0.55 + 0.45 * smoothstep(0.0, 0.55, t));
	float up = in_t * (1.0 - smoothstep(-aa, aa, abs(p.y - (yu + th * 0.3)) - th * 0.65));
	// dış kuyruk: kapağın dış ucundan devam eden sivri çizgi
	vec2 oc = vec2(ey_a.y, mix(eu(0.985), el(0.985), clamp(blink, 0.0, 1.0)) + th * 0.3);
	float tail = 1.0 - smoothstep(-aa, aa, taper(p, oc - vec2(0.02, 0.0), normalize(vec2(1.0, ey_c.z)), ey_c.y + 0.02, th * 0.65, 0.0));
	// iç kanca: iç köşeden aşağı-içe kısa sivri uç
	float hook = 1.0 - smoothstep(-aa, aa, taper(p, vec2(ey_a.x + 0.006, ey_a.z + th * 0.2), normalize(vec2(-0.45, -1.0)), 0.035, th * 0.45, 0.0));
	// alt kapak: dış kısımda ince çizgi, dış köşeye doğru kalınlaşır
	float lt = T * 0.3 * smoothstep(ey_b.w, ey_b.w + 0.2, t);
	float lo = in_t * step(0.0005, lt) * (1.0 - smoothstep(-aa, aa, abs(p.y - (yl - lt * 0.4)) - lt * 0.6));
	// kapak kıvrımı: üst çizginin üstünde, ona paralel ince çizgi (iç uçta silinir, dışta kuyruğa doğru uzar)
	float cr = 0.0;
	if (ey_c.w > 0.001 && blink < 0.5 && !gone) {
		float tc = clamp(t, 0.0, 1.0);
		float yc = eu(tc) + T + ey_c.w * (0.75 + 0.25 * sin(3.14159 * tc)) + (t > 1.0 ? (t - 1.0) * W * ey_c.z : 0.0);
		float cw = 0.0035 * smoothstep(0.1, 0.35, t) * (1.0 - smoothstep(1.02, 1.12, t));
		cr = 1.0 - smoothstep(cw - aa * 0.6, cw + aa * 0.6, abs(p.y - yc));
		cr *= step(0.0004, cw);
	}
	// kirpik uçları: üst çizginin dış yarısından yukarı-dışa kıvrılan sivri uçlar
	float spk = 0.0;
	int sn = int(ey_d.x + 0.5);
	for (int k = 0; k < 4; k++) {
		if (k >= sn || blink > 0.5 || gone) break;
		float tk = 0.93 - 0.17 * float(k);
		vec2 a = vec2(mix(ey_a.x, ey_a.y, tk), eu(tk) + th * 0.6);
		vec2 d = normalize(vec2(1.1 - 0.3 * float(k), 1.0 + 0.25 * float(k)));
		spk = max(spk, 1.0 - smoothstep(-aa, aa, taper(p, a, d, ey_d.y * (1.0 - 0.18 * float(k)), T * 0.3, 0.22)));
	}
	// alt kirpik çentikleri
	float tick = 0.0;
	int tn = int(ey_d.z + 0.5);
	for (int k = 0; k < 4; k++) {
		if (k >= tn) break;
		float tk = 0.82 - 0.14 * float(k);
		vec2 a = vec2(mix(ey_a.x, ey_a.y, tk), el(tk) - lt * 0.5);
		tick = max(tick, 1.0 - smoothstep(-aa, aa, taper(p, a, normalize(vec2(0.35, -1.0)), 0.03, T * 0.18, 0.0)));
	}
	float inside = in_t * smoothstep(yl - aa, yl + aa, p.y) * (1.0 - smoothstep(yu - aa, yu + aa, p.y));
	float line = clamp(max(max(max(up, tail), max(hook, lo)), max(spk, tick)), 0.0, 1.0);
	// çıkarılmış göz (kanon: Shisui): kapalı kapak + altından süzülen kan
	float blood = 0.0;
	if (gone) {
		for (int i = 0; i < 3; i++) {
			float tk = (i == 0) ? 0.3 : ((i == 1) ? 0.52 : 0.72);
			float len = (i == 0) ? 0.3 : ((i == 1) ? 0.55 : 0.22);
			vec2 a = vec2(mix(ey_a.x, ey_a.y, tk), el(tk));
			float dx = abs(p.x - a.x + sin(p.y * 23.0 + float(i) * 2.1) * 0.006);
			float bw = (i == 1) ? 0.026 : 0.02;
			float band = (1.0 - smoothstep(bw - aa, bw + aa, dx)) * step(a.y - len, p.y) * step(p.y, a.y);
			float drop = 1.0 - smoothstep(bw * 1.6 - aa, bw * 1.6 + aa, length(vec2(p.x - a.x, (p.y - (a.y - len)) * 0.8)));
			blood = max(blood, max(band, drop));
		}
		inside = 0.0;
	}
	if (max(max(inside, line), max(cr, blood)) < 0.5) discard;
	// --- göz akı: üst kapağın gölge bandı + köşelerde hafif koyuluk ---
	vec3 wt = (left ? tint_l : tint_r).rgb;
	vec3 col = vec3(0.97, 0.97, 0.99) * wt;
	float sd = yu - p.y;
	col = mix(col, vec3(0.78, 0.78, 0.86) * wt, (1.0 - smoothstep(0.01, 0.04, sd)) * 0.45);   // Naruto: kapak altında yalnız ince gölge
	col *= 0.9 + 0.1 * smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.85, 1.0, t));
	float rin_u = iris_p.x * eye_d * 0.68;   // Rinnegan halka birimi = irisin boyu
	if ((left ? rings_l : rings_r) > 0.5) col = rinne_col(lp, ec, rin_u);
	// --- iris: alt kapağa oturur, dik oval, üstü kapakla kesilir ---
	float ir = iris_p.x;
	float iry = ir * 1.1;
	float ti = (0.0 - ey_a.x) / W;
	float icy = el(ti) + iry * 0.9 + iris_p.y;
	vec2 iq = vec2(p.x * eye_side / ir, -(p.y - icy) / iry);   // desen uzayı (x model yönü, y aşağı)
	float rr = length(iq);
	if (rr < 1.0 + aa / ir) {
		vec3 base = eye_color.rgb;
		float l = smoothstep(-0.75, 0.9, iq.y);                              // üst koyu, alt aydınlık
		vec3 ic = mix(base * 0.62, base * 1.05, l);   // Naruto: düz iris, hafif koyu üst
		ic = mix(ic, base * 1.35 + 0.05, smoothstep(0.35, 0.8, iq.y) * (1.0 - smoothstep(0.75, 0.95, rr)) * 0.5);   // alt hilal
		ic = mix(ic, base * 0.18, smoothstep(0.82, 0.97, rr));               // koyu dış halka
		vec4 c = vec4(ic, 1.0);
		vec4 tx = vec4(vec3(0.13 + 0.4 * l), 1.0);
		if (iris_p.w > 0.5) c.rgb = mix(line_col.rgb, base * 0.45, 0.4);
		int dk = eye_side > 0.0 ? dojutsu_l : dojutsu;
		if (sage_eyes > 0 && dk == 0) {
			vec2 sq = iq;
			float sr = length(sq);
			if (sr < 1.0) {
				vec3 scol = sage_eyes == 2 ? vec3(0.95, 0.8, 0.15) : (sage_eyes == 3 ? vec3(0.75, 0.95, 0.55) : vec3(1.0, 0.78, 0.15));
				scol = mix(scol, scol * 0.6, smoothstep(0.55, 1.0, sr));
				bool pupil = sage_eyes == 1 ? (abs(sq.y) < 0.16 && abs(sq.x) < 0.62) : (sage_eyes == 2 ? (abs(sq.x) < 0.12 && abs(sq.y) < 0.75) : sr < 0.22);
				if (pupil) scol = vec3(0.03);
				c = vec4(mix(scol, c.rgb, smoothstep(0.92, 1.0, sr) * 0.5), 1.0);
			}
		}
		if (beast_eyes > 0 && dk == 0) {
			float br = length(iq);
			if (br < 1.0) {
				vec3 bc = beast_eye_col(iq, br, beast_eyes, beast_iris.rgb);
				c = vec4(mix(bc, c.rgb, smoothstep(0.93, 1.0, br) * 0.5), 1.0);
			}
		}
		int tm = eye_side > 0.0 ? tomoe_l : tomoe;
		if (dk == 6) {
			// rinnegan: tüm iris yüzeyi lila, eşmerkezli halkalar (dokudaki asıl iris/bebek görünmez), küçük bebek
			c = vec4(rinne_col(lp, lp.x > 0.0 ? eye_c_l : eye_c_r, rin_u), tx.a);
		} else if (dk > 0) {
			vec2 q = iq;
			float r = length(q);
			if (dk != 2 && dk != 7 && dk != 8) {
				// sharingan ailesi: desenin arkasında kalan asıl göz rengi görünmesin (iris dokusu koyu kırmızıya boyanır)
				float l2 = dot(tx.rgb, vec3(0.3, 0.59, 0.11));
				c.rgb = mix(vec3(0.5, 0.0, 0.02) * (0.35 + l2 * 1.5), tx.rgb, smoothstep(0.75, 0.95, l2));
			}
			if (r < 1.0) {
				float ang = atan(q.y, q.x);
				vec3 col;
				if (dk == 6) {
					// rinnegan: lila iris, eşmerkezli halkalar
					col = vec3(0.72, 0.62, 0.9);
					if (abs(fract(r * 3.2) - 0.5) < 0.1) col = vec3(0.2, 0.12, 0.28);
				} else if (dk == 7) {
					// tenseigan: mavi, çiçek desenli parlak iris
					col = mix(vec3(0.55, 0.85, 1.0), vec3(0.15, 0.45, 0.95), r);
					if (abs(sin(atan(q.y, q.x) * 6.0)) * r > 0.7) col *= 1.3;
				} else if (dk == 8) {
					// jōgan: mavi-beyaz, ince damarlı
					col = vec3(0.75, 0.88, 1.0) * (0.9 + 0.1 * sin(atan(q.y, q.x) * 24.0));
				} else if (dk == 3) {
					// ketsuryūgan (Kan Ejderi Gözü): göz akı dahil tüm göz kan kırmızısı, ortada dikey ince yarık bebek;
					// Sharingan gibi siyah dış halka / tomoe / desen YOK — yalnız ince kan damarı çizgileri
					float ang3 = atan(q.y, q.x);
					col = mix(vec3(0.85, 0.05, 0.06), vec3(0.42, 0.0, 0.02), smoothstep(0.15, 1.0, r));
					float vein = abs(sin(ang3 * 9.0 + sin(r * 7.0) * 0.6));
					col *= 0.88 + 0.12 * smoothstep(0.85, 1.0, vein) * r;
					col += vec3(0.25, 0.02, 0.0) * (1.0 - smoothstep(0.0, 0.45, r)) * (0.75 + 0.25 * sin(TIME * 3.0));
					if (abs(q.x) < 0.07 * (1.0 - q.y * q.y * 0.6) && abs(q.y) < 0.78) col = vec3(0.04, 0.0, 0.0);
				} else if (dk == 2) {
					// byakugan: göz bebeği yok, soluk lila halkalar
					col = mix(vec3(0.93, 0.92, 1.0), vec3(0.78, 0.76, 0.9), smoothstep(0.6, 1.0, r));
					col *= 0.95 + 0.05 * sin(r * 40.0);
				} else {
					col = mix(vec3(0.7, 0.02, 0.04), vec3(0.36, 0.0, 0.02), smoothstep(0.45, 1.0, r));   // koyu kan kırmızısı (oyuncu: "çok açık")
					if (r > 0.9) col = vec3(0.05, 0.0, 0.0);
					if (r < 0.2) col = vec3(0.02);
					float spin = TIME * 0.6;
					if (dk == 1) {
						if (abs(r - 0.55) < 0.03) col = vec3(0.08, 0.0, 0.0);
						for (int k = 0; k < 3; k++) {
							if (k >= tm) break;
							float a = spin + float(k) * 6.2831 / float(max(tm, 1));   // tomoe eşit aralıklı: 2 tomoe karşılıklı (ref 2.png), 3 tomoe 120°
							if (tomoe_ink(q, a)) col = vec3(0.02);
						}
					} else if (dk == 5 || dk == 4) {
						// özelleştirilebilir Mangekyō / Ebedi Mangekyō
						vec4 ma = eye_side > 0.0 ? ms_l_a : ms_r_a;
						vec4 mb = eye_side > 0.0 ? ms_l_b : ms_r_b;
						vec3 base = (eye_side > 0.0 ? ms_col_l : ms_col_r).rgb;
						col = mix(base * 0.8, base * 0.42, smoothstep(0.45, 1.0, r));   // Mangekyō da koyu (seçilen renk korunur)
						if (ms_full(q, ma, mb, eye_side > 0.0 ? ms_l_c : ms_r_c, eye_side > 0.0 ? ms_l_a2 : ms_r_a2, eye_side > 0.0 ? ms_l_b2 : ms_r_b2, eye_side > 0.0 ? ms_l_c2 : ms_r_c2, eye_side > 0.0 ? ms_l_a3 : ms_r_a3, eye_side > 0.0 ? ms_l_b3 : ms_r_b3, eye_side > 0.0 ? ms_l_c3 : ms_r_c3, TIME) > 0.5) col = vec3(0.02);
					}
				}
				c = vec4(mix(col, c.rgb, smoothstep(0.92, 1.0, r) * 0.5), 1.0);
			}
		}
		if (((left ? dojutsu_l : dojutsu) == 0) && sage_eyes == 0 && iris_p.w < 0.5) {
			if (iris_p.z > 0.001) c.rgb = mix(vec3(0.02, 0.015, 0.025), c.rgb, smoothstep(iris_p.z - 0.04, iris_p.z + 0.02, rr));   // bebek
			float hd = length(iq - vec2(-0.3, -0.38));   // Naruto: tek parlama
			c.rgb = mix(c.rgb, vec3(1.0), 1.0 - smoothstep(0.13, 0.17, hd));
		}
		col = mix(col, c.rgb, 1.0 - smoothstep(1.0 - aa / ir, 1.0 + aa / ir, rr));
	}
	col *= mix(1.0, mix(0.62, 1.0, smoothstep(0.0, 0.06, sd)), 1.0 - step(0.5, (left ? rings_l : rings_r)));   // kapak gölgesi irise de düşer
	vec3 crc = mix(line_col.rgb, vec3(0.42, 0.28, 0.26), 0.45);
	col = mix(col, crc, cr * (1.0 - inside));
	col = mix(col, vec3(0.46, 0.02, 0.03), blood * (1.0 - line));
	col = mix(col, line_col.rgb, line);
	ALBEDO = mix(col, vec3(1.0), hit_flash);
	ROUGHNESS = 0.6;
}
