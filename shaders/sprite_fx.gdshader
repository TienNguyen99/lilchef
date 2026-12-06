// Shader cho mọi nhân vật pixel 2D đứng trong thế giới 3D (kiểu HD-2D).
// - Billboard luôn quay về camera, giữ scale node
// - Nửa nhận ánh sáng đèn đuốc, nửa tự phát sáng để không chìm trong bóng tối
// - Hit flash (nháy trắng khi trúng đòn), phát sáng theo màu, tan biến (dissolve) khi chết
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
// 0 = chỉ tự sáng (unshaded), 1 = hoàn toàn theo đèn
uniform float lit_amount : hint_range(0.0, 1.0) = 0.55;

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

uniform vec4 glow_color : source_color = vec4(1.0, 0.4, 0.2, 1.0);
uniform float glow_amount : hint_range(0.0, 8.0) = 0.0;
// nhịp đập của glow (0 = đứng yên)
uniform float glow_pulse_speed = 0.0;

uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_edge : source_color = vec4(1.0, 0.55, 0.15, 1.0);

global uniform vec3 sun_dir_h;
varying vec3 v_light_world;

void vertex() {
	// ánh sáng/bóng tính trên mặt phẳng đứng qua chân (trùng tấm bóng) -> không tự che mình
	vec3 t = normalize(vec3(MAIN_CAM_INV_VIEW_MATRIX[0].x, 0.0, MAIN_CAM_INV_VIEW_MATRIX[0].z));
	v_light_world = MODEL_MATRIX[3].xyz + t * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0) - sun_dir_h * 0.08;
	// Billboard đầy đủ, giữ scale (giống StandardMaterial3D billboard + keep scale)
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 tex = texture(sprite_texture, UV) * COLOR;
	// nhiễu theo từng pixel của sprite -> tan biến thành từng ô vuông pixel
	vec2 tex_size = vec2(textureSize(sprite_texture, 0));
	float n = hash(floor(UV * tex_size));
	if (tex.a < alpha_cut || n < dissolve) {
		discard;
	}
	vec3 col = mix(tex.rgb, flash_color.rgb, flash_amount);
	float edge = step(n, dissolve + 0.12) * step(0.001, dissolve);
	col = mix(col, dissolve_edge.rgb, edge);

	float pulse = glow_pulse_speed > 0.0 ? 0.6 + 0.4 * sin(TIME * glow_pulse_speed) : 1.0;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(v_light_world, 1.0)).xyz;
	ALBEDO = col * lit_amount;
	EMISSION = col * (1.0 - lit_amount)
			+ glow_color.rgb * glow_amount * pulse * tex.rgb
			+ flash_color.rgb * flash_amount * 1.5
			+ dissolve_edge.rgb * edge * 4.0;
}
