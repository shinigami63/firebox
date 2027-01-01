shader_type spatial;
render_mode cull_disabled, alpha_to_coverage, ambient_light_disabled, specular_disabled;
uniform sampler2D card : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D hmap : filter_nearest, repeat_disable;
uniform sampler2D splat : filter_linear, repeat_disable;
uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 origin; uniform float extent = 44.0; uniform float spacing = 1.1;
global uniform vec3 g_cam; global uniform float g_snow; global uniform float g_autumn; global uniform vec4 g_sun; global uniform vec4 g_amb; global uniform vec3 g_sund;
uniform float near_on = 0.0; uniform sampler2D nearh : filter_nearest, repeat_disable; uniform sampler2D nears : filter_linear, repeat_disable; uniform vec2 nearo;
global uniform vec4 g_m0; global uniform vec4 g_m1; varying float fade; varying vec3 tint;
float bare(vec2 p, vec4 m){ vec2 f = vec2(cos(m.w), sin(m.w)); vec2 d = p - m.xz; float al = dot(d, f); float la = abs(dot(d, vec2(-f.y, f.x))); return 1.0 - step(-9.0, al) * step(al, 15.5) * step(la, 10.4); }      // none where the mouth of a tunnel is
float hn(ivec2 i){ return texelFetch(nearh, clamp(i, ivec2(0), ivec2(192)), 0).r; }
float hh(ivec2 i){ return texelFetch(hmap, clamp(i, ivec2(0), ivec2(1024)), 0).r; }
float r1(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex(){
	vec2 g = MODEL_MATRIX[3].xz + origin; vec2 k = floor(g / spacing + 0.5); vec2 j = vec2(r1(k), r1(k + 17.3)); vec2 xz = g + (j - 0.5) * spacing * 1.7;
	vec2 q = (xz + 2048.0) / 4.0; ivec2 i = ivec2(floor(q)); vec2 f = fract(q); float h = mix(mix(hh(i), hh(i + ivec2(1, 0)), f.x), mix(hh(i + ivec2(0, 1)), hh(i + ivec2(1, 1)), f.x), f.y);
	if(near_on > 0.5){ q = (xz - nearo) / 4.0; i = ivec2(floor(q)); f = fract(q); h = mix(mix(hn(i), hn(i + ivec2(1, 0)), f.x), mix(hn(i + ivec2(0, 1)), hn(i + ivec2(1, 1)), f.x), f.y); }
	vec3 s = near_on > 0.5 ? textureLod(nears, ((xz - nearo) / 4.0 + 0.5) / 193.0, 0.0).rgb : textureLod(splat, (xz + 2050.0) / 4100.0, 0.0).rgb; float d = length(xz - g_cam.xz);
	float ok = step(s.g + j.x * 0.35, 0.42) * step(s.b + j.y * 0.4, 0.55) * step(s.r * 1.15, 0.55 + j.y * 0.5);
	fade = ok * (1.0 - smoothstep(extent * 0.62, extent, d)); float sz = (0.26 + 0.34 * r1(k + 3.1) + 0.22 * step(0.86, r1(k + 5.7))) * fade * mix(1.0, 0.45, g_snow) * bare(xz, g_m0) * bare(xz, g_m1);
	float a = j.x * 6.283; vec3 v = VERTEX; v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz; float wind = sin(TIME * 1.7 + xz.x * 0.35 + xz.y * 0.27) * 0.10 + sin(TIME * 3.9 + xz.x) * 0.03; v.x += wind * v.y * v.y;
	VERTEX = vec3(xz.x, h - 0.03, xz.y) + v * vec3(sz * 2.2, sz, sz * 2.2) - MODEL_MATRIX[3].xyz; NORMAL = vec3(0.0, 1.0, 0.0); float mac = textureLod(tex, vec3(xz * 0.0041, 2.0), 2.0).g; tint = textureLod(tex, vec3(xz * 0.031, 0.0), 5.0).rgb * mix(vec3(0.95, 0.88, 0.95), vec3(1.55, 1.15, 1.05), smoothstep(0.08, 0.26, mac)) * mix(vec3(0.78, 0.86, 0.75), vec3(1.18, 1.10, 1.0), r1(k + 9.0));
}
void fragment(){
	vec4 t = texture(card, UV); vec3 c = tint * mix(0.62, 1.75, t.g) * mix(1.12, 0.80, UV.y); c = mix(c, c * vec3(1.6, 1.0, 0.5), g_autumn * 0.7); c = mix(c, vec3(0.8, 0.85, 0.9), g_snow * 0.8);
	float lod = textureQueryLod(card, UV).x; ALBEDO = c; EMISSION = c * g_amb.rgb; ALPHA = t.a * (1.0 + max(0.0, lod) * 0.35); ALPHA_SCISSOR_THRESHOLD = 0.4; ALPHA_ANTIALIASING_EDGE = 0.3; ALPHA_TEXTURE_COORDINATE = UV * vec2(1024.0, 384.0);
}
void light(){ if(LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += g_sun.rgb * clamp(g_sund.y, 0.0, 1.0) * ATTENUATION; }      // the same shade as the ground it grows on
