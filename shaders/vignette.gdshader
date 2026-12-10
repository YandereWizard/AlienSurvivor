shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.937, 0.463, 0.369, 1.0);

void fragment() {
	float d = distance(UV, vec2(0.5));
	float v = smoothstep(0.35, 0.98, d) * intensity;
	COLOR = vec4(tint.rgb, v * 0.72);
}
