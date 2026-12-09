shader_type canvas_item;
// Ánh sáng phản chiếu trên mặt hồ: nắng lấp lánh (vệt sáng ngắn, dày hơn trong dải "đường nắng")
// + vệt sáng của đèn đuốc kéo dài xuống dưới đèn, rung rinh từng đoạn. Chỉ vẽ trong hình hồ (cùng công thức LakeShape).
uniform vec2 center = vec2(300.0, 200.0);
uniform vec2 radius = vec2(280.0, 150.0);
uniform float wobble = 0.08;
uniform float seed = 1.3;
uniform float anim_fps = 8.0;
uniform float sun_x = 0.65;          // vị trí đường nắng theo bề ngang hồ (0..1)
uniform vec4 sun_col : source_color = vec4(1.0, 0.98, 0.85, 1.0);
uniform vec4 lamp_col : source_color = vec4(1.0, 0.72, 0.35, 1.0);
uniform vec2 lamps[4];               // px trong ColorRect: vị trí chân đèn (ánh sáng in xuống dưới)
uniform int lamp_count = 0;
uniform float lamp_len = 70.0;
varying vec2 lp;

void vertex() { lp = VERTEX; }

float h21(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }

float shape_r(vec2 d) {
	float a = atan(d.y, d.x);
	float r = radius.x * radius.y / sqrt(pow(radius.y * cos(a), 2.0) + pow(radius.x * sin(a), 2.0));
	float w = 0.55 * sin(2.0 * a + seed) + 0.3 * sin(3.0 * a + 2.1 * seed) + 0.15 * sin(5.0 * a + 0.7 * seed);
	return r * (1.0 + wobble * w);
}

void fragment() {
	vec2 p = floor(lp) + 0.5;
	vec2 d = p - center;
	float dist = length(d) - shape_r(d);
	COLOR = vec4(0.0);
	bool inside = dist < -4.0;
	float t = floor(TIME * anim_fps) / anim_fps;
	// nắng: vệt ngang 2-4 px, bật tắt theo ô và thời gian; dày hơn gần đường nắng
	float sx = center.x + (sun_x - 0.5) * 2.0 * radius.x;
	float near_sun = exp(-pow((p.x - sx) / (radius.x * 0.18), 2.0));
	vec2 cell = floor(vec2(p.x / 5.0, p.y / 3.0));
	float k = h21(cell + floor(t * 1.5 + h21(cell) * 7.0) * 3.1);
	float thr = mix(0.995, 0.86, near_sun);
	if (inside && k > thr && mod(p.y, 3.0) < 1.0 && mod(p.x, 5.0) < 2.0 + floor(near_sun * 2.0)) {
		COLOR = vec4(sun_col.rgb, 0.9);
	}
	// đèn: cột sáng dưới mỗi đèn, hẹp dần, đứt đoạn, rung theo hàng
	for (int i = 0; i < 4; i++) {
		if (i >= lamp_count) { break; }
		vec2 l = lamps[i];
		float dy = p.y - l.y;
		if (dy < 0.0 || dy > lamp_len) { continue; }
		float w = mix(5.0, 1.5, dy / lamp_len);
		float sway = floor(sin(p.y * 0.55 + t * 5.0) * 1.5 + 0.5);
		float on = step(0.35, h21(vec2(floor(dy / 2.0), floor(t * 4.0) + float(i))));
		if (inside && abs(p.x - l.x - sway) < w && on > 0.5) {
			float a = 0.85 * (1.0 - dy / lamp_len);
			COLOR = mix(COLOR, vec4(lamp_col.rgb, 1.0), a);
			COLOR.a = max(COLOR.a, a);
		}
	}
}
