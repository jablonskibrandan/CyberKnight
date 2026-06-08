shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform float waterline_screen_y = 0.58;
uniform vec4 water_tint : source_color = vec4(0.20, 0.62, 0.48, 0.62);
uniform float distortion_strength = 0.070;
uniform float wave_speed = 1.35;
uniform float surface_highlight_strength = 0.24;

float wave_noise(vec2 uv) {
	float a = sin((uv.y * 52.0) + TIME * wave_speed);
	float b = sin((uv.y * 107.0) - TIME * wave_speed * 0.65);
	float c = sin((uv.x * 35.0) + TIME * wave_speed * 0.35);
	return (a + b * 0.5 + c * 0.25) / 1.75;
}

void fragment() {
	vec2 screen_uv = SCREEN_UV;

	float depth = clamp((screen_uv.y - waterline_screen_y) / max(0.001, 1.0 - waterline_screen_y), 0.0, 1.0);

	vec2 reflection_uv = screen_uv;
	reflection_uv.y = waterline_screen_y - (screen_uv.y - waterline_screen_y);

	float distortion = distortion_strength * (0.25 + depth * 1.35);
	float n = wave_noise(UV * vec2(1.0, 1.6));

	reflection_uv.x += n * distortion;
	reflection_uv.y += sin(UV.x * 38.0 + TIME * 1.5) * distortion * 0.25;

	vec4 reflected = texture(screen_texture, reflection_uv);

	float reflection_alpha = mix(0.62, 0.18, depth);
	vec3 color = mix(reflected.rgb, water_tint.rgb, 0.50 + depth * 0.30);

	float surface_band = 1.0 - smoothstep(0.0, 0.045, depth);
	float shimmer = pow(max(0.0, sin(UV.x * 160.0 + TIME * 4.0) * 0.5 + 0.5), 8.0);

	color += vec3(surface_band * shimmer * surface_highlight_strength);

	COLOR = vec4(color, water_tint.a * reflection_alpha + 0.18);
}