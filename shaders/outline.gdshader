shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

uniform vec4 color : source_color = vec4(0.08, 0.07, 0.06, 1.0);
uniform float width_px = 2.2;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 vn = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
	vec2 off = (PROJECTION_MATRIX * vec4(vn, 0.0)).xy;
	float l = length(off);
	if (l > 0.0001) {
		off /= l;
	}
	clip.xy += off * width_px * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = color.rgb;
}
