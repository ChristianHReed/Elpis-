shader_type spatial;
render_mode cull_back;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_tint : source_color = vec4(0.55, 0.6, 0.85, 1.0);
uniform bool flat_shade = true;
uniform float emission_strength = 0.0;
uniform float rim_strength = 0.18;
uniform float flash = 0.0;

void fragment() {
	vec3 base = albedo.rgb * COLOR.rgb;
	ALBEDO = mix(base, vec3(1.0, 0.95, 0.85), flash);
	if (flat_shade) {
		NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = base * emission_strength + vec3(flash * 0.6);
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float shadow = smoothstep(0.2, 0.6, ATTENUATION);
	float lit = smoothstep(0.0, 0.06, d) * shadow;
	float hi = smoothstep(0.62, 0.68, d) * shadow * 0.12;
	vec3 c = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += c * (lit * 0.9 + hi);
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * smoothstep(0.0, 0.3, d);
	DIFFUSE_LIGHT += c * r * rim_strength;
}
