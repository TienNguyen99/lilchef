// Shader cho cả đàn quái vẽ bằng MultiMesh (một lần vẽ cho hàng trăm con).
// Mỗi con gửi INSTANCE_CUSTOM = (khung hình, nháy trắng, lật ngang, tan biến).
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D sprite_texture : source_color, filter_nearest;
uniform vec2 frames = vec2(4.0, 4.0);
uniform float lit_amount : hint_range(0.0, 1.0) = 0.55;
uniform vec4 dissolve_edge : source_color = vec4(1.0, 0.55, 0.15, 1.0);

varying vec4 custom;

void vertex() {
	custom = INSTANCE_CUSTOM;
	// quay mặt về camera nhưng giữ độ to của từng con (boss x3.2, tinh anh x1.7)
	// (ngang và dọc riêng: quái Cán Dẹt bẹp xuống như bánh kếp)
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	// luôn quay theo camera CHÍNH (MAIN_CAM_*), kể cả lúc vẽ bóng; nếu dùng INV_VIEW_MATRIX thì
	// lúc vẽ bóng hình quay về phía mặt trời -> bóng méo, lệch khỏi chân (user 2026-12-06 "bóng lệch")
	mat4 cam = MAIN_CAM_INV_VIEW_MATRIX;
	bool shadow_pass = distance(INV_VIEW_MATRIX[2].xyz, cam[2].xyz) > 0.001;
	if (shadow_pass) {
		// bóng: hình đứng thẳng (trục Y), quay ngang về phía nắng (trục quay qua chân nên chân bóng nằm đúng dưới
		// chân). Tấm hình luôn hứng trọn nắng -> bóng đủ dáng con thú, đổ đúng hướng, không bị ép thành vệt méo
		// như khi tấm hình quay về camera mà nắng chiếu xiên ngang. Nắng gần đỉnh đầu: theo camera.
		vec3 ld = vec3(INV_VIEW_MATRIX[2].x, 0.0, INV_VIEW_MATRIX[2].z);
		vec3 fwd = length(ld) > 0.05 ? normalize(ld) : normalize(vec3(cam[2].x, 0.0, cam[2].z));
		vec3 right = vec3(fwd.z, 0.0, -fwd.x);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * sx, 0.0), vec4(0.0, sy, 0.0, 0.0),
				vec4(fwd * sx, 0.0), MODEL_MATRIX[3]);
	} else {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(cam[0] * sx, cam[1] * sy, cam[2] * sx, MODEL_MATRIX[3]);
	}
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// màu vị của đòn (thứ tự bánh vị): 0 không vị, 1 nổ, 2 cay, 3 ngọt, 4 chua, 5 umami, 6 sét (Endesga 32)
const vec3 FLV[7] = vec3[7](vec3(1.0), vec3(0.969, 0.463, 0.133), vec3(0.894, 0.231, 0.267),
		vec3(0.965, 0.459, 0.478), vec3(0.388, 0.780, 0.302), vec3(0.918, 0.831, 0.667),
		vec3(0.996, 0.906, 0.380));

void fragment() {
	float f = floor(custom.x + 0.5);
	vec2 cell = vec2(mod(f, frames.x), floor(f / frames.x));
	vec2 tex_size = vec2(textureSize(sprite_texture, 0));
	vec2 fsize = tex_size / frames;   // cỡ 1 khung (px)
	vec2 uv = UV;
	if (custom.z > 0.5) {
		uv.x = 1.0 - uv.x;
	}
	// tan biến: loé trắng 1 nhịp, rồi tan từ chân lên theo ô 2px, mép đang tan sáng 2 tầng
	// (lõi trắng ấm + màu loài dissolve_edge), ô tan theo nhiễu nên mép lởm chởm như than cháy giấy
	float d = custom.w;
	vec2 px = floor(uv * fsize);
	uv = (uv + cell) / frames;
	vec4 tex = texture(sprite_texture, uv);
	float n = hash(floor(px * 0.5) + cell * 17.0);
	float hb = (1.0 - (floor(px.y * 0.5) * 2.0 + 1.0) / fsize.y) * 0.72 + n * 0.28;   // cao từ chân + nhiễu
	float front = d * 1.3 - 0.08;
	if (tex.a < 0.5 || (d > 0.0 && hb < front)) {
		discard;
	}
	// hit_flash: custom.y = độ nháy (0..1) + 2 x chỉ số vị. Loé trắng ~2 khung, rồi về màu vị, theo bậc
	float fl = floor(custom.y * 0.5);
	float fv = custom.y - fl * 2.0;
	vec3 hc = fv > 0.66 ? vec3(1.0) : FLV[int(clamp(fl, 0.0, 6.0))];
	float amt = fv > 0.66 ? 0.6 : (fv > 0.33 ? 0.45 : (fv > 0.08 ? 0.25 : 0.0));   // không trắng hẳn: vẫn thấy hình con quái
	// COLOR = màu từng con (trạng thái), nhân vào màu sprite
	float on = step(0.001, d);
	amt *= 1.0 - on;   // đang tan: bỏ nháy trúng đòn (trước đây cả con trắng bệch như bóng ma)
	vec3 col = mix(tex.rgb * COLOR.rgb, hc, amt);
	float core = step(hb, front + 0.04) * on;
	float edge = step(hb, front + 0.11) * on;
	vec3 ec = mix(dissolve_edge.rgb, vec3(1.0, 0.96, 0.85), core);
	col = mix(col, ec, edge);
	col = mix(col, vec3(1.0), on * step(d, 0.05) * 0.6);   // loé trắng 1 nhịp ngắn
	ALBEDO = col * lit_amount;
	EMISSION = col * (1.0 - lit_amount) + hc * amt * 1.2 + ec * edge * 2.2;
}
