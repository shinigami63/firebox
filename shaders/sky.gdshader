shader_type sky;
uniform sampler2D a : source_color, filter_linear, repeat_enable; uniform sampler2D b : source_color, filter_linear, repeat_enable;
uniform vec3 ground : source_color = vec3(0.2, 0.2, 0.16); uniform float stamp = 0.0;
global uniform vec4 g_sky; global uniform float g_over; global uniform vec3 g_sund;
float h(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void sky(){
	float mixv = g_sky.x; float energy = g_sky.y; float night = g_sky.z; float az = g_sky.w; float overcast = g_over + stamp * 1e-9;
	vec3 d = EYEDIR; float u = atan(d.z, d.x) / TAU + 0.5 - az; float v = acos(clamp(d.y, -1.0, 1.0)) / PI * 1024.0 / 528.0; v = min(v, 0.985);
	vec3 c = mix(textureLod(a, vec2(u, v), 0.0).rgb, textureLod(b, vec2(u, v), 0.0).rgb, mixv);
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.95, 1.0, 1.06) * 0.8, overcast); c *= energy;
	vec3 nc = mix(vec3(0.040, 0.056, 0.096), vec3(0.010, 0.018, 0.042), clamp(d.y * 1.6, 0.0, 1.0));
	if(night > 0.01 && !AT_CUBEMAP_PASS){ vec3 dq = d * 150.0; vec3 q = floor(dq); float s = h(q); float st = smoothstep(0.32, 0.05, length(fract(dq) - 0.5)); nc += step(0.9955, s) * st * vec3(0.9, 0.95, 1.0) * (0.25 + fract(s * 7919.0)) * 1.3 * smoothstep(0.03, 0.25, d.y) * (1.0 - overcast); { float m = dot(d, g_sund); nc += smoothstep(0.99984, 0.99989, m) * vec3(1.0, 0.97, 0.88) + pow(max(m, 0.0), 900.0) * 0.10; } }
	c = mix(c, nc, night); COLOR = mix(c, ground * energy, smoothstep(0.0, -0.12, d.y));
}
