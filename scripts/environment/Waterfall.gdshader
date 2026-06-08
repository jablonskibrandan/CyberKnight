shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.08, 0.32, 0.52, 0.82);
uniform vec4 streak_color : source_color = vec4(0.72, 0.95, 1.0, 0.95);
uniform float speed = 2.8;
uniform float scale = 18.0;

void fragment() {
	vec2 uv = UV;
	float flow = fract(uv.y * scale + TIME * speed + sin(uv.x * 18.0) * 0.12);
	float streak = smoothstep(0.0, 0.12, flow) * (1.0 - smoothstep(0.12, 0.20, flow));
	float side = smoothstep(0.0, 0.08, uv.x) * (1.0 - smoothstep(0.92, 1.0, uv.x));
	vec3 color = mix(base_color.rgb, streak_color.rgb, streak * side);
	COLOR = vec4(color, base_color.a);
}
