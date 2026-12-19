shader_type canvas_item;

uniform float intensity : hint_range(0.0, 0.5) = 0.12;

void fragment() {
	float scan = sin(FRAGCOORD.y * 1.7) * 0.5 + 0.5;
	vec3 tint = vec3(0.08, 0.62, 0.8);
	COLOR = vec4(tint, intensity * (0.35 + 0.65 * scan));
}
