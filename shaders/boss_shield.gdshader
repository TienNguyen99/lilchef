// Khiên boss: bong bóng lục giác pixel quanh boss.
// - Viền sáng theo góc nhìn (fresnel, chia nấc), lưới lục giác, dòng năng lượng cuộn bên trong (flow_tex).
// - crack 0..1: vết nứt theo đường biên ô Voronoi (crack_tex), lan dần theo nhiễu (flow_tex) khi khiên yếu, cạnh nứt sáng rực.
// - shatter 0..1: vỡ: từng mảnh (cell_tex = giá trị ô Voronoi, cùng seed) bung ra ngoài, viền nóng rồi tan.
// - flash: chớp khi trúng đòn; fade: mờ dần khi bật.
// Màu theo cách phá (tint). Ba noise texture chỉnh trong scenes/fx/boss_shield.tscn.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.96, 0.82, 1.0);
uniform float crack : hint_range(0.0, 1.0) = 0.0;
uniform float shatter : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float pixels = 183.0;  // số pixel theo chiều dọc: khớp 0.036 m/px của game (không phóng to pixel)
uniform float spin = 0.05;
uniform float burst = 0.9;     // mảnh vỡ bay xa bao nhiêu mét
uniform float strain : hint_range(0.0, 1.0) = 0.0;   // sắp vỡ: phập phồng + chập chờn (báo trước cho người chơi)
uniform float back_alpha = 0.35;   // mặt sau bong bóng (sau lưng boss) mờ bao nhiêu: tạo cảm giác khối
uniform vec3 light_dir = vec3(-0.45, 0.6, 0.65);   // hướng đốm sáng bóng (theo góc nhìn)
uniform sampler2D crack_tex : filter_nearest, repeat_enable;  // Voronoi: khoảng cách tới biên ô
uniform sampler2D cell_tex : filter_nearest, repeat_enable;   // Voronoi: giá trị ngẫu nhiên mỗi ô (cùng seed)
uniform sampler2D flow_tex : filter_nearest, repeat_enable;   // nhiễu mịn: dòng năng lượng + đường lan vết nứt

varying float v_cell;

void vertex() {
	v_cell = texture(cell_tex, UV).r;
	// vỡ: mỗi mảnh bung ra theo pháp tuyến, mảnh "sớm" bay xa hơn, hơi rơi xuống
	float s = shatter * (0.4 + v_cell);
	VERTEX += NORMAL * s * burst - vec3(0.0, s * s * 1.2, 0.0);
	// sắp vỡ: bề mặt phập phồng thành sóng (nhịp thở gấp)
	VERTEX += NORMAL * sin(TIME * 14.0 + VERTEX.y * 5.0 + v_cell * 6.0) * 0.05 * strain;
}

void fragment() {
	vec2 res = vec2(pixels * 2.0, pixels);
	vec2 uv = floor(UV * res) / res;
	vec2 uvs = uv + vec2(TIME * spin, 0.0);
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float fres = 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	fres = floor(fres * 4.0) / 4.0;                       // 4 nấc, không chuyển mượt
	// sáng trên tối dưới (theo góc nhìn), 3 nấc
	float top = floor(clamp(n.y * 0.5 + 0.5, 0.0, 1.0) * 3.0) / 3.0;
	// đốm sáng bóng: 1 đốm to + 1 đốm nhỏ, chỉ mặt trước
	float spec = FRONT_FACING ? step(0.988, dot(n, normalize(light_dir))) : 0.0;
	float spec2 = FRONT_FACING ? step(0.996, dot(n, normalize(light_dir * vec3(-1.0, -1.0, 1.0) + vec3(0.0, 0.0, 0.6)))) : 0.0;
	// lưới lục giác
	vec2 g = uvs * vec2(56.0, 28.0);
	vec2 r = vec2(1.0, 1.732);
	vec2 h = r * 0.5;
	vec2 a = mod(g, r) - h;
	vec2 b = mod(g - h, r) - h;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	float edge = step(0.4, length(gv));
	// dòng năng lượng cuộn: hai lớp nhiễu trôi ngược chiều, chia 3 nấc
	float f1 = texture(flow_tex, uvs + vec2(0.0, TIME * 0.04)).r;
	float f2 = texture(flow_tex, uv * 2.0 - vec2(TIME * 0.03, 0.0)).r;
	float flow = floor(clamp(f1 * f2 * 2.2, 0.0, 1.0) * 3.0) / 3.0;
	// vết nứt: biên ô Voronoi, chỉ nơi đường lan (nhiễu tĩnh) đã chạm tới
	float d = texture(crack_tex, uv).r;
	float reach = texture(flow_tex, uv + vec2(0.37, 0.21)).r;
	float spread = step(reach, crack * 1.15 - 0.05);
	float line = step(d, 0.03 + crack * 0.018) * spread;
	float glow = step(d, 0.06 + crack * 0.03) * spread * (1.0 - line);   // quầng quanh vết nứt
	// vỡ: mảnh nào có giá trị ô < ngưỡng thì tan; sát ngưỡng thì cháy viền
	float cell = texture(cell_tex, UV).r;
	float cut = shatter * 1.25 - 0.1;
	if (cell < cut) {
		discard;
	}
	float hot = step(cell, cut + 0.12) * step(0.001, shatter);
	// lòng khiên gần như trong suốt (nhìn rõ boss); màu chỉ đậm ở viền, sáng nhất ở nấc ngoài cùng
	float outer = step(0.74, fres);
	vec3 col = mix(tint.rgb, rim.rgb, outer * 0.45);
	float al = fres * fres * 0.75 + edge * step(0.49, fres) * 0.18 + flow * 0.025;
	al *= 0.65 + top * 0.5;
	// vết nứt: màu khiên pha trắng, quầng mờ
	vec3 crack_col = mix(tint.rgb, vec3(1.0), 0.6);
	col = mix(col, crack_col, line);
	col = mix(col, rim.rgb, hot);
	al = max(al, max(line * 0.85, hot));
	al += glow * 0.1;
	// dải sáng quét từ dưới lên, chỉ hiện ở vùng viền
	float band = step(0.94, fract(uv.y * 1.0 + TIME * 0.35)) * fres;
	al += band * 0.15;
	// mặt sau mờ hơn (thấy qua lòng khiên, sau lưng boss)
	if (!FRONT_FACING) {
		al *= back_alpha;
	}
	col = mix(col, vec3(1.0), max(spec, spec2 * 0.7));
	al = max(al, max(spec * 0.75, spec2 * 0.4));
	// sắp vỡ: chập chờn theo nhịp nhanh
	al *= 1.0 - strain * 0.4 * step(0.5, fract(TIME * 9.0 + v_cell));
	col = mix(col, vec3(1.0), flash);
	ALBEDO = col;
	ALPHA = clamp(al + flash * 0.3, 0.0, 1.0) * fade;
}
