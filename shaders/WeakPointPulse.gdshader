shader_type canvas_item;

uniform vec4 glow_color : source_color = vec4(1.0, 0.6, 0.1, 1.0);
uniform float pulse_speed = 3.0;
uniform float glow_strength = 0.45;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float pulse = (sin(TIME * pulse_speed) * 0.5 + 0.5);
	vec3 glow = glow_color.rgb * pulse * glow_strength;
	COLOR = vec4(tex.rgb + glow, tex.a);
}
