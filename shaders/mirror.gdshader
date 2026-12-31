shader_type spatial;
render_mode unshaded, shadows_disabled;
// The bar mirror. A picture of the empty room, taken from the glass, is looked up where the mirrored line of sight meets the walls of the room, so it shifts as you walk by.
uniform sampler2D room : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 lo = vec3(-8.2, -1.95, 0.0);
uniform vec3 hi = vec3(3.2, 1.35, 10.5);
varying vec3 p; varying vec3 c;
void vertex(){ p = VERTEX; c = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz; }
void fragment(){
	vec3 d = normalize(p - c); d.z = abs(d.z); vec3 e = mix(lo, hi, step(0.0, d)); vec3 t = (e - p) / (d + sign(d + 1e-6) * 1e-5); vec3 h = p + d * min(t.x, min(t.y, t.z));
	vec2 u = vec2(0.5 - h.x / max(h.z, 0.05) * 0.25, 0.5 - h.y / max(h.z, 0.05) * 0.5);
	float old = smoothstep(0.35, 0.5, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));      // the silver has gone a little at the edge
	ALBEDO = texture(room, clamp(u, 0.005, 0.995)).rgb * vec3(0.80, 0.83, 0.80) * (1.0 - 0.35 * old) + vec3(0.006, 0.007, 0.008);
}
