// Hình bờ hồ tự nhiên (méo, nhiều thùy) thay cho hình tròn. d = UV - 0.5 (UV 0..1 của PlaneMesh).
// Trả về r: < 1 là trong hồ. tools/gen_life.py có hàm Python giống hệt để dựng va chạm.
uniform float shape_amp : hint_range(0.0, 0.6) = 0.0;
uniform float shape_seed = 0.0;

float blob_radius(vec2 d) {
	float a = atan(d.y, d.x);
	float s = 0.5 + 0.5 * (0.5 * sin(2.0 * a + shape_seed) + 0.3 * sin(3.0 * a + 1.7 * shape_seed) + 0.2 * sin(5.0 * a + 2.3 * shape_seed));
	return 1.0 - shape_amp * s;
}

float blob_r(vec2 d) {
	return length(d) * 2.0 / blob_radius(d);
}
