shader_type spatial;
// One material for every built object. COLOR.r = baked ambient occlusion, COLOR.g = material id.
uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform vec4 pal[32];      // rgb colour (linear), a = roughness
uniform vec4 prm[32];      // x metal, y texture layer (-1 none), z texture scale, w emission
instance uniform vec4 livery : source_color = vec4(0.035, 0.12, 0.07, 1.0);
instance uniform vec4 body : source_color = vec4(0.34, 0.055, 0.03, 1.0);
instance uniform float wear = 0.25;
instance uniform float lit = 0.0;     // windows glow at night
instance uniform float wetdust = 1.0;
instance uniform vec3 org = vec3(0.0); // where this part sits on its vehicle
instance uniform float cab = 0.0;     // 1 for the engine: lights the inside of the cab
global uniform vec4 g_amb; global uniform vec3 g_fwd;
instance uniform float room = 0.0;    // 1 for the inside of a building: soft light from windows and lamps
global uniform vec4 g_room; global uniform vec3 g_roomd;
instance uniform float amb = 1.0;     // 1 outside, near 0 inside the tunnel
global uniform float g_snow; global uniform float g_night; global uniform float g_wet; global uniform float g_fire; global uniform float g_door;
varying vec3 op; varying vec3 on; varying flat int id; varying float upn; varying vec3 wp;
void vertex(){
	id = int(COLOR.g * 32.0); op = VERTEX; on = NORMAL;
	// thin bright trim is kept about a pixel and a half wide from afar, so it stays a line instead of dots
	if(id == 2 || id == 3){ float px = abs((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y); VERTEX += NORMAL * clamp(px * (id == 3 ? 0.85 : 0.6) - 0.004, 0.0, 0.05); }
	upn = normalize(MODEL_NORMAL_MATRIX * NORMAL).y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment(){
	vec4 p = pal[id]; vec4 m = prm[id]; vec3 a = abs(on);
	vec2 uv = (a.x > a.y && a.x > a.z) ? op.zy : ((a.y > a.z) ? op.xz : op.xy);
	vec3 c = p.rgb; float r = p.a; float bump = 0.0;
	if(id == 0) c = livery.rgb; else if(id == 4) c = body.rgb;
	if(m.y >= 0.0){ vec3 t = texture(tex, vec3(uv * m.z, m.y)).rgb; c *= t * 2.6; bump = dot(t, vec3(0.33)); }
	float g = texture(grime, uv * 0.37).r; float g2 = texture(grime, uv * 1.7 + 0.3).g;
	float w = wear;
	if(id < 5 || id == 16 || id == 1){
		float low = clamp(1.0 - (op.y + org.y) * 0.62, 0.0, 1.0) * w;
		c = mix(c, vec3(0.105, 0.075, 0.05), clamp(low * (0.35 + g) * 1.1, 0.0, 0.85));
		float rust = smoothstep(1.16 - w * 0.55, 1.26 - w * 0.48, g * 0.65 + g2 * 0.45);
		c = mix(c, vec3(0.16, 0.06, 0.025) * (0.6 + g2), rust);
		r = clamp(r + (g - 0.4) * 0.30 + rust * 0.4 + low * 0.35, 0.08, 1.0);
		METALLIC = m.x * (1.0 - rust) * (1.0 - low * 0.7);
		c *= 0.86 + 0.28 * g2;
	} else { METALLIC = m.x; c *= 0.9 + 0.2 * g2; }
	if((id == 0 || id == 4 || id == 18) && wetdust > 1.5 && a.y < 0.5 && room < 0.5){ float fy = fract(op.y / 0.165); float fd = 1.0 - smoothstep(10.0, 42.0, -VERTEX.z); c *= (0.86 + 0.22 * texture(grime, vec2(uv.x * 0.05, floor(op.y / 0.165) * 0.137)).r) * (1.0 - 0.45 * smoothstep(0.86, 0.97, fy) * fd); c *= mix(1.0, 0.8, smoothstep(0.55, 0.8, texture(grime, uv * vec2(0.31, 0.06)).g)); r = max(r, 0.72); }
	if(id == 0 || id == 4 || id == 1) r = max(r, 0.40);
	float ao = COLOR.r;
	float sn = smoothstep(0.55, 0.8, upn + (g - 0.5) * 0.3) * g_snow * step(0.75, ao) * min(wetdust, 1.0);
	c = mix(c, vec3(0.60, 0.65, 0.73), sn); r = mix(r, 0.9, sn);
	r = mix(r, r * 0.45, g_wet * 0.8 * step(0.0, upn));
	if(bump > 0.0){ vec3 dpx = dFdx(VERTEX), dpy = dFdy(VERTEX); float hx = dFdx(bump), hy = dFdy(bump); vec3 r1 = cross(dpy, NORMAL), r2 = cross(NORMAL, dpx); float det = dot(dpx, r1); vec3 gr = sign(det) * (hx * r1 + hy * r2); float k = (id == 5 || id == 15 ? 0.012 : 0.035) * clamp(1.0 - length(VERTEX) / 22.0, 0.0, 1.0); NORMAL = normalize(abs(det) * NORMAL - k * gr); }
	ALBEDO = c * mix(0.62, 1.0, ao); ROUGHNESS = r; AO = ao * amb * mix(0.66, 1.0, upn * 0.5 + 0.5); AO_LIGHT_AFFECT = 0.25 * step(0.9, amb); SPECULAR = (id == 0 || id == 4 || id == 1 ? 0.2 : 0.5) * mix(0.25, 1.0, amb);
	vec3 e = vec3(0.0);
	if(id == 6){ e = vec3(1.0, 0.55, 0.2) * lit * g_night * 1.6; METALLIC = 0.0; }
	if(id == 19){ e = vec3(1.0, 0.66, 0.32) * (0.25 + 3.2 * g_night); }
	if(id == 7){ float fl = 0.8 + 0.2 * sin(TIME * 13.0 + op.y * 20.0) * sin(TIME * 7.3 + op.z * 14.0); e = mix(vec3(0.5, 0.04, 0.0), vec3(3.4, 1.15, 0.22), g_fire) * (0.15 + g_fire) * fl * (0.7 + g * 0.8); }
	if(cab > 0.5){
		vec3 q = op + org; vec3 inn = smoothstep(vec3(-5.0, 1.45, -1.56), vec3(-4.8, 1.6, -1.50), q) * (1.0 - smoothstep(vec3(-2.66, 4.28, 1.50), vec3(-2.60, 4.34, 1.56), q)); float k = inn.x * inn.y * inn.z;
		if(k > 0.01){
			float outer = smoothstep(1.46, 1.52, abs(q.z)) * step(0.0, on.z * sign(q.z)) * step(0.7, abs(on.z)); k *= 1.0 - outer;
			float win = 0.62 + 0.30 * max(0.0, -on.x) + 0.22 * max(0.0, -on.z * sign(q.z)) + 0.12 * on.y; float hgt = mix(0.62, 1.0, smoothstep(1.6, 2.9, q.y));
			vec3 day = g_amb.rgb * vec3(1.02, 1.0, 0.96) * win * hgt * mix(0.05, 1.05, amb); vec3 lv = vec3(-3.75, 3.95, 0.0) - q; float ld = dot(lv, lv); float dk = max(g_night, 1.0 - amb);
			vec3 lamp = vec3(1.0, 0.60, 0.28) * dk * (0.35 + 0.65 * max(0.0, dot(normalize(lv), on))) * 1.15 / (0.8 + ld); vec3 fv = vec3(-2.95, 2.12, 0.0) - q; float fd = dot(fv, fv);
			vec3 emb = vec3(1.0, 0.36, 0.09) * g_fire * (0.25 + 0.75 * max(0.0, dot(normalize(fv), on))) * (0.05 + g_door * 1.5) / (0.5 + fd);
			// what polished metal and paint mirror inside the cab: bright windows at the sides and behind, dark roof and floor
			vec3 Nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 Vw = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz); vec3 rv = reflect(-Vw, Nw); vec3 fx = normalize(MODEL_MATRIX[0].xyz); vec3 fz = normalize(MODEL_MATRIX[2].xyz); if(length(org) > 0.01) { fz = normalize(cross(g_fwd, vec3(0.0, 1.0, 0.0))); fx = g_fwd; }
			float sd = abs(dot(rv, fz)); float bk = max(0.0, -dot(rv, fx)); float band = smoothstep(-0.22, 0.02, rv.y) * (1.0 - smoothstep(0.42, 0.72, rv.y)); float refl = band * max(smoothstep(0.35, 0.75, sd), smoothstep(0.55, 0.9, bk) * 0.7);
			vec3 env = g_amb.rgb * (0.10 + refl * 2.1) * mix(0.05, 1.0, amb) + vec3(1.0, 0.62, 0.3) * dk * (0.05 + 1.6 * smoothstep(0.80, 0.97, dot(rv, normalize(lv)))) + vec3(1.0, 0.36, 0.09) * g_fire * (0.03 + g_door * 2.0) * smoothstep(0.55, 0.95, dot(rv, normalize(fv)));
			float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0); float gloss = (1.0 - r) * (1.0 - r);
			e += k * mix(0.45, 1.0, ao) * (c * (day * 1.45 + lamp + emb) * (1.0 - m.x * 0.88) + env * mix(vec3(0.05 + 0.4 * fr) * gloss, c * 1.05, m.x)); } }
	if(room > 0.5){ vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); e += c * g_room.rgb * (0.50 + 0.42 * max(0.0, dot(nw, g_roomd)) + 0.16 * max(0.0, -dot(nw, g_roomd)) + 0.14 * nw.y) * mix(0.30, 1.12, ao); }
	EMISSION = e;
}
