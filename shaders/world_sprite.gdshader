// Vật đứng trên đất (nhà, cây, bụi, giếng, đèn...): billboard pixel hòa vào cảnh 3D (kiểu HD-2D).
// - Bóng đổ thật: ánh sáng/bóng tính trên mặt phẳng ĐỨNG qua chân vật, ngang theo camera chính
//   (LIGHT_VERTEX), trùng tấm bóng của SpriteShadows -> không tự che mình, bóng cây rơi đúng lên nhà.
// - Khối: pháp tuyến giả dựng từ viền alpha (gồ lên như cái gối) -> mép phía nắng sáng viền,
//   phía kia tối dần, không còn phẳng như giấy dán.
// - Tiếp đất: tối dần ở chân (ambient occlusion theo độ cao).
// SpriteShadows tự gắn material này cho mọi Sprite3D billboard chưa có material.
shader_type spatial;
#include "res://shaders/cloud_shadow.gdshaderinc"
render_mode cull_disabled, specular_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
// phần tự sáng (thấp = ăn theo ánh sáng cảnh nhiều hơn)
uniform float self_light : hint_range(0.0, 1.0) = 0.12;
uniform float sun_gain : hint_range(0.0, 2.0) = 0.75;
uniform float lamp_gain : hint_range(0.0, 2.0) = 0.6;
// độ gồ của khối (0 = phẳng)
uniform float bulge : hint_range(0.0, 4.0) = 1.6;
// bán kính dò viền (texel)
uniform float edge_radius = 3.0;
// ánh sáng quấn quanh: phía khuất nắng còn bao nhiêu
uniform float wrap : hint_range(0.0, 1.0) = 0.45;
// AO ở chân: cao bao nhiêu mét thì hết tối, và tối bao nhiêu
uniform float ao_height = 0.45;
uniform float ao_strength : hint_range(0.0, 1.0) = 0.45;
uniform float self_shadow_nudge = 0.08;

global uniform vec3 sun_dir_h;
// 0 ngày .. 1 đêm (DayNight đặt)
global uniform float night_amount;
// pixel lửa/đèn (vàng cam sáng) tự phát sáng về đêm
uniform float night_glow = 2.2;
uniform float cloud_strength = 0.35;
// đung đưa theo gió (0 = đứng yên; cây 1, bụi 0.5): ngọn lệch nhiều, gốc đứng yên
uniform float sway = 0.0;
uniform float sway_speed = 1.3;
varying vec3 v_light_world;
varying float v_height;

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	// mặt phẳng đứng quay về phía mặt trời (giống tấm bóng), đẩy nhẹ về phía nắng
	// cùng mặt phẳng với tấm bóng (SpriteShadows): đứng thẳng, ngang theo camera chính
	vec3 t = normalize(vec3(MAIN_CAM_INV_VIEW_MATRIX[0].x, 0.0, MAIN_CAM_INV_VIEW_MATRIX[0].z));
	v_light_world = MODEL_MATRIX[3].xyz + t * VERTEX.x * sc.x + vec3(0.0, VERTEX.y * sc.y, 0.0) - sun_dir_h * self_shadow_nudge;
	v_height = VERTEX.y * sc.y;
	if (sway > 0.0) {
		vec3 o = MODEL_MATRIX[3].xyz;
		float ph = o.x * 0.37 + o.z * 0.23;
		float h = max(VERTEX.y * sc.y, 0.0) / 3.0;
		float gust = 0.6 + 0.4 * sin(TIME * 0.31 + o.x * 0.05);
		float w = sin(TIME * sway_speed + ph) + 0.35 * sin(TIME * sway_speed * 2.7 + ph * 1.7);
		VERTEX.x += sway * 0.07 * gust * w * h * h / sc.x;
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(sc.x, 0.0, 0.0, 0.0), vec4(0.0, sc.y, 0.0, 0.0),
			vec4(0.0, 0.0, sc.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

float a_at(vec2 uv) {
	return texture(sprite_texture, uv).a;
}

void fragment() {
	vec4 tex = texture(sprite_texture, UV) * COLOR;
	if (tex.a < alpha_cut) {
		discard;
	}
	// độ dốc alpha quanh điểm -> hướng ra viền
	vec2 px = edge_radius / vec2(textureSize(sprite_texture, 0));
	float gx = a_at(UV + vec2(px.x, 0)) - a_at(UV - vec2(px.x, 0))
			+ 0.5 * (a_at(UV + px) - a_at(UV - px) + a_at(UV + vec2(px.x, -px.y)) - a_at(UV + vec2(-px.x, px.y)));
	float gy = a_at(UV + vec2(0, px.y)) - a_at(UV - vec2(0, px.y))
			+ 0.5 * (a_at(UV + px) - a_at(UV - px) - a_at(UV + vec2(px.x, -px.y)) + a_at(UV + vec2(-px.x, px.y)));
	// UV.y đi xuống; pháp tuyến hướng ra ngoài viền (ngược độ dốc alpha), gồ về phía camera
	NORMAL = normalize(vec3(-gx * bulge, gy * bulge, 1.0));

	float ao = mix(1.0 - ao_strength, 1.0, smoothstep(0.0, ao_height, v_height));
	float cloud = 1.0 - cloud_strength * cloud_cover(v_light_world.xz);
	ALBEDO = tex.rgb * ao * cloud;
	// mặt nạ lửa/đèn: sáng và ấm (đỏ/vàng hơn hẳn xanh)
	float lum = dot(tex.rgb, vec3(0.3, 0.59, 0.11));
	float flame = smoothstep(0.68, 0.85, lum) * smoothstep(0.25, 0.45, tex.r - tex.b);
	EMISSION = tex.rgb * (self_light * ao + flame * night_glow * night_amount);
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(v_light_world, 1.0)).xyz;
}

void light() {
	float g = LIGHT_IS_DIRECTIONAL ? sun_gain : lamp_gain;
	// quấn sáng: mặt hướng nắng sáng đủ, mặt khuất còn `wrap`
	float ndl = dot(NORMAL, LIGHT);
	float shade = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	shade = mix(wrap * 0.6, 1.0, shade);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * shade * g;
}
