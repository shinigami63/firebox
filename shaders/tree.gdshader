shader_type spatial;
render_mode cull_disabled, alpha_to_coverage, unshaded;
// Scanned trees. Close by: three crossed cards. Further out they turn into one card facing you, without a visible switch.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 cell = vec2(0.125, 0.5); uniform float row = 0.0; uniform float leaf = 0.0; uniform float far = 1000.0; uniform vec2 ext[96]; // left and right edge of every image at 12 heights
global uniform vec3 g_cam; global uniform float g_snow; global uniform float g_autumn; global uniform vec4 g_sun; global uniform vec4 g_amb; global uniform vec3 g_sund; global uniform float g_clear;
varying float v; varying vec2 luv; varying float thin; varying vec3 lit; varying float near;
void vertex(){
	vec3 root = MODEL_MATRIX[3].xyz; vec3 tc = root - g_cam; float dd = length(tc.xz); float gone = far * mix(1.0, 0.30, INSTANCE_CUSTOM.w); float sz = 1.0 - smoothstep(gone * 0.80, gone, dd);
	vec3 bx = MODEL_MATRIX[0].xyz; float w = length(bx); float base = atan(bx.z, bx.x); float a = base + UV2.y; float one = smoothstep(16.0, 46.0, dd); vec3 to = normalize(vec3(tc.x, 0.0, tc.z)); float face = atan(to.x, -to.z);
	float img = step(16.0, UV2.x); int lev = int(UV2.x - img * 32.0 + 0.5); float u0 = img < 0.5 ? INSTANCE_CUSTOM.x : INSTANCE_CUSTOM.y; vec2 ed = ext[int(u0 / cell.x + 0.5) * 12 + lev]; float uu = mix(ed.x, ed.y, UV.x); float x = uu - 0.5;
	if(UV2.y < 0.01){ float d = mod(face - a + 1.5707963, 3.1415927) - 1.5707963; a += d * one; } else x *= 1.0 - one;
	if(IN_SHADOW_PASS){ // one card facing the sun is all a shadow needs
		one = 1.0; x = (UV2.y < 0.01 && dd < 90.0) ? uu - 0.5 : 0.0; a = atan(-g_sund.x, g_sund.z); to = normalize(vec3(-g_sund.x, 0.0, -g_sund.z) + vec3(0.0001)); }
	vec3 r = vec3(cos(a), 0.0, sin(a)); vec3 n = vec3(-sin(a), 0.0, cos(a)); thin = max(smoothstep(0.10, 0.40, abs(dot(n, to))), one);
	if(thin < 0.02 || (g_clear > 0.5 && dd < 13.0 && !IN_SHADOW_PASS)) x = 0.0;
	float h = length(MODEL_MATRIX[1].xyz) * VERTEX.y; vec3 p = root + r * x * w * sz + vec3(sin(TIME * 1.1 + root.x * 0.07 + root.z * 0.05) * 0.012 * w * VERTEX.y * VERTEX.y, h * sz, 0.0);
	VERTEX = p; near = mix(smoothstep(3.0, 9.0, length(p - g_cam)), smoothstep(13.0, 27.0, dd), g_clear); luv = vec2(uu, UV.y); v = INSTANCE_CUSTOM.z; UV = vec2(u0 + uu * cell.x, row + UV.y * cell.y);
	// light is worked out per corner: brighter towards the sun, darker low down and inside
	vec3 nn = normalize(r * (luv.x - 0.5) * 2.4 - to * 0.55 + vec3(0.0, 0.75 - luv.y * 0.7, 0.0)); float s = clamp(dot(nn, g_sund) * 0.62 + 0.38, 0.0, 1.0); float back = pow(clamp(dot(to, g_sund), 0.0, 1.0), 3.0) * 0.35;
	lit = (g_amb.rgb * mix(1.15, 0.55, luv.y) + g_sun.rgb * 0.86 * (s * s + back) * mix(1.0, 0.45, luv.y)) * mix(0.80, 1.18, v) * mix(vec3(1.0), mix(vec3(0.46, 0.62, 0.36), vec3(0.64, 0.68, 0.36), fract(v * 7.0)), leaf);
	MODELVIEW_MATRIX = VIEW_MATRIX;
}
void fragment(){
	if(IN_SHADOW_PASS){ ALPHA = textureLod(atlas, UV, 2.0).a * 1.4; ALPHA_SCISSOR_THRESHOLD = 0.40; }
	else {
		vec4 t = texture(atlas, UV); float lod = textureQueryLod(atlas, UV).x; vec3 c = t.rgb;
		if(g_autumn * leaf > 0.01) c = mix(c, mix(vec3(0.95, 0.40, 0.10), vec3(1.05, 0.17, 0.06), v) * (t.g * 3.2), g_autumn * smoothstep(0.35, 0.2, luv.y - 0.45));
		if(g_snow > 0.01) c = mix(c, vec3(0.8, 0.85, 0.92), g_snow * smoothstep(0.10, 0.22, t.g) * 0.75);
		ALBEDO = c * lit; ALPHA = t.a * thin * (near > 0.995 ? 1.0 : smoothstep(0.0, 0.25, near * 1.25 - fract(sin(dot(floor(UV * vec2(410.0, 205.0)), vec2(12.99, 78.23))) * 43758.5))) * (1.0 + max(0.0, lod) * 0.28); ALPHA_SCISSOR_THRESHOLD = 0.40; ALPHA_ANTIALIASING_EDGE = 0.25; ALPHA_TEXTURE_COORDINATE = UV * vec2(4096.0, 2048.0); }
}
