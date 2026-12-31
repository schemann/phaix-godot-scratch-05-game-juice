shader_type spatial;
// The floor of the test room, with a thin line every metre.

uniform vec3 ground : source_color = vec3(0.08, 0.23, 0.25);
uniform vec3 line_colour : source_color = vec3(0.14, 0.35, 0.38);

varying vec2 metres;

void vertex() {
	metres = VERTEX.xz;
}

void fragment() {
	vec2 to_line = abs(fract(metres) - 0.5);
	vec2 line = smoothstep(0.5 - 1.5 * fwidth(metres), vec2(0.5), to_line);
	ALBEDO = mix(ground, line_colour, max(line.x, line.y));
	ROUGHNESS = 0.9;
}
