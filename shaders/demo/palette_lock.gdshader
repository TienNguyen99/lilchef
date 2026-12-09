shader_type canvas_item;
// Khoá bảng màu toàn màn hình: mỗi pixel về màu gần nhất trong 24 màu (so theo độ sáng nặng hơn sắc),
// để cỏ / cát / nước / cây từ nhiều nguồn PixelLab ăn chung một tông.
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float strength = 1.0;
const int N = 24;
const vec3 PAL[24] = vec3[](
	vec3(0.102, 0.110, 0.173), vec3(0.165, 0.184, 0.306), vec3(0.231, 0.290, 0.420),   // bóng tối lạnh
	vec3(0.141, 0.322, 0.478), vec3(0.180, 0.498, 0.659), vec3(0.310, 0.702, 0.788), vec3(0.651, 0.890, 0.878), // nước
	vec3(0.118, 0.239, 0.184), vec3(0.184, 0.365, 0.227), vec3(0.290, 0.490, 0.243), vec3(0.471, 0.643, 0.282), vec3(0.659, 0.784, 0.408), // lá cỏ
	vec3(0.910, 0.835, 0.655), vec3(0.788, 0.678, 0.478), vec3(0.612, 0.478, 0.329), // cát
	vec3(0.420, 0.290, 0.208), vec3(0.290, 0.196, 0.149),   // gỗ, đất
	vec3(0.431, 0.455, 0.502), vec3(0.604, 0.627, 0.659),   // đá
	vec3(0.949, 0.639, 0.227), vec3(0.969, 0.886, 0.420), vec3(0.851, 0.322, 0.227), // lửa
	vec3(0.898, 0.561, 0.690), vec3(0.957, 0.957, 0.910)    // hồng sen, trắng
);
vec3 lab(vec3 c) {   // xấp xỉ: độ sáng + hai trục sắc
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	return vec3(l * 1.6, (c.r - c.g) * 0.9, (c.r + c.g) * 0.5 - c.b);
}
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec3 a = lab(c);
	float best = 1e9; vec3 pick = c;
	for (int i = 0; i < N; i++) {
		vec3 d = lab(PAL[i]) - a;
		float e = dot(d, d);
		if (e < best) { best = e; pick = PAL[i]; }
	}
	COLOR = vec4(mix(c, pick, strength), 1.0);
}
