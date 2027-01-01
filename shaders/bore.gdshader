shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
// The inside of a tunnel. COLOR.r = gravel floor, COLOR.g = rib of bigger stones. UV.x = metres from the mouth, UV.y = metres round the wall, UV2 = across and up from the rails.
uniform sampler2DArray tex : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform float len = 100.0; uniform float gap = 36.0; uniform float first = 18.0;
global uniform vec4 g_amb; global uniform vec4 g_sun;
varying vec2 at; varying vec3 kind;
void vertex(){ at = UV2; kind = COLOR.rgb; }
void fragment(){
	float fl = step(0.5, kind.r); vec2 uv = fl > 0.5 ? vec2(UV.x, UV.y) * 0.42 : UV * (kind.g > 0.5 ? 0.34 : 0.25); vec3 t = texture(tex, vec3(uv, fl > 0.5 ? 3.0 : 2.0)).rgb; if(fl > 0.5) t = vec3(dot(t, vec3(0.33))) * vec3(1.05, 0.98, 0.90);
	float g = texture(grime, UV * 0.06).r; float g2 = texture(grime, UV * vec2(0.5, 0.11) + 0.3).g; vec3 c = t * (kind.g > 0.5 ? 1.25 : 1.05);
	float soot = smoothstep(3.6, 5.9, at.y) * (0.55 + 0.45 * g); c *= mix(vec3(1.0), vec3(0.30, 0.28, 0.27), soot);                       // black crown where the chimneys pass
	float damp = smoothstep(0.50, 0.72, g2 * 0.6 + g * 0.5) * (1.0 - soot) * (1.0 - fl); c *= mix(1.0, 0.52, damp); c = mix(c, vec3(0.20, 0.21, 0.17) * 0.6, smoothstep(0.78, 0.92, g2) * damp * 0.5);
	c *= mix(1.0, 0.6, smoothstep(0.6, -0.7, at.y) * (1.0 - fl)); ALBEDO = c; ROUGHNESS = mix(0.92, 0.38, damp); SPECULAR = 0.25;
	float x = mod(UV.x - first + gap * 0.5, gap) - gap * 0.5; vec3 d = vec3(x, at.y - 2.55, at.x - 2.45); float r2 = dot(d, d); float n = clamp(0.35 + 0.65 * (abs(d.z) + 0.4) / sqrt(r2 + 0.2), 0.0, 1.0);
	vec3 lamp = vec3(1.0, 0.60, 0.27) * (1.9 / (1.0 + r2 * 0.55) + 0.20 / (1.0 + r2 * 0.05)) * n;
	float e = min(UV.x, len - UV.x); vec3 day = (g_amb.rgb * 0.9 + g_sun.rgb * 0.25) * (exp(-e * 0.16) + 0.10 * exp(-e * 0.035));
	EMISSION = c * (lamp + day + vec3(0.016, 0.014, 0.012));
}
