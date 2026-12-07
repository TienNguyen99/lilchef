// Cột xoáy / vòm sóng 3D kiểu pixel cho màn lên món (Thực Đơn).
// Dùng trên CylinderMesh (cột) hoặc SphereMesh đặt tâm ở mặt đất (vòm: nửa dưới bị nền che).
// Ô pixel tính theo mét thật (0.036 m/px) quanh thân mesh nên nở ra vẫn giữ mật độ pixel, không phóng to hạt.
// Hình = dải lửa/khói liền khối (nhiễu mượt kéo dọc, không chấm ngẫu nhiên từng pixel), cuộn lên + xoắn,
// xói mòn theo t (AnimationPlayer chạy t 0 -> 1 bước 1/12 s).
// Màu: 4 tông cùng họ (sáng -> chính -> bóng -> viền), lõi sáng ở chân, ngọn ngả sang tông bóng,
// mặt sau (phía trong cột) tối hơn một bậc để đọc ra khối.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

instance uniform float t = 0.0;
instance uniform float seed = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 col_core : source_color = vec4(1.0);
uniform vec4 col_a : source_color = vec4(0.996, 0.682, 0.204, 1.0);
uniform vec4 col_s : source_color = vec4(0.969, 0.463, 0.133, 1.0);
uniform vec4 col_b : source_color = vec4(0.894, 0.231, 0.267, 1.0);
/** bán kính mesh (m) */
uniform float radius = 1.0;
/** chiều cao phần nhìn thấy (m) */
uniform float height = 3.0;
/** y cục bộ của chân (cột: -height/2, vòm: 0) */
uniform float base = 0.0;
/** tỉ lệ cỡ lúc t = 0 (vòm nở ra); 1 = giữ nguyên */
uniform float grow0 = 1.0;
/** thời gian (theo t) để cột vọt lên tới đỉnh */
uniform float shoot = 0.2;
/** số vòng xoắn từ chân lên đỉnh */
uniform float twist = 0.5;
/** quãng cuộn lên trong cả màn */
uniform float rise = 4.0;
/** độ kín lúc đầu (0..1) */
uniform float density = 0.55;
/** số dải quanh thân */
uniform float bands = 6.0;
/** cắt phần trên (theo chiều cao chuẩn hoá): vòm < 1 thành bức tường cong nở ra */
uniform float top_cut = 1.0;
/** giữ nguyên hình tới mốc t này rồi mới xói mòn (cột sống lâu, lốc xoáy) */
uniform float hold = 0.0;
/** số vòng quay quanh trục trong cả màn (lốc xoáy) */
uniform float spin = 0.0;

const float PX = 0.036;
varying vec3 lp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
// nhiễu giá trị tuần hoàn theo x (chu kỳ per) -> liền quanh thân, không có đường nối
float hp(vec2 i, float per) {
	return hash(vec2(mod(i.x, per), i.y) + seed);
}
float pnoise(vec2 p, float per) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hp(i, per), hp(i + vec2(1, 0), per), f.x),
			mix(hp(i + vec2(0, 1), per), hp(i + vec2(1, 1), per), f.x), f.y);
}
float grow(float tt) {
	return mix(grow0, 1.0, 1.0 - pow(1.0 - clamp(tt, 0.0, 1.0), 3.0));
}
// mật độ dải tại ô (u: 0..1 quanh thân, y: mét) -> dùng lại cho ô bên cạnh để vẽ viền 1 pixel
float field(float u, float y, float hc) {
	vec2 p = vec2((u + hc * twist + t * spin) * bands, y * 0.9 - t * rise);
	return pnoise(p, bands) * 0.8 + pnoise(p * 2.0 + 13.0, bands * 2.0) * 0.2;
}

void vertex() {
	vec3 b = vec3(0.0, base, 0.0);
	lp = VERTEX;
	VERTEX = (VERTEX - b) * grow(t) + b;   // nở quanh chân, ô pixel vẫn tính theo mét
}

void fragment() {
	if (t >= 1.0) {
		discard;
	}
	float k = grow(t);
	float ang = atan(lp.x, lp.z) / TAU + 0.5;
	float uc = max(8.0, round(TAU * length(lp.xz) * k / PX));   // nón: mỗi hàng đúng chu vi của nó
	float h = (lp.y - base) * k;
	vec2 cell = vec2(floor(ang * uc), floor(h / PX));
	float u = cell.x / uc;
	float y = cell.y * PX;
	float hc = y / (height * k);
	// cột vọt lên: đỉnh chạy từ chân tới ngọn trong shoot
	if (h < 0.0 || hc > top_cut || hc > clamp(t / max(shoot, 0.001), 0.06, 1.0)) {
		discard;
	}
	float te = max(t - hold, 0.0) / max(1.0 - hold, 0.001);
	float th = mix(1.0 - density, 1.02, pow(te, 1.6)) + hc * hc * 0.4;
	float n = field(u, y, hc);
	if (n < th) {
		discard;
	}
	// viền 1 pixel: ô kề bên (trái/phải/trên/dưới) rơi ra ngoài dải
	float du = 1.0 / uc;
	float edge = min(min(field(u - du, y, hc), field(u + du, y, hc)),
			min(field(u, y + PX, hc), field(u, y - PX, hc)));
	// bậc màu: sâu trong dải + gần chân = sáng; ngọn = bóng; mặt sau tối hơn một bậc
	float v = (n - th) * 4.0 - hc * 0.9 + (FRONT_FACING ? 0.0 : -0.45);
	vec3 c;
	if (edge < th) {
		c = col_b.rgb;
	} else if (v > 0.55) {
		c = col_core.rgb;
	} else if (v > 0.05) {
		c = col_a.rgb * tint.rgb;
	} else if (v > -0.45) {
		c = col_s.rgb * tint.rgb;
	} else {
		c = col_b.rgb;
	}
	ALBEDO = c;
}
