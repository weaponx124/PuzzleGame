// Ink outlines for the cartoon look, the "inverted hull" way: every mesh in a level gets this as
// its material_overlay (scripts/levels/level.gd), which draws its back faces pushed out a few
// pixels along the normal in a dark ink colour. The lines keep a steady width on screen and
// thin out with distance so far walls stay clean.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec4 ink : source_color = vec4(0.12, 0.07, 0.05, 1.0);
uniform float width_px = 2.8;
uniform float fade_start = 4.0;
uniform float fade_end = 11.0;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view;
	vec3 n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 dir = (PROJECTION_MATRIX * vec4(n, 0.0)).xy;
	float len = length(dir);
	if (len > 1e-5) {
		float fade = 1.0 - smoothstep(fade_start, fade_end, -view.z);
		clip.xy += dir / len * width_px * fade * 2.0 / VIEWPORT_SIZE * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	ALBEDO = ink.rgb;
}
