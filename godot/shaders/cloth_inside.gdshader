shader_type spatial;
render_mode cull_front, unshaded;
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
	vec3 c = in_col.r >= 0.0 ? in_col : COLOR.rgb * 0.42;
	ALBEDO = c;
}
