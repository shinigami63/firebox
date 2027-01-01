shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D map : filter_nearest; uniform vec3 coat = vec3(1.0); uniform float grey = 0.0; uniform float saddle = 1.0;
global uniform vec4 g_room; global uniform vec3 g_roomd; global uniform vec4 g_amb; global uniform float g_night; instance uniform float room = 0.0; instance uniform float amb = 1.0; instance uniform float stir = 0.15;
void vertex() { if(UV.y > 0.5 && UV.x > 0.125 && abs(VERTEX.x) > 0.27 && VERTEX.y < 1.15) { float k = smoothstep(1.15, 0.82, VERTEX.y); VERTEX.y += stir * k; VERTEX.x += sign(VERTEX.x) * 0.07 * k; } }      // the stirrups, buckled to the length of the leg
void fragment() {
	bool tack = UV.y > 0.5 && UV.x > 0.125; if(tack && saddle < 0.5) discard;
	vec3 c = texture(tex, UV).rgb; float ao = COLOR.r; if(!tack && UV.y < 0.5){ vec3 g = vec3(dot(c, vec3(0.3, 0.55, 0.15))); c = mix(c, g * 1.05, grey) * coat; }
	ALBEDO = c * mix(0.45, 1.0, ao); ROUGHNESS = texture(map, UV).b; SPECULAR = 0.32; AO = ao * amb; vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float fc = 0.45 + 0.55 * clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = c * ao * mix(g_amb.rgb * vec3(0.86, 0.80, 0.74) * fc * mix(1.0, 0.5, g_night) * mix(0.5, 1.0, nw.y * 0.5 + 0.5), g_room.rgb * (0.42 * fc + 0.5 * max(0.0, dot(nw, g_roomd)) + 0.1 * nw.y), room) * mix(amb, 1.0, room);
}
