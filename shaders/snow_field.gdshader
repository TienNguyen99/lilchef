// Lớp tuyết phủ kín sân làng (mùa đông). Bám lưới pixel 0.045 m như sprite.
// trail (kênh R): 0 = tuyết nguyên, 1 = đã bị cày thành rãnh. Rãnh tối + lún, mép rãnh có gờ tuyết dồn lên
// (sáng phía trên-trái, bóng phía dưới-phải).
shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D trail : filter_linear, repeat_disable;
uniform vec4 area = vec4(-35.0, -25.0, 70.0, 50.0);   // x0, z0, rộng, sâu (mét)
uniform float px_m = 0.045;
uniform vec3 snow_hi : source_color = vec3(0.84, 0.86, 0.9);
uniform vec3 snow_lo : source_color = vec3(0.68, 0.73, 0.82);
uniform vec3 track : source_color = vec3(0.52, 0.57, 0.68);
uniform vec3 track_deep : source_color = vec3(0.42, 0.42, 0.47);

varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float tr(vec2 w) {
	return texture(trail, (w - area.xy) / area.zw).r;
}

void fragment() {
	vec2 w = (floor(wpos.xz / px_m) + 0.5) * px_m;
	// tuyết nguyên: loang nhẹ + lấp lánh thưa
	float n = vnoise(w * 0.35) * 0.6 + vnoise(w * 1.7) * 0.4;
	vec3 col = mix(snow_lo, snow_hi, smoothstep(0.25, 0.75, n));
	float g = hash(floor(w / px_m));
	if (g > 0.996) {
		col = vec3(0.98, 0.99, 1.0);
	}
	// rãnh: lượng tử 3 bậc cho hợp pixel
	float t = tr(w);
	float e = 0.32;   // bước lấy mẫu để tìm mép (mét)
	float lit = tr(w + vec2(-e, -e)) - tr(w + vec2(e, e));   // > 0: mép phía dưới-phải (khuất), < 0: mép trên-trái
	float tq = floor(t * 3.0 + 0.3) / 3.0;
	if (tq > 0.0) {
		col = mix(track, track_deep, clamp((tq - 0.34) * 1.5, 0.0, 1.0));
		col *= 0.92 + 0.08 * vnoise(w * 3.0);
	} else if (t > 0.04) {
		// gờ tuyết dồn quanh rãnh
		col = snow_hi * 1.07;
	}
	if (abs(lit) > 0.12 && tq < 0.67) {
		col *= lit > 0.0 ? 0.86 : 1.06;
	}
	ALBEDO = col;
	ROUGHNESS = 0.95;
}
