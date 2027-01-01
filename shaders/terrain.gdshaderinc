uniform sampler2D hmap : filter_nearest, repeat_disable;
uniform sampler2D nmap : filter_linear_mipmap, repeat_disable;
uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ngrass : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrock : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 portal[12];  // xyz position of the tunnel mouth, w = heading inwards
global uniform vec3 g_cam; global uniform float g_snow; global uniform float g_autumn; global uniform float g_wet;
uniform float cell = 4.0; uniform float mend = 1e9;
varying vec3 wp;
float hget(vec2 xz){ ivec2 i = clamp(ivec2(floor((xz + 2048.0) / 4.0 + 0.5)), ivec2(0), ivec2(1024)); return texelFetch(hmap, i, 0).r; }
void vertex(){
	vec3 w = (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.z, 1.0)).xyz; float h = hget(w.xz); float dc = length(w.xz - g_cam.xz); float mt = smoothstep(mend * 0.62, mend, dc);
	if(mt > 0.0){ // ease into the coarser grid before the chunk switches, so nothing pops
		ivec2 g = ivec2(floor((w.xz + 2048.0) / cell + 0.5)); bvec2 o = bvec2((g.x & 1) == 1, (g.y & 1) == 1); vec2 e = vec2(o.x ? cell : 0.0, o.y ? -cell : 0.0);
		if(o.x || o.y) h = mix(h, 0.5 * (hget(w.xz + e) + hget(w.xz - e)), mt); }
	w.y = h + VERTEX.y; wp = w; VERTEX = w - MODEL_MATRIX[3].xyz; NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment(){
#ifdef PORTAL
	for(int i = 0; i < 12; i++){ vec3 d = wp - portal[i].xyz; vec2 f = vec2(cos(portal[i].w), sin(portal[i].w)); float al = dot(d.xz, f); float la = abs(dot(d.xz, vec2(-f.y, f.x))); if(al > -6.5 && al < 14.0 && la < 9.0 && d.y > -0.66 && d.y < 9.0 || al > -6.5 && al < 0.7 && la >= 9.0 && la < 18.0 && d.y > (la - 7.0) * 0.62 - 0.70 && d.y < 11.0) discard; }
#endif
	vec2 uv = (wp.xz + 2050.0) / 4100.0; vec3 n3 = texture(nmap, uv).rgb; vec3 s = texture(splat, uv).rgb;
	vec3 N = vec3(n3.r * 2.0 - 1.0, 0.0, n3.g * 2.0 - 1.0); N.y = sqrt(max(0.05, 1.0 - dot(N.xz, N.xz)));
	float dist = length(CAMERA_POSITION_WORLD - wp); float far = smoothstep(60.0, 420.0, dist);
	vec3 a2 = texture(tex, vec3(wp.zx * 0.031, 0.0)).rgb; vec3 a = a2; if(far < 0.98) a = mix(texture(tex, vec3(wp.xz * 0.23, 0.0)).rgb, a2, far);
	float mac = texture(tex, vec3(wp.xz * 0.0041, 2.0)).g;                 // broad colour variation
	vec3 grass = mix(a, a2, 0.35 + 0.4 * far) * mix(vec3(0.95, 0.88, 0.95), vec3(1.55, 1.15, 1.05), smoothstep(0.08, 0.26, mac));
	grass = mix(grass, grass * vec3(1.55, 1.05, 0.5), g_autumn * 0.7);
	vec3 c = grass; float rough = 0.95; vec3 dn = vec3(0.0); float nf = 1.0 - smoothstep(35.0, 80.0, dist); if(nf > 0.01) dn = (texture(ngrass, wp.xz * 0.23).xyz * 2.0 - 1.0) * nf; float ns = 0.55;
	if(s.r > 0.02){ vec3 f = texture(tex, vec3(wp.xz * 0.19, 1.0)).rgb; c = mix(c, mix(f, grass * 0.55, 0.45) * (1.0 - 0.45 * far), smoothstep(0.1, 0.7, s.r) * 0.9); c *= mix(1.0, 0.72, s.r * far); }
	s.g *= mix(mix(0.62, 1.0, smoothstep(0.10, 0.20, mac)), 1.12, smoothstep(0.7, 0.9, s.g)); if(s.g > 0.02){ vec3 g = texture(tex, vec3(wp.xz * 0.35, 3.0)).rgb * 0.75; vec3 d = texture(tex, vec3(wp.xz * 0.2, 4.0)).rgb; vec3 e = dot(mix(d, g * 1.33, 0.55), vec3(0.34)) * vec3(1.78, 1.34, 0.92); c = mix(c, mix(e, g, smoothstep(0.62, 0.92, s.g)), smoothstep(0.30, 0.85, s.g + (a.g - 0.12) * 1.5)); }
	float rk = smoothstep(0.25, 0.7, s.b + (a.r - 0.1) * 0.8);
	vec3 ng = normalize(cross(dFdy(wp), dFdx(wp))); ng *= sign(ng.y + 0.0001); rk = max(rk, smoothstep(0.34, 0.52, 1.0 - ng.y + (a.r - 0.1) * 0.6));      // cut so steep that no grass holds
	N = normalize(mix(N, ng, smoothstep(0.12, 0.40, length(ng - N)) * (1.0 - far)));
	if(rk > 0.01){ vec2 ru = abs(N.x) > abs(N.z) ? wp.zy : wp.xy; vec3 r1 = texture(tex, vec3(ru * 0.085, 2.0)).rgb; vec3 r2 = texture(tex, vec3(ru * 0.016, 2.0)).rgb; vec3 r3 = texture(tex, vec3(ru * 0.0047, 2.0)).rgb; float cr = pow(r2.g / 0.14, 1.5) * pow(r3.g / 0.14, 1.2); c = mix(c, mix(r1, vec3(0.15, 0.135, 0.12), far * 0.7) * mix(0.8 + r2 * 1.6, vec3(cr), 0.35 + 0.5 * far), rk); vec3 rn = mix(texture(nrock, ru * 0.085).xyz, texture(nrock, ru * 0.016).xyz, 0.3 + 0.6 * far) * 2.0 - 1.0; dn = mix(dn, rn, rk); ns = mix(ns, 1.1, rk); rough = mix(rough, 0.82, rk); }
	float sn = clamp(g_snow * 1.6 + smoothstep(330.0, 440.0, wp.y + mac * 260.0) , 0.0, 1.0); sn *= smoothstep(0.52, 0.8, N.y + (a.g - 0.12) * 0.8);
	c = mix(c, vec3(0.56, 0.61, 0.70) * (0.80 + 1.1 * mac + 1.0 * (a2.g - 0.12)), sn);
	c *= mix(1.0, 0.62, g_wet); rough = mix(rough, 0.45, g_wet * 0.6);
	N.xz += dn.xy * ns * (1.0 - far * 0.8 * (1.0 - rk)) * (1.0 - sn * 0.25); N = normalize(N);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); float ao = n3.b; ALBEDO = c * mix(0.55, 1.0, ao); ROUGHNESS = rough; SPECULAR = 0.0; AO = ao; AO_LIGHT_AFFECT = 0.2;
}
