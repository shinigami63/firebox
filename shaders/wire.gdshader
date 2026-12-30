shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Telegraph wire: always a few pixels wide on screen, soft edges, and fainter instead of thinner with distance.
varying float side; varying float str;
void vertex(){
	vec3 c = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 d = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec3 n = normalize(cross(d, normalize(c)));
	float px = -c.z * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y); px = abs(px); float real = 0.012; float hw = max(real, px * 1.6); str = clamp(real * 1.8 / hw, 0.0, 1.0) * (1.0 - smoothstep(200.0, 320.0, -c.z)); side = UV.x; VERTEX = c + n * side * hw; MODELVIEW_MATRIX = mat4(1.0);
}
void fragment(){ ALBEDO = vec3(0.03, 0.03, 0.032); ALPHA = str * (1.0 - smoothstep(0.25, 1.0, abs(side))) * 0.9; }
