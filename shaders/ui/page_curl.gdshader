shader_type canvas_item;
// Lật trang sách: dùng cho CanvasGroup bọc một trang. Đường gấp chạy từ mép ngoài vào gáy.
// fold: vị trí đường gấp theo bề ngang trang (1 = chưa lật, 0 = đã lật hết). spine_right: gáy ở bên phải trang.
// Phần đã gấp hiện mặt sau giấy (tối dần về phía nếp), phần nhấc lên trong suốt, sát nếp có bóng.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 page_size = vec2(500.0, 600.0);
uniform float fold : hint_range(-0.2, 1.2) = 1.0;
uniform bool spine_right = false;
uniform vec4 paper_back : source_color = vec4(0.84, 0.87, 0.92, 1.0);

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

void fragment() {
	vec2 uv = lp / page_size;
	float x = spine_right ? 1.0 - uv.x : uv.x;   // x: 0 ở gáy, 1 ở mép ngoài
	// nếp gấp hơi nghiêng: góc dưới lật trước (như tay kéo góc trang)
	float f = fold + (uv.y - 0.5) * 0.18 * (1.0 - abs(fold * 2.0 - 1.0));
	vec4 col = texture(screen_tex, SCREEN_UV);
	if (x > f) {
		col.a = 0.0;   // phần trang đã nhấc lên
	} else {
		float mx = 2.0 * f - x;   // điểm đối xứng qua nếp
		if (mx <= 1.0) {
			// mặt sau giấy, tối dần về phía nếp, có chút chữ in mờ xuyên qua
			float d = (f - x) / max(f, 0.001);
			vec4 back = paper_back * (0.78 + 0.22 * smoothstep(0.0, 0.5, d));
			float k = dFdx(SCREEN_UV.x) / max(abs(dFdx(lp.x)), 1e-5) * sign(dFdx(lp.x));
			float dx = (mx - x) * page_size.x * (spine_right ? -1.0 : 1.0);
			vec4 through = texture(screen_tex, SCREEN_UV + vec2(dx * k, 0.0));
			col = vec4(mix(back.rgb, through.rgb, 0.08 * through.a), 1.0);
		} else {
			// mặt trước, bóng đổ của tờ đang lật
			float sh = smoothstep(0.0, 0.12, f - x);
			col.rgb *= mix(0.62, 1.0, sh);
		}
	}
	COLOR = col;
}
