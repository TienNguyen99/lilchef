// Đồ rơi dưới đất: billboard tự sáng + viền trắng 1 pixel art quanh hình (dễ thấy giữa đám quái).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform vec2 tex_size = vec2(32.0, 32.0);
uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 tint : source_color = vec4(1.0);

varying float pad_scale;

void vertex() {
	// nới quad thêm 1 pixel mỗi bên để viền không bị cắt ở mép texture
	vec2 s = (tex_size + 2.0) / tex_size;
	VERTEX.xy *= s;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

float a_at(vec2 uv) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return 0.0;
	return texture(sprite_texture, uv).a;
}

void fragment() {
	vec2 s = (tex_size + 2.0) / tex_size;
	vec2 uv = (UV - 0.5) * s + 0.5;
	vec2 px = 1.0 / tex_size;
	vec4 c = (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) ? vec4(0.0) : texture(sprite_texture, uv);
	if (c.a > 0.5) {
		ALBEDO = c.rgb * tint.rgb;
		ALPHA = 1.0;
	} else {
		float n = max(max(a_at(uv + vec2(px.x, 0.0)), a_at(uv - vec2(px.x, 0.0))),
				max(a_at(uv + vec2(0.0, px.y)), a_at(uv - vec2(0.0, px.y))));
		if (n < 0.5) discard;
		ALBEDO = outline_color.rgb;
		ALPHA = 1.0;
	}
}
