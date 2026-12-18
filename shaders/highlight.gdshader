// Additive rim glow laid over whatever a player is aiming at (see scripts/fx/highlight.gd).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.7, 0.35, 1.0);
uniform float strength = 0.55;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float pulse = 0.8 + 0.2 * sin(TIME * 4.0);
	ALBEDO = tint.rgb * (rim * strength + 0.06) * pulse;
}
