// Vách đá tự vẽ bằng shader: khối hộp chia nhỏ bị nhiễu 3D làm méo thành đá lởm chởm,
// có tầng đá nằm ngang, mặt trên phủ bụi / rêu, kẽ sâu tối màu.
// Nhiễu tính theo toạ độ thế giới nên đặt nhiều khối sát nhau sẽ liền thành một vách.
// Mesh nên chia nhỏ (BoxMesh subdivide 10–20) để méo được nhiều.
shader_type spatial;
render_mode diffuse_burley;

group_uniforms Shape;
/** Độ méo (mét) */
uniform float displace = 0.6;
/** Cỡ khối đá (lớn = vụn hơn) */
uniform float rock_scale = 0.7;
/** Độ dày tầng đá nằm ngang (mét) */
uniform float strata = 0.55;
/** Tầng đá nhô / thụt mạnh cỡ nào */
uniform float strata_depth : hint_range(0.0, 1.0) = 0.35;
group_uniforms Color;
uniform vec3 rock_light : source_color = vec3(0.42, 0.38, 0.35);
uniform vec3 rock_dark : source_color = vec3(0.16, 0.14, 0.14);
uniform vec3 top_color : source_color = vec3(0.36, 0.34, 0.24);
/** Mặt hướng lên phủ bụi / rêu nhiều cỡ nào */
uniform float top_amount : hint_range(0.0, 1.0) = 0.6;
/** Chân vách tối dần (mét) */
uniform float base_dark = 1.2;

varying vec3 wpos;
varying float cavity;

float hash3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm3(vec3 p) {
	float s = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		s += noise3(p) * a;
		p = p * 2.07 + vec3(3.1, 1.7, 5.3);
		a *= 0.5;
	}
	return s;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// đẩy theo hướng chỉ phụ thuộc vị trí (không theo mặt) để các cạnh hộp không bị hở
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 out_dir = w - center;
	out_dir.y *= 0.35;
	out_dir = normalize(out_dir + vec3(0.0001));
	float n = fbm3(w * rock_scale);
	vec3 jitter = vec3(fbm3(w * rock_scale + 11.0), fbm3(w * rock_scale + 23.0), fbm3(w * rock_scale + 37.0)) - 0.5;
	// tầng đá: bậc thang theo độ cao, mỗi tầng nhô ra một chút khác nhau
	float layer = floor(w.y / strata);
	float st = (hash3(vec3(layer, 1.0, 2.0)) - 0.5) * strata_depth + smoothstep(0.0, 0.3, fract(w.y / strata)) * strata_depth * 0.3;
	vec3 flat_dir = normalize(vec3(out_dir.x, 0.0, out_dir.z) + vec3(0.0001));
	// khối lớn: phá dáng hộp thành tảng đá
	float big = fbm3(w * rock_scale * 0.3 + 50.0);
	w += out_dir * ((n - 0.5) * 2.0 * displace + (big - 0.5) * 4.0 * displace) + jitter * displace * 0.5 + flat_dir * st * displace;
	w.y += (big - 0.5) * displace * 2.0 * smoothstep(0.5, 3.0, w.y - center.y + 2.0);
	cavity = clamp(0.5 + (n - 0.5) * 2.2, 0.0, 1.0);
	wpos = w;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	// pháp tuyến theo mặt tam giác: mặt đá phẳng góc cạnh
	vec3 vn = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	NORMAL = vn;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(vn, 0.0)).xyz);
	float grain = fbm3(wpos * 3.0);
	float band = noise3(vec3(0.0, wpos.y / strata * 1.7, 0.0) + wpos * 0.15);
	vec3 c = mix(rock_dark, rock_light, clamp(cavity * 0.6 + grain * 0.5 + band * 0.25 - 0.15, 0.0, 1.0));
	// mặt hướng lên: bụi / rêu
	float up = smoothstep(0.55, 0.9, wn.y) * top_amount;
	c = mix(c, top_color * (0.8 + 0.4 * grain), up);
	// chân vách tối
	c *= mix(0.45, 1.0, smoothstep(0.0, base_dark, wpos.y));
	ALBEDO = c;
	ROUGHNESS = 0.9;
	AO = mix(0.4, 1.0, cavity);
	AO_LIGHT_AFFECT = 0.4;
}
