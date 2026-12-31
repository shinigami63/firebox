shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// flames in an open fire: the tips lick to and fro and the colour runs from yellow at the foot to red at the top
void vertex(){ float h = 1.0 - UV.y; float t = TIME * 6.5 + VERTEX.x * 31.0; float k = h * h; VERTEX.x += (sin(t) + sin(t * 1.7 + 1.3)) * 0.022 * k; VERTEX.y *= 1.0 + 0.16 * sin(t * 0.83 + VERTEX.x * 17.0) * h; }
void fragment(){ float h = 1.0 - UV.y; float side = 1.0 - smoothstep(0.12, 0.5, abs(UV.x - 0.5)); vec3 c = mix(vec3(1.0, 0.42, 0.07), vec3(0.80, 0.09, 0.01), smoothstep(0.05, 0.9, h)); ALBEDO = c * side * (1.0 - smoothstep(0.35, 1.0, h)) * (0.85 + 0.15 * sin(TIME * 11.0 + UV.x * 9.0)) * 0.62; }
