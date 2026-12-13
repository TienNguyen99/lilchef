// Vách đứng của layer fill iso (bờ sông, gờ sân đá): UV.x = quãng dọc vách (texel), UV.y = độ cao (m).
// Dưới mặt đất: đất có viền cỏ 1-2 texel ở mép trên; trên mặt đất: đá xếp lớp.
shader_type spatial;
render_mode cull_disabled;
uniform float texel = 0.036;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float x = floor(UV.x);
	float y = floor(UV.y / texel);                 // bậc texel theo chiều cao (âm = dưới đất)
	vec3 col;
	if (COLOR.r < 0.5) {   // mặt nước cắt ngang ở mép bản đồ
		col = y >= -4.0 ? vec3(0.13, 0.50, 0.58) : vec3(0.07, 0.33, 0.43);
		if (y == -4.0 || mod(x + y * 3.0, 9.0) == 0.0) col = vec3(0.32, 0.70, 0.74);
	} else if (y >= 0.0) {
		float course = floor(y / 3.0);
		vec2 blk = vec2(floor((x + mod(course, 2.0) * 3.0) / 6.0), course);
		col = mix(vec3(0.66, 0.62, 0.50), vec3(0.74, 0.70, 0.58), step(0.5, h21(blk)));
		if (mod(y, 3.0) == 2.0 || mod(x + mod(course, 2.0) * 3.0, 6.0) == 0.0) col = vec3(0.47, 0.43, 0.34);
	} else if (y >= -2.0) {
		col = y == -1.0 ? vec3(0.22, 0.50, 0.21) : vec3(0.17, 0.40, 0.18);   // viền cỏ rủ xuống
		if (y == -2.0 && h21(vec2(x, 3.0)) > 0.5) col = vec3(0.42, 0.29, 0.21);
	} else {
		col = mix(vec3(0.42, 0.29, 0.21), vec3(0.36, 0.24, 0.18), step(0.5, h21(vec2(floor(x / 3.0), floor(y / 2.0)))));
		if (h21(vec2(x, y)) > 0.93) col = vec3(0.55, 0.52, 0.47);              // sỏi trong vách
	}
	// mặt vách hướng nắng sáng hơn (nắng từ trên-trái màn hình như VoxelStack)
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float lit = dot(normalize(vec3(n.x, 0.0, n.z)), normalize(vec3(-0.55, 0.0, 0.85)));
	col *= lit > 0.3 ? 1.0 : (lit > -0.35 ? 0.84 : 0.66);
	ALBEDO = pow(col, vec3(2.2));   // màu viết theo sRGB
}

void light() {
	DIFFUSE_LIGHT += mix(vec3(0.56, 0.62, 0.78), vec3(1.0), ATTENUATION);
}
