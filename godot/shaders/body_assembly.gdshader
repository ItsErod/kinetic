shader_type spatial;
// KINETIC body assembly (D32). Put on a mesh for the length of an assembly: below the fill line the mesh is solid
// (the original albedo, roughness and metallic copied in), a bright band marks the line, and above it only glowing
// wire lines and the silhouette rim remain (everything else is discarded). fill runs 0 to 1 bottom to top.

uniform vec4 albedo : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.6;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform vec4 wire_color : source_color = vec4(0.35, 0.95, 1.0, 1.0);
uniform float glow = 3.0;
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float min_y = 0.0;
uniform float max_y = 2.0;
uniform float band = 0.04;
uniform float density = 18.0;
uniform float width = 0.06;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float line_y = mix(min_y - band, max_y + band, fill);
	float above = step(line_y, world_pos.y);
	vec3 g = abs(fract(world_pos * density) - 0.5);
	float wire = step(0.5 - width, max(max(g.x, g.y), g.z));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float edge = 1.0 - smoothstep(0.0, band, abs(world_pos.y - line_y));
	if (above > 0.5 && wire < 0.5 && rim < 0.55 && edge < 0.5) {
		discard;
	}
	ALBEDO = mix(albedo.rgb, vec3(0.0), above);
	ROUGHNESS = roughness;
	METALLIC = metallic * (1.0 - above);
	EMISSION = wire_color.rgb * glow * max(above * max(wire, rim), edge);
}
