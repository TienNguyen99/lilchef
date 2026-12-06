// Lượt vẽ thứ hai (next_pass) cho nhân vật người chơi: dùng phép thử độ sâu đảo ngược
// (depth_test_inverted) nên CHỈ vẽ ở những pixel nhân vật đang bị vật khác che.
// Nhờ vậy người chơi luôn thấy bóng viền nhân vật giữa biển quái.
shader_type spatial;
render_mode unshaded, depth_test_inverted, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform vec4 color : source_color = vec4(1.0, 0.85, 0.35, 0.7);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
// vật che phải ở trước nhân vật ít nhất chừng này (m): đồ đeo sát người (vũ khí sau lưng) không bật bóng viền
uniform float min_gap = 0.3;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec4 t = texture(sprite_texture, UV);
	if (t.a < 0.5) {
		discard;
	}
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float occ = -v.z / v.w;
	if (-VERTEX.z - occ < min_gap) {
		discard;
	}
	ALBEDO = color.rgb * 1.5;
	ALPHA = color.a;
}
