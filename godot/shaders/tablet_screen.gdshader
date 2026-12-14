// KINETIC tablet screen (rerouted job c50). Shows the tablet SubViewport on the device screen quad.
// Unshaded with an emission boost so it reads in dark rooms and under bloom, a faint scanline, and a soft glass
// reflection streak that slides with the view angle. Linear filtering with mipmaps and anisotropy, so text stays
// readable at 1080p and 4K and at grazing angles.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform sampler2D screen_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float emission_energy = 1.35;
uniform float scanline = 0.035;
uniform float scanlines = 400.0;
uniform float streak = 0.06;
uniform float flash = 0.0;                     // 0 to 1, the white to cyan flash used by the play transition
uniform vec3 flash_color : source_color = vec3(0.3, 0.9, 1.0);
uniform float brightness = 1.0;                // 0 dims the screen fully (screen off)

void fragment() {
	vec3 col = texture(screen_tex, UV).rgb;
	// Scanline: very faint, a soft sine so it never aliases into moire at 4K.
	float line = 0.5 + 0.5 * sin(UV.y * scanlines * 6.2831853);
	col *= 1.0 - scanline * line;
	// Glass streak: a diagonal band whose position follows the view direction.
	vec3 v = normalize(VIEW);
	float pos = UV.x * 0.8 + UV.y * 0.6 + v.x * 0.6 + v.y * 0.4;
	float band = smoothstep(0.0, 0.08, 0.08 - abs(fract(pos * 0.5) - 0.55));
	col += vec3(streak) * band;
	// Edge fall off of the glass.
	vec2 e = min(UV, 1.0 - UV);
	col *= mix(0.88, 1.0, smoothstep(0.0, 0.03, min(e.x, e.y)));
	col = mix(col, flash_color * 1.6, clamp(flash, 0.0, 1.0));
	ALBEDO = col * emission_energy * brightness;
}
