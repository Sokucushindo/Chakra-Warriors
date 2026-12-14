// Oyuncu çevresinde çimen: yükseklik/renk araziden, biyoma göre gizlenir, rüzgarla sallanır.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_toon, specular_disabled;

#include "res://shaders/world_height.gdshaderinc"
global uniform float g_shade;   // güneş gölgesinin koyuluğu: gündüz < 1 (gölge tabanı kısılır), akşam / gece 1
uniform sampler2D albedo_map : source_color, filter_linear, repeat_disable;
uniform sampler2D road_tex : filter_linear, repeat_disable;
uniform vec4 road_rect;
uniform vec4 villages[16];
uniform int village_count = 0;
uniform vec3 player_pos;
global uniform vec4 push0;   // oyuncu + yakındaki dövüşçüler (xyz konum, w yarıçap): çimen dışa yatar
global uniform vec4 push1;
global uniform vec4 push2;
global uniform vec4 push3;
uniform float radius = 58.0;

varying float tip;
varying vec3 base_col;
varying float fade;
varying vec3 wnrm;   // yaprak yüzü (dünya): güneşe dönük açık, sırtı koyu (hepsi aynı ışığı alıyordu: zemine yapıştırılmış gibi)

float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }   // sinüssüz: büyük koordinatta bloklaşmaz
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 4; i++) { s += vnoise(p) * a; p *= 2.07; a *= 0.5; } return s; }

void vertex() {
	vec2 uv = (VERTEX.xz - world_rect.xy) / world_rect.zw;
	// köke göre ofset: bu tutamın kökü (örnek noktası) = model merkezi
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 ruv = (root.xz - world_rect.xy) / world_rect.zw;
	// dünyaya sabit rastgelelik: ızgara hücresi -> kayma, dönüş, boy (oyuncu yürürken çimen yerinden oynamasın)
	vec2 cell = floor(root.xz / 0.6 + 0.5);
	vec2 jit = vec2(hash(cell + 1.7), hash(cell + 9.3)) - 0.5;
	float ang = hash(cell + 4.1) * 6.2832;
	float hs = 0.7 + hash(cell + 2.9) * 0.6;
	float hv = 0.8 + hash(cell + 6.6) * 0.6;
	vec3 root0 = root;
	root.xz += jit * 0.6;
	// yarıçap dışı tutam: tek noktaya çöker, arazi / biyom / yol / itme hesabı yapılmaz
	float d = distance(root.xz, player_pos.xz);
	if (d >= radius) {
		VERTEX = root;
		tip = 0.0;
		fade = 0.0;
		base_col = vec3(0.0);
		wnrm = vec3(0.0, 1.0, 0.0);
	} else {
	float h = world_height(root.xz);
	vec4 bio = wh_bilin(biome_map, root.xz);
	ivec2 bc = clamp(ivec2((root.xz - world_rect.xy) / macro_res), ivec2(0), ivec2(macro_size) - 1);
	int b = int(texelFetch(biome_map, bc, 0).r * 255.0 + 0.5);
	for (int i = 0; i < village_count; i++) {
		if (length(root.xz - villages[i].xy) < villages[i].z * 0.95) { b = int(villages[i].w); }
	}
	vec2 rr = (root.xz - road_rect.xy) / max(road_rect.z, 1.0);
	bool inr = road_rect.z > 0.0 && rr.x > 0.0 && rr.y > 0.0 && rr.x < 1.0 && rr.y < 1.0;
	float rR = inr ? texture(road_tex, rr).r : bio.g;
	float rG = inr ? texture(road_tex, rr).g : 0.0;
	// toprak yol kenarı arazi ile AYNI düzensiz eşikte (çimen yolun dalgalı kenarına otursun, hafifçe üstüne taşsın)
	float ew = vnoise(root.xz * 0.07) * 0.55 + vnoise(root.xz * 0.3) * 0.3 + vnoise(root.xz * 1.3) * 0.15;
	float road = max(step(0.5, rR + (ew - 0.5) * 0.6), step(0.2, rG - rR));   // G-R: yalnız maske (ev tabanı, meydan)
	// 2 orman 4 yağmur 6 pirinç 7 çimen 9 dağ 10 bataklık 11 köy
	float ok = (b == 2 || b == 4 || b == 6 || b == 7 || b == 10) ? 1.0 : (b == 9 ? 0.5 : 0.0);
	// köy içinde sadece duvar diplerinde/bahçelerde seyrek öbekler
	float tall = 1.0;
	if (b == 16) {   // Kusa: köyün her yeri otlu; dalgalı öbeklerde bel hizasına çıkan uzun çimen
		// toprak avlularda çimen yok (arazi gölgelendiricisiyle aynı maske), aralarda ot öbekleri
		float yd = vnoise(root.xz * 0.03) * 0.7 + vnoise(root.xz * 0.11) * 0.3;
		ok = 1.0 - smoothstep(0.53, 0.56, yd);
		float tz = vnoise(root.xz * 0.045) * 0.7 + vnoise(root.xz * 0.21) * 0.3;
		tall = 1.0 + smoothstep(0.48, 0.62, tz) * 1.9;
	}
	if (b == 11) ok = step(0.12, hash(floor(root.xz * 0.18)));   // köy: zeminin çoğu otlu, arada az açıklık   // köy: zeminin çoğu otlu (yollar hariç); arada küçük açıklıklar
	// 13 çöl köyü, 14 taş köy, 15 karlı köy: çimen yok
	ok *= 1.0 - road;                       // yol / maske
	ok *= 1.0 - step(0.5, bio.b);           // ıslak
	ok *= step(0.6, h);                     // su altı
	if (ok <= 0.0) {   // maskelenen tutam: eğim yoklaması (4 yükseklik okuması) ve rüzgâr yapılmaz
		VERTEX = vec3(root.x, h - 0.05, root.z);
		tip = 0.0;
		fade = 0.0;
		base_col = vec3(0.0);
		wnrm = vec3(0.0, 1.0, 0.0);
	} else {
	// uçurum yüzü / dik yamaç: çimen yok (2026-11-27, kullanıcı: "şu duvarda artık çimen çıkmasın"; Hokage Kayası yüzü)
	float slp = max(abs(world_height(root.xz + vec2(1.5, 0.0)) - world_height(root.xz - vec2(1.5, 0.0))),
		abs(world_height(root.xz + vec2(0.0, 1.5)) - world_height(root.xz - vec2(0.0, 1.5)))) / 3.0;
	ok *= 1.0 - smoothstep(0.75, 1.0, slp);
	float rnd = hash(floor(root.xz * 3.0));
	ok *= step(rnd, 0.985);   // seyrek boşluk (kesik kesik görünmesin)
	if (ok <= 0.0) {
		VERTEX = vec3(root.x, h - 0.05, root.z);
		tip = 0.0;
		fade = 0.0;
		base_col = vec3(0.0);
		wnrm = vec3(0.0, 1.0, 0.0);
	} else {
	fade = 1.0 - smoothstep(radius * 0.7, radius, d);
	float s = ok * fade * (0.8 + rnd * 0.45);
	tip = clamp(VERTEX.y - root.y, 0.0, 1.0);
	vec3 local = VERTEX - root0;
	local = vec3(local.x * cos(ang) - local.z * sin(ang), local.y, local.x * sin(ang) + local.z * cos(ang));
	local *= vec3(hs, hs * hv * tall, hs) * s;
	vec3 n0 = NORMAL;
	wnrm = normalize(vec3(n0.x * cos(ang) - n0.z * sin(ang), n0.y, n0.x * sin(ang) + n0.z * cos(ang)));
	// rüzgar
	// rüzgar: tarlada yavaşça ilerleyen esinti dalgası + çok hafif titreşim (sakin, abartısız)
	float wave = sin(TIME * 0.9 - dot(root.xz, vec2(0.12, 0.07))) * 0.5 + 0.5;
	float w = (0.05 + wave * wave * 0.2) + sin(TIME * 2.6 + root.x * 0.9 + root.z * 0.7) * 0.04;
	local.x += w * tip * tip;
	local.z += w * 0.6 * tip * tip;
	local.y -= w * w * tip * 0.6;   // eğilen uç biraz alçalsın (uzamasın)
	// içinden geçen dövüşçü: tutam dışa doğru yatar (ezilir), geçince rüzgârla doğrulur
	vec4 ps[4] = vec4[4](push0, push1, push2, push3);
	for (int i = 0; i < 4; i++) {
		vec2 dv = root.xz - ps[i].xz;
		if (ps[i].w <= 0.0 || abs(h - ps[i].y) > 2.5 || dot(dv, dv) >= ps[i].w * ps[i].w) {
			continue;
		}
		float dl = length(dv);
		float k = clamp(1.0 - dl / max(ps[i].w, 0.01), 0.0, 1.0) * step(abs(h - ps[i].y), 2.5);
		k *= k;
		local.xz += (dl > 0.001 ? dv / dl : vec2(0.0)) * k * 0.6 * tip;
		local.y -= k * 0.55 * tip * local.y;
	}
	VERTEX = vec3(root.x, h - 0.05, root.z) + local;
	base_col = texture(albedo_map, ruv).rgb;
	// tutam başına ton farkı (tek renk halı olmasın): açık-koyu + sarımsı / koyu yeşil
	float tv = hash(cell + 21.3), th = hash(cell + 33.1);
	base_col *= 0.86 + tv * 0.26;
	base_col *= mix(vec3(0.88, 1.03, 0.86), vec3(1.1, 1.04, 0.8), th);   // koyu doygun yeşil <-> sarımsı (mavimsi pay rengi grileştiriyordu)
	if (b == 16) {   // Kusa: boğuk zeytin (ref ep 431), parlak çimen değil
		float bl = dot(base_col, vec3(0.299, 0.587, 0.114));
		base_col = mix(vec3(bl), base_col, 0.62) * vec3(0.98, 0.95, 0.8);
	}
	}
	}
	}
}

void fragment() {
	// UV.y tabanda 1, gerçek uçta 0 (tip yüksekliği 0.45-0.75 m yaprakta erken doyuyordu): renk için gerçek yaprak ekseni
	float leaf_t = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 c = base_col * mix(0.52, 1.12, smoothstep(0.0, 0.78, leaf_t));   // dip koyu (temas gölgesi)
	float vein = 1.0 - 0.14 * (1.0 - smoothstep(0.0, 0.18, abs(UV.x - 0.5)));
	c *= vein;
	c = mix(c, c * vec3(1.10, 1.07, 0.88), smoothstep(0.72, 1.0, leaf_t) * 0.45);
	c = mix(c, c * vec3(1.03, 1.06, 0.92), leaf_t * 0.35);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	ALBEDO = max(mix(vec3(lum), c, 1.04), vec3(0.0));
	vec3 wn = FRONT_FACING ? wnrm : vec3(-wnrm.x, wnrm.y, -wnrm.z);   // arka yüz karşı yöne bakar, yukarı bileşeni aynı
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ROUGHNESS = 0.02;  // çizgi efekti için işaret
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) {
		// gölge zeminle aynı tonda (terrain.gdshader): gölgede mavimsi koyu, güneşte tam ışık
		float t = mix(0.62, 1.0, smoothstep(-0.25, 0.55, ndl));   // yüz yönüne göre: dönük açık, sırtı koyu (sarma: hiç kapkara olmaz)
		vec3 shade = mix(vec3(0.26, 0.4, 0.42) * g_shade * mix(0.8, 1.15, smoothstep(-0.25, 0.55, ndl)), vec3(1.0), t * ATTENUATION);   // gölgede de yüz yönü seçilsin
		DIFFUSE_LIGHT += LIGHT_COLOR * shade / PI;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * mix(0.4, 1.0, smoothstep(-0.25, 0.55, ndl)) * ATTENUATION / PI;
	}
}
