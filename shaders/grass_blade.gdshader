// Lá cỏ dày (MultiMesh): billboard trục Y, gió lay ngọn (gốc đứng yên), gốc tối như bị che.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://shaders/cloud_shadow.gdshaderinc"

uniform sampler2D blade : source_color, filter_nearest;
uniform float wind = 0.12;
uniform float wind_speed = 1.6;

void vertex() {
	// billboard quanh trục Y
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float h = UV.y < 0.5 ? 1.0 : 0.0;   // ngọn
	float ph = o.x * 0.7 + o.z * 0.9;
	vec3 sway = vec3(sin(TIME * wind_speed + ph), 0.0, cos(TIME * wind_speed * 0.8 + ph)) * wind * h;
	vec3 w = o + right * VERTEX.x * sx + vec3(0.0, VERTEX.y * sy, 0.0) + sway;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec4 t = texture(blade, UV);
	if (t.a < 0.5) discard;
	float ao = mix(0.55, 1.0, 1.0 - UV.y);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ALBEDO = t.rgb * ao * (1.0 - 0.35 * cloud_cover(wp.xz));
}
