// Shader cho cả đàn quái vẽ bằng MultiMesh (một lần vẽ cho hàng trăm con).
// Mỗi con gửi INSTANCE_CUSTOM = (khung hình, nháy trắng, lật ngang, tan biến).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform vec2 frames = vec2(4.0, 4.0);
uniform float lit_amount : hint_range(0.0, 1.0) = 0.55;
uniform vec4 dissolve_edge : source_color = vec4(1.0, 0.55, 0.15, 1.0);

varying vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
	// quay mặt về camera nhưng giữ độ to của từng con (boss x3.2, tinh anh x1.7)
	// (ngang và dọc riêng: quái Cán Dẹt bẹp xuống như bánh kếp)
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sy, INV_VIEW_MATRIX[2] * sx, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float f = floor(custom.x + 0.5);
	vec2 cell = vec2(mod(f, frames.x), floor(f / frames.x));
	vec2 uv = UV;
	if (custom.z > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	uv = (uv + cell) / frames;
	vec4 tex = texture(sprite_texture, uv);
	vec2 tex_size = vec2(textureSize(sprite_texture, 0));
	float n = hash(floor(uv * tex_size));
	if (tex.a < 0.5 || n < custom.w) {
		discard;
	}
	// COLOR = màu từng con (trạng thái), nhân vào màu sprite
	vec3 col = mix(tex.rgb * COLOR.rgb, vec3(1.0), custom.y);
	float edge = step(n, custom.w + 0.12) * step(0.001, custom.w);
	col = mix(col, dissolve_edge.rgb, edge);
	ALBEDO = col * lit_amount;
	EMISSION = col * (1.0 - lit_amount) + vec3(custom.y * 1.5) + dissolve_edge.rgb * edge * 4.0;
}
