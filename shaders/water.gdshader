shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque, specular_schlick_ggx;
// Mobile-friendly animated water (works in the Compatibility renderer):
// vertex waves, procedural ripple normals, fresnel tint, shoreline foam derived
// analytically from the island ellipse (no depth-texture read needed).

uniform vec4 shallow_color : source_color = vec4(0.10, 0.48, 0.55, 1.0);
uniform vec4 deep_color : source_color = vec4(0.02, 0.17, 0.30, 1.0);
uniform vec4 foam_color : source_color = vec4(0.92, 0.97, 1.0, 1.0);
uniform vec2 island_radius = vec2(23.0, 23.0);
uniform float wave_height = 0.10;
uniform float wave_speed = 0.8;
uniform float opacity = 0.86;
uniform float roughness_value = 0.08;
uniform float foam_amount = 1.0;

varying vec3 world_pos;
varying float wave_h;

float waves(vec2 p, float t) {
	float h = sin(p.x * 0.35 + t * 1.1) * 0.5;
	h += sin(p.y * 0.52 - t * 0.9 + p.x * 0.17) * 0.35;
	h += sin((p.x + p.y) * 0.9 + t * 1.7) * 0.15;
	return h * wave_height;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * wave_speed;
	wave_h = waves(world_pos.xz, t);
	VERTEX.y += wave_h;
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 p = world_pos.xz;
	// analytic ripple normal
	float dx = cos(p.x * 0.35 + t * 1.1) * 0.35 * 0.5 + cos((p.x + p.y) * 0.9 + t * 1.7) * 0.9 * 0.15
		+ cos(p.y * 0.52 - t * 0.9 + p.x * 0.17) * 0.17 * 0.35
		+ cos(p.x * 2.3 + t * 2.2) * 0.04 + cos(p.y * 3.1 - t * 1.8) * 0.02;
	float dz = cos(p.y * 0.52 - t * 0.9 + p.x * 0.17) * 0.52 * 0.35 + cos((p.x + p.y) * 0.9 + t * 1.7) * 0.9 * 0.15
		+ cos(p.y * 2.7 + t * 1.9) * 0.04 + cos(p.x * 3.3 - t * 2.4) * 0.02;
	vec3 n = normalize(vec3(-dx * wave_height * 6.0, 1.0, -dz * wave_height * 6.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float d = length(p / island_radius);          // 1.0 at the shoreline
	float shore = smoothstep(1.35, 0.95, d);       // 1 near the beach
	vec3 base = mix(deep_color.rgb, shallow_color.rgb, clamp(shore + wave_h * 2.0, 0.0, 1.0));
	base = mix(base, shallow_color.rgb * 1.25, fresnel * 0.5);
	// foam band that pulses toward the shore
	float ring = abs(d - (1.02 + 0.03 * sin(t * 1.4 + d * 20.0)));
	float foam = smoothstep(0.07, 0.0, ring) * foam_amount;
	foam += smoothstep(0.22, 0.0, abs(d - 1.0)) * 0.25 * foam_amount * (0.6 + 0.4 * sin(p.x * 1.7 + p.y * 1.3 + t * 2.0));
	// sparkle on wave crests
	foam += smoothstep(0.55, 1.0, wave_h / (wave_height + 0.001)) * 0.25 * foam_amount;
	foam = clamp(foam, 0.0, 1.0);
	ALBEDO = mix(base, foam_color.rgb, foam);
	ROUGHNESS = mix(roughness_value, 0.7, foam);
	METALLIC = 0.0;
	SPECULAR = 0.55;
	ALPHA = clamp(mix(opacity - shore * 0.18, 1.0, foam) + fresnel * 0.1, 0.0, 1.0);
}
