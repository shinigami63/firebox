shader_type spatial;
// Rails and sleepers. Far away the rail is kept at least a pixel or so wide, blending into the ballast, so it never sparkles.
uniform sampler2DArray tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying float drk; global uniform vec4 g_m0; global uniform vec4 g_m1; varying float far; varying float head; varying float rail; varying float lz; varying vec2 tuv; global uniform float g_wet; global uniform float g_snow;
void vertex(){
	vec3 bw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; drk = smoothstep(0.0, 13.0, min(dot(bw.xz - g_m0.xz, vec2(cos(g_m0.w), sin(g_m0.w))), dot(bw.xz - g_m1.xz, vec2(cos(g_m1.w), sin(g_m1.w)))));
	float c = sign(VERTEX.z) * 0.755; float o = VERTEX.z - c; head = 0.0; far = 0.0; rail = step(0.5, UV2.x); lz = VERTEX.z; vec3 w = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tuv = rail > 0.5 ? vec2(VERTEX.x * 0.5, (VERTEX.y + VERTEX.z) * 0.5) : vec2(VERTEX.x * 0.46 + VERTEX.y * 0.4 + fract(MODEL_MATRIX[3].x * 0.37) , VERTEX.z * 0.42);
	if(rail > 0.5){ float px = abs(w.z) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y); float hw = max(abs(o), px * 0.95); far = 1.0 - abs(o) / hw; VERTEX.z = c + sign(o) * hw; head = step(-0.03, VERTEX.y) * step(0.5, NORMAL.y); }
}
void fragment(){
	float hd = head * clamp(0.030 / (fwidth(lz) + 0.00001), 0.0, 1.0); // no glint once the rail head is thinner than a pixel
	vec3 t = texture(tex, vec3(tuv, rail > 0.5 ? 5.0 : 3.0)).rgb; vec3 c;
	if(rail > 0.5) c = mix(vec3(0.075, 0.043, 0.028) * (0.6 + dot(t, vec3(0.8))), vec3(0.40, 0.39, 0.38), hd); else c = mix(t, vec3(dot(t, vec3(0.33))), 0.55) * vec3(0.72, 0.64, 0.57) * (0.55 + COLOR.r * 3.4);
	ALBEDO = mix(c, vec3(0.20, 0.16, 0.13), far * 0.8) * mix(1.0, 0.7, g_wet); METALLIC = 0.7 * hd * (1.0 - far); ROUGHNESS = mix(mix(0.85, 0.42, hd), 0.8, far) * mix(1.0, 0.6, g_wet); SPECULAR = 0.3 * (1.0 - drk * 0.8); AO = 1.0 - drk * 0.96; AO_LIGHT_AFFECT = 0.0; }
