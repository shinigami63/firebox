shader_type spatial;
render_mode cull_disabled;
// People: colour with roughness in alpha, normal map, and a soft warm light through the skin so faces do not look like plastic.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap;
global uniform vec4 g_room; global uniform vec3 g_roomd; global uniform vec4 g_amb; global uniform float g_night;
instance uniform float room = 0.0;
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float amb = 1.0;     // 1 outside, lower indoors
void fragment() {
	vec4 t = texture(tex, UV);
	t.rgb *= mix(vec3(1.0), tint, smoothstep(.78, .84, t.a));
	ALBEDO = t.rgb; ROUGHNESS = t.a; NORMAL_MAP = texture(nrm, UV).xyz; NORMAL_MAP_DEPTH = 1.0; SPECULAR = 0.38; AO = amb;
	float skin = smoothstep(.10, .22, t.r - t.b) * smoothstep(.45, .58, t.a) * (1.0 - smoothstep(.58, .66, t.a));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float fc = 0.45 + 0.55 * clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = t.rgb * mix(g_amb.rgb * vec3(0.86, 0.76, 0.66) * fc * mix(1.0, 0.5, g_night), g_room.rgb * (0.42 * fc + 0.62 * max(0.0, dot(nw, g_roomd)) + 0.10 * nw.y), room);
	ALBEDO += t.rgb * vec3(.35, .10, .05) * rim * skin;
}
