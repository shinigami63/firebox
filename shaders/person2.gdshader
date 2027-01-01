shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
// People: tex = colour + cut-out for hair, map = relief in RG and roughness in B (0.48 to 0.60 means skin). COLOR.r = soft shade baked per point.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D map : filter_linear_mipmap, repeat_disable;
global uniform vec4 g_room; global uniform vec3 g_roomd; global uniform vec4 g_amb; global uniform float g_night;
instance uniform float room = 0.0;
instance uniform vec3 tint : source_color = vec3(1.0);
instance uniform float amb = 1.0;
uniform float grey = 0.0;
void fragment() {
	vec4 t = texture(tex, UV); vec3 m = texture(map, UV).rgb; float ao = COLOR.r; float skin = step(0.47, m.b) * step(m.b, 0.605);
	float lod = textureQueryLod(tex, UV).x; ALPHA = t.a * (1.0 + max(0.0, lod) * 0.3); ALPHA_SCISSOR_THRESHOLD = 0.42; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(tex, 0));
	vec3 n = vec3(m.rg * 2.0 - 1.0, 0.0); float near = 1.0 - smoothstep(4.0, 12.0, -VERTEX.z);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); vec2 ux = dFdx(UV), uy = dFdy(UV); float dt = ux.x * uy.y - ux.y * uy.x; vec3 T = normalize((dx * uy.y - dy * ux.y) * sign(dt) + vec3(1e-6)); vec3 N = normalize(NORMAL); T = normalize(T - N * dot(N, T)); vec3 B = cross(N, T) * sign(dt);
	N = normalize(N + (T * n.x + B * -n.y) * near * 0.9); NORMAL = N;
	vec3 c = t.rgb; c = mix(c, pow(c, vec3(1.0, 1.10, 1.18)) * mix(vec3(0.90, 1.05, 1.15), vec3(0.85, 0.81, 0.78), smoothstep(0.08, 0.32, dot(c, vec3(0.34)))), skin); float rim = pow(1.0 - clamp(dot(N, VIEW), 0.0, 1.0), 3.0);
	ROUGHNESS = m.b; SPECULAR = mix(0.35, 0.42, skin); AO = ao * amb; AO_LIGHT_AFFECT = 0.35;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(N, 0.0)).xyz); float fc = 0.45 + 0.55 * clamp(dot(N, VIEW), 0.0, 1.0);
	ALBEDO = c * mix(1.0, 0.30, room) * mix(0.55, 1.0, ao) * mix(vec3(1.0), mix(vec3(1.0, 0.72, 0.62), vec3(1.0), smoothstep(0.35, 0.95, ao)), skin);
	EMISSION = c * ao * mix(g_amb.rgb * vec3(0.86, 0.80, 0.74) * fc * mix(1.0, 0.5, g_night) * mix(0.55, 1.0, nw.y * 0.5 + 0.5), g_room.rgb * (0.42 * fc + 0.62 * max(0.0, dot(nw, g_roomd)) + 0.10 * nw.y), room);
	EMISSION += c * vec3(0.30, 0.08, 0.04) * rim * skin * g_amb.rgb; EMISSION *= mix(amb, 1.0, room);
}
