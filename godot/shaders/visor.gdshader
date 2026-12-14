shader_type canvas_item;
// KINETIC visor glass (rerouted job c57). One full screen ColorRect, no viewport. Fakes a helmet visor: curved edge
// vignette, a chromatic rim, a soft reflection gradient, a thin curved frame line, a boot sweep and a damage flicker.

uniform vec4 hud_color : source_color = vec4(0.302, 0.902, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.251, 0.2, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.85;
uniform float frame_on : hint_range(0.0, 1.0) = 1.0;
uniform float boot : hint_range(0.0, 1.0) = 1.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float vignette = 0.55;
uniform float rim = 0.18;
uniform float reflection = 0.05;
uniform float aspect = 1.7778;

float hash(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void fragment() {
	vec2 uv = UV;
	// Damage: rows shift a little and flicker.
	float row = floor(uv.y * 48.0);
	float t = floor(TIME * 24.0);
	float jitter = (hash(row + t) - 0.5) * 0.02 * glitch * step(0.7, hash(row * 3.1 + t));
	uv.x += jitter;
	vec2 c = (uv - 0.5) * vec2(aspect, 1.0);
	// Curved visor edge: a squashed ellipse, dark past it.
	float d = length(c / vec2(aspect * 0.56, 0.6));
	float edge = smoothstep(0.78, 1.08, d);
	float a = edge * vignette;
	vec3 col = vec3(0.0);
	// Chromatic rim just inside the edge: red outside, the hud colour inside.
	float band = smoothstep(0.80, 0.9, d) * (1.0 - smoothstep(0.9, 1.0, d));
	col += mix(hud_color.rgb, vec3(1.0, 0.2, 0.25), smoothstep(0.86, 0.95, d)) * band * rim;
	a += band * rim * 0.6;
	// Thin frame line on the curve, drawn in by the boot sweep from the bottom up.
	float line = 1.0 - smoothstep(0.0, 0.004, abs(d - 0.86));
	float drawn = step(1.0 - uv.y, boot);
	col += hud_color.rgb * line * frame_on * drawn;
	a += line * frame_on * drawn * 0.8;
	// Soft reflection: a faint diagonal sheen at the top left.
	float sheen = smoothstep(0.25, 0.0, abs(uv.x * 0.6 + uv.y - 0.35)) * (1.0 - uv.y);
	col += vec3(sheen) * reflection;
	a += sheen * reflection;
	// Damage tint and flicker at the edges.
	col = mix(col, accent_color.rgb, glitch * edge * 0.7);
	a += glitch * edge * 0.25 * hash(t);
	COLOR = vec4(col, clamp(a, 0.0, 1.0) * opacity);
}
