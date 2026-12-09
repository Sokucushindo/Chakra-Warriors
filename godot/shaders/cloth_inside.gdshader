shader_type spatial;
render_mode cull_front, diffuse_toon, specular_disabled;
global uniform float g_shade;
// elle kıyafetin İÇ yüzü (yalnız arka yüzler): yaka / kol ağzından bakınca kumaşın içi görünür, arkasındaki gök / yer görünmez
uniform vec3 in_col = vec3(-1.0);   // boyalı kıyafette tek iç renk; yoksa köşe rengi
uniform vec3 skin0 = vec3(0.9, 0.72, 0.58);
// iç yüz kameradan 2.5 cm geriye: yalnız açıklıktan (yaka / yen ağzı) içeri bakınca görünür; ön yüzle çakışan / ters sarımlı
// parçalarda kumaşın önüne gri leke olarak çıkmaz (2026-12-09: kol inceltmesinden sonra beyaz kollarda gri levha)
void vertex() {
	vec3 wv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * (normalize(wv - CAMERA_POSITION_WORLD) * 0.025);
}   // kıyafetin kurulduğu sabit ten: ten kabuğunun içi çizilmez (altında beden var)
void fragment() {
	if (distance(COLOR.rgb, skin0) < 0.06) discard;
	// ışıktan etkilenir (eskiden ışıksızdı: gölgede / karanlık odada omuzda açık renk yama gibi parlıyordu); kumaşın gölgedeki
	// tonunda çizilir, boşluk kumaşın kıvrım gölgesi gibi okunur
	vec3 c = in_col.r >= 0.0 ? in_col / 0.7 : COLOR.rgb;
	ALBEDO = c * 0.85;
	ROUGHNESS = 0.9;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR * vec3(0.29, 0.31, 0.43) * g_shade / PI;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * 0.35 * ATTENUATION / PI;
	}
}
