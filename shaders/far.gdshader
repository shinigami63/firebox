shader_type spatial;
render_mode shadows_disabled;
uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D nrock : hint_normal, filter_linear_mipmap, repeat_enable;
global uniform float g_snow; global uniform float g_autumn; varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment(){
	vec3 n = normalize(wn); vec3 a = abs(n); vec2 ru = a.x > a.z ? wp.zy : wp.xy;
	vec3 r = texture(tex, vec3(ru * 0.0042, 2.0)).rgb * 0.62 + texture(tex, vec3(ru * 0.017, 2.0)).rgb * 0.5; r = pow(r / 0.15, vec3(2.3)) * 0.15; float m = texture(tex, vec3(wp.xz * 0.0011, 2.0)).g;
	vec3 g = texture(tex, vec3(wp.xz * 0.006, 0.0)).rgb * vec3(0.95, 0.9, 0.95); vec3 w = vec3(0.030, 0.052, 0.024) * (0.6 + 2.4 * texture(tex, vec3(wp.xz * 0.021, 1.0)).g);
	float woods = smoothstep(0.10, 0.17, m + (wp.y - 120.0) * 0.0002) * smoothstep(0.62, 0.80, n.y) * (1.0 - smoothstep(330.0, 430.0, wp.y)); vec3 c = mix(g, w, woods * 0.92);
	float rk = smoothstep(0.86, 0.66, n.y + (r.g - 0.13) * 0.5) ; rk = max(rk, smoothstep(360.0, 450.0, wp.y + r.g * 200.0)); c = mix(c, r, rk);
	float sn = smoothstep(430.0, 540.0, wp.y + r.g * 420.0) * smoothstep(0.42, 0.72, n.y + (r.g - 0.13)); sn = max(sn, g_snow * smoothstep(0.5, 0.75, n.y)); c = mix(c, vec3(0.62, 0.67, 0.76) * (0.75 + r.g * 1.8), sn);
	vec3 d = texture(nrock, ru * 0.0042).xyz * 2.0 - 1.0; vec3 d2 = texture(nrock, ru * 0.017).xyz * 2.0 - 1.0; vec3 t = a.x > a.z ? vec3(0.0, d.y + d2.y, d.x + d2.x) : vec3(d.x + d2.x, d.y + d2.y, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + t * 0.95 * rk), 0.0)).xyz); ALBEDO = c; ROUGHNESS = 1.0; SPECULAR = 0.0;
}
