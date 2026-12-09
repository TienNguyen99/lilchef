shader_type spatial;
// Sàn đất sân đấu 2D (2026-12-08): một màu đất, thêm vài vết nứt mảnh, sỏi và hoa nhỏ.
// Mỗi ô = 1 texel 0.036 m theo toạ độ thế giới (cùng mật độ sprite). Màu Endesga 32.
// Ánh sáng tự viết: chỗ sáng giữ đúng màu đất, chỉ bóng nắng (đèn hướng) làm tối đi; bóng chia 4 nấc cho ra pixel.
render_mode ambient_light_disabled, specular_disabled;

uniform float texel = 0.036;
uniform vec4 soil : source_color = vec4(0.243, 0.153, 0.192, 1.0);    // 3e2731
uniform vec4 crack : source_color = vec4(0.094, 0.078, 0.145, 1.0);   // 181425
uniform vec4 pebble : source_color = vec4(0.451, 0.243, 0.224, 1.0);  // 733e39
uniform vec4 petal_a : source_color = vec4(1.0, 1.0, 1.0, 1.0);       // ffffff
uniform vec4 petal_b : source_color = vec4(0.710, 0.314, 0.533, 1.0); // b55088
uniform vec4 heart : source_color = vec4(0.996, 0.906, 0.380, 1.0);   // fee761
uniform vec4 leaf : source_color = vec4(0.149, 0.361, 0.259, 1.0);    // 265c42
uniform float crack_cell = 70.0;   // cỡ mạng nứt (texel)
uniform float crack_keep = 0.38;   // tỉ lệ đoạn nứt được giữ
uniform float flower_rate = 0.08;
uniform float pebble_rate = 0.03;
uniform float shadow_dark = 0.4;   // độ sáng trong bóng (1 = không bóng)

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 h2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}
float h1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec2 px = floor(wpos.xz / texel);
	vec3 col = soil.rgb;

	// vết nứt: cạnh Voronoi 1 px, chỉ giữ một phần (đứt quãng theo ô mạng)
	vec2 g = (px + 0.5) / crack_cell;
	vec2 gi = floor(g);
	float d1 = 1e9, d2 = 1e9;
	vec2 id1 = vec2(0.0), id2 = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 cid = gi + vec2(float(x), float(y));
			float d = length((g - cid - 0.15 - 0.7 * h2(cid)) * crack_cell);
			if (d < d1) { d2 = d1; id2 = id1; d1 = d; id1 = cid; }
			else if (d < d2) { d2 = d; id2 = cid; }
		}
	}
	float pair = h1(id1 + id2 * 7.13);                 // mỗi cạnh một số ngẫu nhiên
	float along = h1(floor(px / 9.0) + id1);           // ngắt quãng dọc cạnh
	if ((d2 - d1) * 0.5 < 0.6 && pair < crack_keep && along > 0.25) {
		col = crack.rgb;
	}

	// sỏi 1-2 px
	vec2 pb = floor(px / 5.0);
	if (h1(pb * 1.7) < pebble_rate) {
		vec2 o = floor(h2(pb) * 3.0);
		vec2 l = px - pb * 5.0 - o;
		if (l.y == 0.0 && (l.x == 0.0 || l.x == 1.0)) { col = pebble.rgb; }
	}

	// hoa nhỏ hình chữ thập (5 px) + 1 lá
	vec2 fb = floor(px / 22.0);
	if (h1(fb * 3.1 + 0.7) < flower_rate) {
		vec2 o = 2.0 + floor(h2(fb + 5.0) * 17.0);
		vec2 l = px - fb * 22.0 - o;
		vec3 pc = h1(fb) < 0.5 ? petal_a.rgb : petal_b.rgb;
		if (l == vec2(0.0)) { col = heart.rgb; }
		else if (abs(l.x) + abs(l.y) == 1.0) { col = pc; }
		else if (l == vec2(1.0, 2.0)) { col = leaf.rgb; }
	}
	ALBEDO = col;
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float a = step(0.5, ATTENUATION);   // một bậc sắc, như terrain_map (làng)
		DIFFUSE_LIGHT += vec3(mix(shadow_dark, 1.0, a));
	}
}
