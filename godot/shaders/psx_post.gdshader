shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float pixel_height = 270.0;
uniform float color_levels = 32.0;
uniform float dither_strength = 1.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec2 screen_size = 1.0 / SCREEN_PIXEL_SIZE;
	float aspect = screen_size.x / max(screen_size.y, 1.0);
	vec2 res = vec2(pixel_height * aspect, pixel_height);
	vec2 px = floor(SCREEN_UV * res);
	vec3 col = texture(screen_tex, (px + 0.5) / res).rgb;
	int bx = int(mod(px.x, 4.0));
	int by = int(mod(px.y, 4.0));
	float bayer = BAYER[by * 4 + bx] / 16.0 - 0.5;
	col += bayer * dither_strength / color_levels;
	col = floor(col * color_levels + 0.5) / color_levels;
	COLOR = vec4(col, 1.0);
}
