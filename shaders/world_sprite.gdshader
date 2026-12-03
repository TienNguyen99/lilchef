// Vật đứng trên đất (nhà, cây, bụi, giếng, đèn...): billboard pixel, NHẬN bóng đổ thật.
// - Hình vẽ quay về camera, nhưng ánh sáng/bóng được tính trên mặt phẳng ĐỨNG qua chân vật
//   (LIGHT_VERTEX), trùng với tấm bóng của SpriteShadows -> bóng cây rơi đúng lên tường nhà,
//   chef bước vào bóng nhà thì tối đi, và sprite không tự đổ bóng lên chính nó.
// - Chiếu phẳng (không N·L) để giữ màu pixel; đèn đuốc/đèn lồng vẫn soi sáng ban đêm.
// SpriteShadows tự gắn material này cho mọi Sprite3D billboard chưa có material.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
// phần tự sáng, để vùng bóng không đen kịt
uniform float self_light : hint_range(0.0, 1.0) = 0.32;
// độ sáng thêm khi đứng dưới nắng
uniform float sun_gain : hint_range(0.0, 2.0) = 0.62;
// độ sáng thêm từ đèn điểm (đuốc, đèn lồng)
uniform float lamp_gain : hint_range(0.0, 2.0) = 0.8;
// đẩy điểm tính bóng về phía camera/nắng (m) để không tự che chính mình
uniform float self_shadow_nudge = 0.08;

global uniform vec3 sun_dir_h;
varying vec3 v_light_world;

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	// điểm tương ứng trên mặt phẳng đứng (hướng thế giới, như tấm bóng)
	// mặt phẳng đứng quay về phía mặt trời (giống tấm bóng), đẩy nhẹ về phía nắng
	vec3 t = vec3(-sun_dir_h.z, 0.0, sun_dir_h.x);
	v_light_world = MODEL_MATRIX[3].xyz + t * VERTEX.x * sc.x + vec3(0.0, VERTEX.y * sc.y, 0.0) - sun_dir_h * self_shadow_nudge;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(sc.x, 0.0, 0.0, 0.0), vec4(0.0, sc.y, 0.0, 0.0),
			vec4(0.0, 0.0, sc.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec4 tex = texture(sprite_texture, UV) * COLOR;
	if (tex.a < alpha_cut) {
		discard;
	}
	ALBEDO = tex.rgb;
	EMISSION = tex.rgb * self_light;
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(v_light_world, 1.0)).xyz;
}

void light() {
	float g = LIGHT_IS_DIRECTIONAL ? sun_gain : lamp_gain;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * g;
}
