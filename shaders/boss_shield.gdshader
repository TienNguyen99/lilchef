// Khiên boss: bong bóng lục giác pixel quanh boss. Viền sáng theo góc nhìn (fresnel, chia nấc),
// vết nứt lan ra khi khiên yếu (crack 0..1), chớp trắng khi trúng đòn (flash), mờ dần khi bật / vỡ (fade).
// Màu theo cách phá (tint): người chơi nhìn màu đoán được cần dùng gì.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float pixels = 48.0;   // số "pixel" quanh vòng tròn: khớp mật độ pixel art
uniform float spin = 0.05;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 res = vec2(pixels * 2.0, pixels);
	vec2 uv = floor((UV + vec2(TIME * spin, 0.0)) * res) / res;
	float fres = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	fres = floor(fres * 4.0) / 4.0;                       // 4 nấc, không chuyển mượt
	// lưới lục giác
	vec2 g = uv * vec2(28.0, 14.0);
	vec2 r = vec2(1.0, 1.732);
	vec2 h = r * 0.5;
	vec2 a = mod(g, r) - h;
	vec2 b = mod(g - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float edge = step(0.4, length(gv));
	// vết nứt: đường đồng mức của nhiễu, chỉ hiện ở ô đã "vỡ" (tỉ lệ = crack)
	float n = vnoise(uv * vec2(14.0, 7.0));
	float line = step(abs(n - 0.5), 0.03 + 0.03 * crack) * step(hash(floor(uv * vec2(10.0, 5.0))), crack);
	vec3 col = mix(tint.rgb, rim.rgb, fres);
	float al = 0.02 + fres * 0.7 + edge * fres * 0.5 * (1.0 - crack * 0.5);
	col = mix(col, rim.rgb, line);
	al = max(al, line);
	col = mix(col, vec3(1.0), flash);
	ALBEDO = col;
	ALPHA = clamp(al + flash * 0.3, 0.0, 1.0) * fade;
}
