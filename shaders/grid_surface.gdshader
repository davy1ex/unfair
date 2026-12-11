shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.22, 0.29, 0.41);
uniform vec3 grid_color : source_color = vec3(0.52, 0.61, 0.71);
uniform vec2 grid_count = vec2(18.0, 24.0);
uniform float line_width = 0.018;

void fragment() {
	vec2 grid_position = UV * grid_count;
	vec2 cell_position = fract(grid_position);
	vec2 edge_distance = min(cell_position, vec2(1.0) - cell_position);
	float distance_to_line = min(edge_distance.x, edge_distance.y);
	float antialias_width = max(fwidth(distance_to_line), 0.001);
	float line = 1.0 - smoothstep(line_width, line_width + antialias_width, distance_to_line);

	ALBEDO = mix(base_color, grid_color, line * 0.78);
	EMISSION = grid_color * line * 0.12;
	ROUGHNESS = 0.92;
}
