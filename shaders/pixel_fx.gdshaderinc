// Pixel-snap chung cho VFX shader (docs/art_style.md luật 5): bám lưới 0.045 m/px như sprite,
// và ít màu (bậc rõ, không chuyển mượt).
// Dùng trong fragment():  vec2 uv = px_snap(UV, VERTEX);   ...   a = px_step(a);
// VERTEX trong fragment là toạ độ view-space (mét), nên tự suy ra cỡ thật của mesh từ đạo hàm,
// không cần script truyền kích thước.

/** Mét trên 1 pixel (chef = 0.045). 0 = tắt (mặc định: VFX kiểu HD-2D mịn, phát sáng) */
uniform float px_m = 0.0;
/** Số bậc độ sáng / độ mờ (ít màu) */
uniform float px_levels = 4.0;

// Lượng tử UV về tâm ô pixel. Mesh phẳng ánh xạ UV tuyến tính nên cỡ (mét / 1 đơn vị UV) là hằng.
vec2 px_snap(vec2 uv, vec3 vpos) {
	if (px_m <= 0.0) {
		return uv;
	}
	vec2 du = dFdx(uv);
	vec2 dv = dFdy(uv);
	vec3 wx = dFdx(vpos);
	vec3 wy = dFdy(vpos);
	float det = du.x * dv.y - du.y * dv.x;
	if (abs(det) < 1e-12) {
		return uv;
	}
	float su = length(wx * dv.y - wy * du.y) / abs(det);
	float sv = length(wy * du.x - wx * dv.x) / abs(det);
	vec2 n = max(round(vec2(su, sv) / px_m), vec2(1.0));
	return (floor(uv * n) + 0.5) / n;
}

// Bậc thang cho mặt nạ / độ mờ: 0..1 -> px_levels bậc (0 giữ là 0)
float px_step(float v) {
	if (px_m <= 0.0 || px_levels <= 0.0) {
		return v;
	}
	return floor(clamp(v, 0.0, 1.0) * px_levels + 0.25) / px_levels;
}

// Dải màu cứng: t 0..1 chọn 1 trong 3 màu (tối, giữa, sáng) thay vì mix mượt
vec3 px_band(vec3 lo, vec3 mid, vec3 hi, float t) {
	if (px_m <= 0.0) {
		return t < 0.5 ? mix(lo, mid, t * 2.0) : mix(mid, hi, t * 2.0 - 1.0);
	}
	return t < 0.34 ? lo : (t < 0.72 ? mid : hi);
}
