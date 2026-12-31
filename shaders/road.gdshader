shader_type spatial;
render_mode depth_draw_opaque;
// A packed earth street: wheel ruts, hoof-worn middle, ragged edges. UV = metres along, metres across. COLOR.r = half width / 16.
uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
global uniform float g_snow; global uniform float g_wet;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); POSITION.z += 0.00012 * POSITION.w; }
void fragment(){
	float hw = COLOR.r * 16.0; float e = hw - abs(UV.y); float n1 = texture(grime, wp.xz * 0.021).r; float n2 = texture(grime, wp.xz * 0.11 + 0.4).g;
	if(e + (n1 - 0.5) * 2.6 + (n2 - 0.5) * 1.6 < 0.7) discard;
	vec3 d = texture(tex, vec3(wp.xz * 0.21, 4.0)).rgb; vec3 g = texture(tex, vec3(wp.xz * 0.41, 3.0)).rgb; float dist = length(VERTEX);
	float l = dot(mix(d, g, 0.55), vec3(0.34)); vec3 c = l * mix(vec3(1.95, 1.46, 0.99), vec3(1.55, 1.19, 0.85), n1);
	float w = sin(UV.x * 0.05) * 0.5 + sin(UV.x * 0.131 + 1.0) * 0.22 + (n2 - 0.5) * 0.05; float y = UV.y;
	float r = 0.0; float nr = 0.0;
	for(int i = 0; i < 4; i++){ float c0 = (i < 2 ? -1.55 : 1.45) + (i % 2 == 0 ? -0.74 : 0.74) + w * (i < 2 ? 1.0 : -0.8); float x = (y - c0) / 0.13; float k = exp(-x * x); float fade = 0.45 + 0.75 * smoothstep(0.3, 0.7, texture(grime, vec2(UV.x * 0.013 + float(i) * 0.31, 0.2)).r); r += k * fade; nr += k * x * fade; }
	r = min(r, 1.0); float mid = exp(-pow((abs(y - w * 0.3)) / 2.6, 2.0)); c *= 1.0 + 0.16 * mid; c *= 1.0 - 0.42 * r; c *= 0.82 + 0.36 * n2;
	float straw = smoothstep(0.62, 0.8, texture(grime, wp.xz * 0.33).g) * smoothstep(0.5, 0.75, n1); c = mix(c, vec3(0.30, 0.22, 0.10), straw * 0.35);
	float pud = g_wet * smoothstep(0.42, 0.75, r * 0.7 + (0.6 - n1) * 0.8); c *= mix(1.0, 0.58, g_wet);
	c = mix(c, vec3(0.54, 0.58, 0.66) * (0.8 + 0.4 * n2) * (1.0 - 0.4 * r), g_snow * (0.85 - 0.45 * mid));
	vec3 N = vec3(0.0, 1.0, 0.0); float nf = 1.0 - smoothstep(18.0, 45.0, dist); vec2 bp = (vec2(texture(grime, wp.xz * 0.9).r, texture(grime, wp.xz * 0.9 + 0.5).r) - 0.5) * 0.55 * nf; vec3 tx = normalize(vec3(TANGENT)); 
	N = normalize(vec3(bp.x, 1.0, bp.y)); vec3 nv = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz) + normalize(BINORMAL + vec3(1e-5)) * nr * 0.35 * nf; NORMAL = normalize(nv);
	ALBEDO = c * mix(0.55, 1.0, smoothstep(0.0, 1.6, e)) ; ROUGHNESS = mix(0.95, 0.12, pud); SPECULAR = mix(0.05, 0.5, pud);
}
