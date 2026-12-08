// VRoid iris: göz rengi + dōjutsu desenleri (iki göz aynı dokuda: sol yarı / sağ yarı)
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
// iris göz beyazının hemen önünde: hafif öne çekilerek sıralama sorunsuz
#include "res://shaders/mangekyo.gdshaderinc"

uniform sampler2D tex : source_color, filter_linear_mipmap, hint_default_white;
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
uniform vec2 iris_c_r = vec2(0.255, 0.52);   // dokuda sağ göz irisi merkezi
uniform vec2 iris_c_l = vec2(0.745, 0.52);
uniform vec2 iris_rad = vec2(0.085, 0.2);     // iris yarıçapı (u, v)
uniform float hit_flash = 0.0;
uniform float simple_hl = 0.0;   // 1: dokudaki süslü (yıldız/artı) parıltılar iris rengine karışır, yerine yuvarlak tek anime parlaması (VRoid kadın yüzü)
uniform vec3 eye_c_r = vec3(-0.032, 1.62, 0.08);
uniform vec3 eye_c_l = vec3(0.032, 1.62, 0.08);
uniform float iris_r3 = 0.011;
uniform vec2 iris_r2 = vec2(0.0);   // iris yarı en/boy (model uzayı); >0 ise desen gerçek iris geometrisine oturur
varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

// Rinnegan: model uzayında göz merkezinden ince, eşit aralıklı halkalar — iris ve göz akı kesintisiz (referans: Sasuke/Nagato)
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

void fragment() {
	vec4 tx = texture(tex, UV);
	vec4 c = tx;
	float eye_side = UV.x > 0.5 ? 1.0 : -1.0;
	vec2 iq = (UV - (UV.x > 0.5 ? iris_c_l : iris_c_r)) / iris_rad;
	{
		float l = dot(tx.rgb, vec3(0.3, 0.59, 0.11));
		// VRoid iris: kahverengi doku -> oyuncunun göz rengi (parlak vurgu korunur)
		float hl = smoothstep(0.75, 0.95, l) * (1.0 - simple_hl);
		float lu = mix(l, min(l, 0.5), simple_hl);
		c = vec4(mix(eye_color.rgb * (0.35 + lu * 1.5), tx.rgb, hl), tx.a);
		if (simple_hl > 0.5) {
			float hd = length((iq - vec2(-0.32, -0.34)) * vec2(1.0, 0.85));
			c.rgb = mix(c.rgb, vec3(1.0), 1.0 - smoothstep(0.17, 0.22, hd));
		}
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
			c = vec4(rinne_col(lp, lp.x > 0.0 ? eye_c_l : eye_c_r, iris_r3), tx.a);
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
					col = mix(vec3(0.95, 0.06, 0.06), vec3(0.55, 0.0, 0.02), smoothstep(0.55, 1.0, r));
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
						col = mix(base, base * 0.55, smoothstep(0.55, 1.0, r));
						if (ms_full(q, ma, mb, eye_side > 0.0 ? ms_l_c : ms_r_c, eye_side > 0.0 ? ms_l_a2 : ms_r_a2, eye_side > 0.0 ? ms_l_b2 : ms_r_b2, eye_side > 0.0 ? ms_l_c2 : ms_r_c2, eye_side > 0.0 ? ms_l_a3 : ms_r_a3, eye_side > 0.0 ? ms_l_b3 : ms_r_b3, eye_side > 0.0 ? ms_l_c3 : ms_r_c3, TIME) > 0.5) col = vec3(0.02);
					}
				}
				c = vec4(mix(col, c.rgb, smoothstep(0.92, 1.0, r) * 0.5), 1.0);
			}
		}
	}
	if (tx.a < 0.4) discard;
	ALBEDO = mix(c.rgb, vec3(1.0), hit_flash);
}
