shader_type spatial;
uniform sampler2D t : source_color, filter_linear_mipmap;
void fragment(){ vec4 c = texture(t, vec2(UV.x, UV.y)); if(c.a < 0.4) discard; ALBEDO = c.rgb; ROUGHNESS = 0.35; EMISSION = c.rgb * 0.10; }
