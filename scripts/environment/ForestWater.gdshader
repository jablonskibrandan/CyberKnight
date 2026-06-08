shader_type canvas_item;

uniform vec4 deep_color : source_color = vec4(0.03, 0.18, 0.30, 1.0);
uniform vec4 foam_color : source_color = vec4(0.42, 0.85, 0.95, 1.0);
uniform float wave_speed = 1.8;
uniform float wave_scale = 38.0;
uniform float foam_strength = 0.18;

void fragment() {
	vec2 uv = UV;
	float wave_a = sin((uv.x * wave_scale) + TIME * wave_speed);
	float wave_b = sin((uv.x * wave_scale * 0.45) - TIME * wave_speed * 1.7 + uv.y * 12.0);
	float stripes = smoothstep(0.72, 1.0, wave_a * 0.5 + wave_b * 0.5);
	vec3 color = mix(deep_color.rgb, foam_color.rgb, stripes * foam_strength + 0.12 * sin(uv.y * 26.0 + TIME * 2.0));
	COLOR = vec4(color, deep_color.a);
}
