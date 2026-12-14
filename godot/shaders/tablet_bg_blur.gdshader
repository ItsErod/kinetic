// KINETIC tablet background blur (rerouted job c52). A full screen canvas_item pass on a CanvasLayer (60) while the
// tablet is raised: the world behind the tablet softens (mip blur, about 2.5 mips) and darkens a little. The tablet
// screen's own rectangle (clear_rect, in screen UV) stays sharp so the page text is never blurred.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float blur_lod = 2.5;
uniform float darken : hint_range(0.0, 1.0) = 0.25;
uniform vec4 clear_rect = vec4(0.0, 0.0, 0.0, 0.0);   // x0, y0, x1, y1 in screen UV; empty when x1 <= x0
uniform float clear_soft = 0.012;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 sharp = textureLod(screen_tex, uv, 0.0).rgb;
	vec2 px = SCREEN_PIXEL_SIZE * exp2(blur_lod) * 0.75;
	vec3 blurred = textureLod(screen_tex, uv, blur_lod).rgb * 0.4;
	blurred += textureLod(screen_tex, uv + vec2(px.x, px.y), blur_lod).rgb * 0.15;
	blurred += textureLod(screen_tex, uv + vec2(-px.x, px.y), blur_lod).rgb * 0.15;
	blurred += textureLod(screen_tex, uv + vec2(px.x, -px.y), blur_lod).rgb * 0.15;
	blurred += textureLod(screen_tex, uv + vec2(-px.x, -px.y), blur_lod).rgb * 0.15;
	float inside = 0.0;
	if (clear_rect.z > clear_rect.x) {
		vec2 lo = smoothstep(clear_rect.xy - clear_soft, clear_rect.xy, uv);
		vec2 hi = 1.0 - smoothstep(clear_rect.zw, clear_rect.zw + clear_soft, uv);
		inside = lo.x * lo.y * hi.x * hi.y;
	}
	float k = clamp(strength, 0.0, 1.0) * (1.0 - inside);
	vec3 col = mix(sharp, blurred * (1.0 - darken), k);
	COLOR = vec4(col, 1.0);
}
