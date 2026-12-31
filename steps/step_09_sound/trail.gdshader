shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void fragment() {
	ALBEDO = COLOR.rgb * 2.0;
	ALPHA = COLOR.a * sin(UV.y * PI);     // both edges fade out
}
