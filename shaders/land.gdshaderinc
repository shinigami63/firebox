uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ngrass : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D nrock : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec4 portal[4];
global uniform float g_snow; global uniform float g_autumn; global uniform float g_wet;
varying vec3 wp; varying vec3 wn;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment(){
#ifdef PORTAL
	for(int i = 0; i < 4; i++){ vec3 d = wp - portal[i].xyz; vec2 f = vec2(cos(portal[i].w), sin(portal[i].w)); float al = dot(d.xz, f); float la = abs(dot(d.xz, vec2(-f.y, f.x))); if(al > -6.5 && al < 14.0 && la < 9.0 && d.y > -0.66 && d.y < 9.0 || al > -6.5 && al < 0.7 && la >= 9.0 && la < 18.0 && d.y > (la - 7.0) * 0.62 - 0.70 && d.y < 11.0) discard; }
#endif
	vec3 N = normalize(wn); float forest = COLOR.r, yard = COLOR.g, rock = COLOR.b, desert = COLOR.a, plains = UV.x, mount = UV.y;
	float dist = length(CAMERA_POSITION_WORLD - wp); float far = smoothstep(60.0, 420.0, dist); float vfar = smoothstep(700.0, 1500.0, dist);
	vec3 a2 = texture(tex, vec3(wp.zx * 0.031, 0.0)).rgb; vec3 a = a2; if(far < 0.98) a = mix(texture(tex, vec3(wp.xz * 0.23, 0.0)).rgb, a2, far); float mac = texture(tex, vec3(wp.xz * 0.0041, 2.0)).g; float mac2 = texture(tex, vec3(wp.xz * 0.00072, 2.0)).g;
	vec3 grass = mix(a, a2, 0.35 + 0.4 * far) * mix(vec3(0.95, 0.88, 0.95), vec3(1.55, 1.15, 1.05), smoothstep(0.08, 0.26, mac));
	grass = mix(vec3(dot(grass, vec3(0.35, 0.55, 0.1))) * vec3(1.18, 1.05, 0.62), grass, 0.62) * mix(0.86, 1.12, smoothstep(0.09, 0.19, mac2));
	grass = mix(grass, vec3(dot(grass, vec3(0.4, 0.5, 0.1))) * vec3(1.75, 1.30, 0.62), clamp(plains * 0.85 + (mac2 - 0.13) * 1.6 * plains, 0.0, 0.95));      // dry prairie
	grass = mix(grass, grass * vec3(1.55, 1.05, 0.5), g_autumn * 0.7);
	float ds = smoothstep(0.30, 0.62, desert + (mac - 0.13) * 1.5); vec3 c = grass; vec3 d1 = vec3(0.13); if(ds > 0.01 || yard > 0.02 || wp.y < 3.3) d1 = texture(tex, vec3(wp.xz * 0.2, 4.0)).rgb;
	if(ds > 0.01){ vec3 sand = (d1 * 0.55 + texture(tex, vec3(wp.xz * 0.013, 4.0)).rgb * 0.45); sand = vec3(dot(sand, vec3(0.34))) * mix(vec3(2.05, 1.18, 0.66), vec3(2.2, 1.42, 0.92), smoothstep(0.09, 0.2, mac)) * 1.25; c = mix(grass, sand, ds); }
	float rough = 0.95; vec3 dn = vec3(0.0); float nf = 1.0 - smoothstep(35.0, 80.0, dist); if(nf > 0.01) dn = (texture(ngrass, wp.xz * 0.23).xyz * 2.0 - 1.0) * nf; float ns = 0.55;
	if(forest > 0.02){ vec3 f = texture(tex, vec3(wp.xz * 0.19, 1.0)).rgb;  c = mix(c, mix(f, grass * 0.55, 0.45) * (1.0 - 0.45 * far), smoothstep(0.1, 0.7, forest) * 0.9); if(vfar > 0.01) c = mix(c, vec3(0.030, 0.052, 0.024) * (0.55 + 2.6 * texture(tex, vec3(wp.xz * 0.021, 1.0)).g), smoothstep(0.15, 0.6, forest) * vfar * 0.95); }
	float yd = yard * mix(0.75, 1.0, smoothstep(0.10, 0.20, mac)); if(yd > 0.02){ vec3 g = texture(tex, vec3(wp.xz * 0.35, 3.0)).rgb * 0.75; vec3 e = dot(mix(d1, g * 1.33, 0.55), vec3(0.34)) * vec3(1.78, 1.34, 0.92); c = mix(c, mix(e, g, smoothstep(0.62, 0.95, yard)), smoothstep(0.16, 0.6, yd + (a.g - 0.12) * 1.2)); }
	float rk = smoothstep(0.25, 0.7, rock + (a.r - 0.1) * 0.8);
	vec3 ng = normalize(cross(dFdy(wp), dFdx(wp))); ng *= sign(ng.y + 0.0001); rk = max(rk, smoothstep(0.34, 0.52, 1.0 - ng.y + (a.r - 0.1) * 0.6));      // cut so steep that no grass holds
	if(rk > 0.01){ vec2 ru = abs(N.x) > abs(N.z) ? wp.zy : wp.xy; vec3 r1 = texture(tex, vec3(ru * 0.085, 2.0)).rgb; vec3 r2 = texture(tex, vec3(ru * 0.016, 2.0)).rgb; vec3 r3 = texture(tex, vec3(ru * 0.0047, 2.0)).rgb; float cr = pow(r2.g / 0.14, 1.5) * pow(r3.g / 0.14, 1.2);
		vec3 rc = mix(r1, vec3(0.15, 0.135, 0.12), far * 0.7) * mix(0.8 + r2 * 1.6, vec3(cr), 0.35 + 0.5 * far); float st = 0.78 + 0.34 * sin(wp.y * 0.55 + mac * 18.0) * sin(wp.y * 0.21 + 1.3); rc = mix(rc, vec3(dot(rc, vec3(0.34))) * vec3(2.5, 1.12, 0.62) * st * 1.1, ds);
		c = mix(c, rc, rk); vec3 rn = mix(texture(nrock, ru * 0.085).xyz, texture(nrock, ru * 0.016).xyz, 0.3 + 0.6 * far) * 2.0 - 1.0; dn = mix(dn, rn, rk); ns = mix(ns, 1.1, rk); rough = mix(rough, 0.82, rk); }
	float shore = 1.0 - smoothstep(0.6, 3.2, wp.y); c = mix(c, vec3(0.36, 0.30, 0.21) * (0.7 + d1.g * 1.6), shore * (1.0 - rk) * (1.0 - yard * 0.9));
	float sn = clamp(g_snow * 1.6 * (1.0 - ds) + smoothstep(560.0, 760.0, wp.y + mac * 420.0), 0.0, 1.0); sn *= smoothstep(0.52, 0.8, N.y + (a.g - 0.12) * 0.8);
	c = mix(c, vec3(0.56, 0.61, 0.70) * (0.80 + 1.1 * mac + 1.0 * (a2.g - 0.12)), sn);
	c *= mix(1.0, 0.62, g_wet); rough = mix(rough, 0.45, g_wet * 0.6);
	N.xz += dn.xy * ns * (1.0 - far * 0.8 * (1.0 - rk)) * (1.0 - sn * 0.25); N = normalize(N);
	NORMAL = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz); ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.0;
}
