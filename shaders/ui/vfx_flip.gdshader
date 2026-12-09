shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// Hiệu ứng pixel PixelLab chạy từng khung (flipbook) + đổi màu theo vị + phát sáng + tan dần từng điểm ảnh.
// sheet: dải ngang `frames` khung. t: 0 -> 1 trong đời hiệu ứng.
uniform sampler2D sheet : source_color, filter_nearest;
uniform float frames = 8.0;
uniform float t = 0.0;
uniform vec2 texels = vec2(96.0, 96.0);   // cỡ một khung (px) để tan theo đúng ô pixel
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.0;          // 0 = màu gốc, 1 = nhuộm hẳn theo tint (giữ độ sáng)
uniform float glow = 1.3;                 // >1: sáng hơn, dính bloom
uniform float billboard = 1.0;
uniform float rot = 0.0;                  // xoay trên màn hình (billboard)
uniform float flip_v = 0.0;
uniform float flip_h = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	if (billboard > 0.5) {
		float c = cos(rot), s = sin(rot);
		VERTEX.xy = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy;
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec2 uv = UV;
	if (flip_v > 0.5) uv.y = 1.0 - uv.y;
	if (flip_h > 0.5) uv.x = 1.0 - uv.x;
	float f = min(floor(t * frames), frames - 1.0);
	vec4 c = texture(sheet, vec2((uv.x + f) / frames, uv.y));
	float lum = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	vec3 col = mix(c.rgb, tint.rgb * (0.35 + lum * 1.1), tint_amount);
	// tan dần ở 30% cuối: từng ô pixel biến mất theo nhiễu
	float fade = smoothstep(0.7, 1.0, t);
	float n = hash(floor(uv * texels));
	ALBEDO = col * glow;
	ALPHA = c.a * step(fade, n);
}
