shader_type spatial;
uniform sampler2D n : hint_normal, filter_linear_mipmap, repeat_enable; varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){ vec3 a = texture(n, wp.xz * 0.021 + vec2(TIME * 0.011, TIME * 0.007)).xyz + texture(n, wp.zx * 0.0047 - vec2(TIME * 0.004, 0.0)).xyz + texture(n, wp.xz * 0.11 + vec2(0.0, TIME * 0.03)).xyz - 1.5; float d = length(CAMERA_POSITION_WORLD - wp); float k = 0.35 * exp(-d * 0.0009) + 0.03; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(a.x * k, 1.0, a.y * k)), 0.0)).xyz); ALBEDO = vec3(0.022, 0.060, 0.078) + vec3(0.02, 0.05, 0.045) * smoothstep(0.1, 0.5, a.x + a.y); ROUGHNESS = mix(0.10, 0.32, smoothstep(200.0, 4000.0, d)); SPECULAR = 0.55; }
