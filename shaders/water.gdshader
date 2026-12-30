shader_type spatial;
render_mode cull_disabled;
uniform sampler2D n : hint_normal, filter_linear_mipmap, repeat_enable; uniform vec3 deep : source_color = vec3(0.05, 0.12, 0.12);
global uniform float g_snow;
void fragment(){ vec2 u = UV; vec3 a = texture(n, vec2(u.x * 1.4, u.y * 0.11 - TIME * 0.16)).xyz + texture(n, vec2(u.x * 2.3 + 0.4, u.y * 0.19 - TIME * 0.24)).xyz - 1.0; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(a.x * 0.5, 0.0, a.y * 0.5, 0.0)).xyz * 0.5); float e = abs(u.x - 0.5) * 2.0; float foam = smoothstep(0.80, 1.0, e + a.x * 0.18) * 0.5 + smoothstep(1.02, 1.22, a.x + a.y + 0.55) * 0.25; ALBEDO = mix(deep, vec3(0.7, 0.76, 0.76), foam); ROUGHNESS = 0.07 + foam * 0.6; SPECULAR = 0.6; METALLIC = 0.0; }
