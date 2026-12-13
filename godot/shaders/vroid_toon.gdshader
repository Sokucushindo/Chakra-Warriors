// VRoid parçaları (yüz derisi, saç): anime cel gölge, doku x renk ya da parlaklık x renk (saç boyama), alfa kesme
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_disabled;
#include "res://shaders/hair_mask.gdshaderinc"

global uniform float g_night;
global uniform float g_dark_night;
global uniform float g_shade;   // güneş gölgesinin koyuluğu: gündüz < 1 (gölge tabanı kısılır), akşam / gece 1
uniform sampler2D tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform int mode = 0;            // 0 doku x tint, 1 parlaklık x tint (saç), 2 düz doku (yüz çizgileri)
uniform float alpha_cut = 0.5;
uniform bool use_alpha = false;  // gerçek saydamlık yerine kesme
uniform float rim_amount = 0.35;
uniform float hit_flash = 0.0;
uniform float shade_floor = 0.5;   // karakter gölgesi (dünyadan biraz açık: yüz kararmasın)
// Byakugan: gözlerin çevresinde, şakaklara uzanan kabarık damarlar (yüz derisi)
uniform float byakugan_veins = 0.0;
uniform float seal_marks = 0.0;
uniform int beast_face = 0;   // canavar modu yüzü: 1 yanaklarda kalın üç kara çizgi (jinchūriki), 2 + gözlerin çevresinde koyu halka (Baryon)
uniform vec4 eye_flat = vec4(0.0);   // çizilmiş göz: (düz ten UV, yarıçap m, açık) — göz çevresindeki boyalı kapak gölgeleri silinir
uniform float age_lines = 0.0;    // yaş çizgileri 0..1: önce burun-ağız çizgisi, sonra göz altı, alın, göz kenarı
uniform float juin_marks = 0.0;   // lanet mührü: yüze yayılan kara alev lekeleri   // Byakugō / Sōzō Saisei: alında elmas + yanaklarda kara mühür çizgileri
uniform vec3 eye_c_r = vec3(-0.032, 1.62, 0.08);
uniform vec3 eye_c_l = vec3(0.032, 1.62, 0.08);
uniform float iris_r3 = 0.011;
// yüz boyası: Striker desen maskesi (alfa), göz merkezlerine göre önden yansıtılır (512 px: gözler 176/336, y 200)
uniform sampler2D paint_tex : source_color, hint_default_transparent, filter_linear;
uniform vec4 paint_col = vec4(0.0);
uniform bool paint_natural = false;   // true: dokunun kendi renkleri (çok renkli desenler)
uniform sampler2D ov_cheek : source_color, hint_default_transparent, filter_linear_mipmap;   // VRoid katmanları (yüz dokusu UV'sinde)
uniform sampler2D ov_lip : source_color, hint_default_transparent, filter_linear_mipmap;
uniform sampler2D ov_nose : source_color, hint_default_transparent, filter_linear_mipmap;
uniform sampler2D ov_mline : source_color, hint_default_transparent, filter_linear_mipmap;
uniform vec4 ov_k = vec4(0.0);   // yanak, dudak, burun ışığı, ağız çizgisi güçleri
varying vec3 lp;

void vertex() {
	lp = VERTEX;
	hm_p = (hm_xf * vec4(VERTEX, 1.0)).xyz;
}

float vein_mask(vec3 p, vec3 c, float ir, float side) {
	vec2 q = (p - c).xy;
	q.x *= side;   // dış taraf (şakak) +x
	float d = length(q) / ir;
	if (d < 1.5 || d > 4.2) return 0.0;
	float a = atan(q.y, q.x);
	// dış köşeden ve göz altından/üstünden dallanan damarlar
	float lines = abs(sin(a * 6.0 + d * 1.7 + sin(d * 2.3) * 0.6));
	float w = 0.22 * (1.0 - (d - 1.5) / 3.0);
	float m = 1.0 - smoothstep(w * 0.5, w, lines);
	float side_k = smoothstep(-0.6, 0.3, cos(a));   // burun tarafında yok
	return m * side_k * smoothstep(4.2, 3.2, d);
}

void fragment() {
	vec4 tx = texture(tex, UV);
	if (eye_flat.w > 0.5) {
		float em = min(length((lp - eye_c_r).xy * vec2(1.0, 1.35)), length((lp - eye_c_l).xy * vec2(1.0, 1.35)));
		tx.rgb = mix(tx.rgb, texture(tex, eye_flat.xy).rgb, 1.0 - smoothstep(eye_flat.z * 0.72, eye_flat.z, em));
	}
	if (hm_cut(hm_p)) discard;
	vec3 c = tx.rgb * tint.rgb;
	if (mode == 1) {
		float l = dot(tx.rgb, vec3(0.3, 0.59, 0.11));
		// saç: dokunun ışık/gölge detayı korunur, renk oyuncunun saç rengi
		c = tint.rgb * (0.45 + l * 1.15);
	} else if (mode == 2) {
		c = tx.rgb;
	}
	if (use_alpha && tx.a < alpha_cut) discard;
	if (mode == 0 && dot(ov_k, vec4(1.0)) > 0.0) {
		// VRoid katmanları gri maske: renk burada verilir (yanak pembe, dudak gül, burun ışığı açık, ağız çizgisi koyu)
		vec4 o1 = texture(ov_cheek, UV); c = mix(c, c * vec3(1.0, 0.7, 0.7), clamp(o1.a * 1.6, 0.0, 1.0) * ov_k.x);
		vec4 o2 = texture(ov_lip, UV); c = mix(c, c * vec3(0.95, 0.6, 0.62), clamp(o2.a * 1.5, 0.0, 1.0) * ov_k.y);
		vec4 o3 = texture(ov_nose, UV); c = mix(c, min(c * 1.05 + 0.025, vec3(1.0)), o3.a * ov_k.z);
		vec4 o4 = texture(ov_mline, UV); c = mix(c, c * vec3(0.55, 0.42, 0.42), o4.a * ov_k.w);
	}
	if (paint_col.a > 0.0) {
		vec3 pe = (eye_c_r + eye_c_l) * 0.5;
		float ped = max(length(eye_c_l - eye_c_r), 0.01);
		vec2 puv = vec2(256.0 + (lp.x - pe.x) / ped * 160.0, 200.0 - (lp.y - pe.y) / ped * 160.0) / 512.0;
		if (puv.x > 0.0 && puv.x < 1.0 && puv.y > 0.0 && puv.y < 1.0) {
			vec4 pt = texture(paint_tex, puv);
			c = mix(c, paint_natural ? pt.rgb : paint_col.rgb, pt.a * paint_col.a);
		}
	}
	if (byakugan_veins > 0.0) {
		float vm = max(vein_mask(lp, eye_c_r, iris_r3, -1.0), vein_mask(lp, eye_c_l, iris_r3, 1.0));
		c = mix(c, c * vec3(0.55, 0.38, 0.48), vm * byakugan_veins);
	}
	if (juin_marks > 0.0) {
		vec3 ec2 = (eye_c_r + eye_c_l) * 0.5;
		float j = fract(sin(dot(floor(lp.xy * 70.0), vec2(12.9898, 78.233))) * 43758.5453);
		float band = sin(lp.x * 120.0 + lp.y * 40.0) * 0.5 + 0.5;
		if (lp.y < ec2.y + 0.02 && abs(lp.x - ec2.x) > 0.02 && band > 0.55 && j > 0.25 && lp.z > ec2.z - 0.06) c = mix(c, vec3(0.04, 0.02, 0.05), juin_marks);
	}
	if (age_lines > 0.0) {
		// 2026-12-13 yaşlılık ayrıntısı (VRoid yüzünde ölçüldü, göz arası ölçüsüyle ölçeklenir; birim: göz merkezinden metre):
		// kaş +0.03..+0.045, burun ucu -0.035, ağız -0.045..-0.07 (köşe x 0.023), çene -0.097, göz dış köşesi x 0.071
		vec3 ea = (eye_c_r + eye_c_l) * 0.5;
		float u = max(abs(eye_c_r.x - eye_c_l.x) * 0.5, 0.02) / 0.042;
		float ax = abs(lp.x - ea.x) / u;
		float ay = (lp.y - ea.y) / u;
		float ln = 0.0;
		float sh = 0.0;
		if (lp.z > ea.z - 0.06) {
			float k1 = smoothstep(0.05, 0.3, age_lines);   // burun-ağız çizgisi
			float k2 = smoothstep(0.2, 0.5, age_lines);    // göz altı torbası, ağız köşesi
			float k3 = smoothstep(0.4, 0.7, age_lines);    // alın, kaş arası, kaz ayağı
			float k4 = smoothstep(0.6, 0.95, age_lines);   // ikinci çizgiler, derin gölge
			// burun kanadından ağız köşesinin dışına inen kavis
			if (ay < -0.026 && ay > -0.074) {
				float t = (-0.026 - ay) / 0.048;
				float xc = 0.021 + t * 0.016 + sin(t * 3.1416) * 0.004;
				float w = 0.0016 * (1.0 - t * 0.5);
				ln = max(ln, k1 * (1.0 - smoothstep(w * 0.4, w, abs(ax - xc))) * smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.8, 1.0, t)));
				sh = max(sh, k2 * 0.5 * (1.0 - smoothstep(0.0, 0.006, ax - xc)) * step(xc, ax + 0.0001) * smoothstep(0.1, 0.4, t) * (1.0 - smoothstep(0.7, 1.0, t)));
			}
			// göz altı torbası: iki yay
			float dx = ax - 0.043;
			if (abs(dx) < 0.026) {
				float fade = 1.0 - smoothstep(0.014, 0.026, abs(dx));
				float y1 = -0.0235 + dx * dx * 10.0 - dx * 0.08;
				ln = max(ln, k2 * fade * (1.0 - smoothstep(0.0005, 0.0012, abs(ay - y1))));
				ln = max(ln, k4 * 0.7 * fade * (1.0 - smoothstep(0.0005, 0.0011, abs(ay - (y1 - 0.0075)))));
				sh = max(sh, k2 * 0.35 * fade * smoothstep(0.003, 0.0, abs(ay - y1 + 0.003)));
			}
			// kaz ayağı: göz dış köşesinden yelpaze üç çizgi
			vec2 rc = vec2(ax - 0.071, ay + 0.002);
			float rl = length(rc);
			if (rc.x > 0.0 && rl > 0.003 && rl < 0.02) {
				float an = atan(rc.y, rc.x);
				float fan = 0.0;
				for (int i = -1; i <= 1; i++) {
					float d = abs(an - float(i) * 0.42 + rl * 4.0 * float(i)) * rl;
					fan = max(fan, 1.0 - smoothstep(0.0004, 0.001, d));
				}
				ln = max(ln, k3 * fan * (1.0 - smoothstep(0.012, 0.02, rl)));
			}
			// alın: üç dalgalı yatay çizgi
			if (ay > 0.05 && ay < 0.092 && ax < 0.065) {
				float wob = sin(ax * 95.0 + 1.3) * 0.0012 + ax * ax * 1.8;
				float fl = 0.0;
				for (int i = 0; i < 3; i++) {
					float yl = 0.058 + float(i) * 0.0105 + wob;
					float kk = i == 1 ? k3 : k4;
					fl = max(fl, kk * (1.0 - smoothstep(0.0005, 0.0012, abs(ay - yl))));
				}
				ln = max(ln, fl * (1.0 - smoothstep(0.045, 0.065, ax)));
			}
			// kaş arası çatık çizgiler
			if (ay > 0.022 && ay < 0.046 && ax < 0.012) {
				float gx = abs(ax - 0.006 - (ay - 0.022) * 0.08);
				ln = max(ln, k3 * 0.85 * (1.0 - smoothstep(0.0004, 0.001, gx)) * smoothstep(0.022, 0.028, ay) * (1.0 - smoothstep(0.04, 0.046, ay)));
			}
			// ağız köşesinden çeneye inen çizgi
			if (ay < -0.064 && ay > -0.09) {
				float t2 = (-0.064 - ay) / 0.026;
				float xm = 0.025 + t2 * 0.004;
				ln = max(ln, k2 * 0.8 * (1.0 - smoothstep(0.0004, 0.0011, abs(ax - xm))) * (1.0 - smoothstep(0.7, 1.0, t2)));
			}
			// göz çukuru / şakak: hafif çökük gölge
			float so = length(vec2((ax - 0.05) * 0.8, ay + 0.004));
			sh = max(sh, k4 * 0.4 * (1.0 - smoothstep(0.02, 0.036, so)) * smoothstep(0.014, 0.024, so));
		}
		c = mix(c, c * vec3(0.84, 0.76, 0.74), clamp(sh, 0.0, 1.0));
		c = mix(c, c * vec3(0.58, 0.45, 0.43), clamp(ln, 0.0, 1.0) * 0.85);
	}
	if (beast_face > 0) {
		vec3 eb = (eye_c_r + eye_c_l) * 0.5;
		float bx = abs(lp.x - eb.x);
		float by = lp.y - eb.y;
		if (lp.z > eb.z - 0.05) {
			for (int k = 0; k < 3; k++) {
				float y0 = -0.021 - float(k) * 0.0085 - (bx - 0.03) * (float(k) - 1.0) * 0.22;
				float th = (beast_face == 2 ? 0.0027 : 0.0021) * (1.0 - smoothstep(0.03, 0.066, bx) * 0.6);
				if (bx > 0.03 && bx < 0.066 && abs(by - y0) < th) c = mix(c, vec3(0.08, 0.05, 0.05), 0.9);
			}
			// Baryon: göz çevresi halkası denendi; göz merkezi her yüz örgüsünde doğru gelmediği için kaldırıldı (yalnız kalın çizgiler)
		}
	}
	if (seal_marks > 0.0) {
		vec3 ec = (eye_c_r + eye_c_l) * 0.5;
		vec2 dd = vec2(lp.x - ec.x, lp.y - (ec.y + 0.055));
		float ax = abs(lp.x - ec.x);
		float yy = lp.y - ec.y;
		if (abs(dd.x) + abs(dd.y) < 0.011 && lp.z > ec.z - 0.03) c = vec3(0.55, 0.15, 0.7);
		else if (ax > 0.012 && ax < 0.065 && yy < -0.014 && yy > -0.075 && lp.z > ec.z - 0.045) {
			float w = sin((yy + ax * 0.9) * 240.0);
			if (abs(w) < 0.28) c = mix(c, vec3(0.08, 0.04, 0.1), 0.9 * seal_marks);
		} else if (ax < 0.07 && yy > 0.02 && yy < 0.09 && lp.z > ec.z - 0.03) {
			float w2 = sin(ax * 260.0 + yy * 120.0);
			if (abs(w2) < 0.2) c = mix(c, vec3(0.08, 0.04, 0.1), 0.85 * seal_marks);
		}
	}
	ALBEDO = mix(c, vec3(1.0), hit_flash);
	ROUGHNESS = 1.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = rim * rim_amount * 0.3 * ALBEDO * mix(1.0, 0.4, g_night) * mix(1.0, 0.025, g_dark_night) + vec3(hit_flash) * 0.6;
	// bozuk piksel güvenliği: geçersiz (NaN / sonsuz) renk ya da sıfır normal ekran efektlerinde (ortam gölgesi, bulanıklık) siyah karelere büyür
	if (any(isnan(ALBEDO)) || any(isinf(ALBEDO))) ALBEDO = vec3(0.4);
	if (any(isnan(EMISSION)) || any(isinf(EMISSION))) EMISSION = vec3(0.0);
	if (!(dot(NORMAL, NORMAL) > 1e-8)) NORMAL = vec3(0.0, 0.0, 1.0);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float t = smoothstep(-0.02, 0.06, ndl);
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 shade = mix(vec3(shade_floor, shade_floor * 1.02, shade_floor * 1.18) * mix(1.0, g_shade, 0.6), vec3(1.0), t * ATTENUATION);
		DIFFUSE_LIGHT += LIGHT_COLOR * shade / PI;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * (0.35 + 0.65 * t) * ATTENUATION / PI;
	}
}
