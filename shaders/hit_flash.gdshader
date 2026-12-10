shader_type canvas_item;

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float lightning : hint_range(0.0, 1.0) = 0.0;
uniform vec4 zap_a : source_color = vec4(0.318, 0.749, 0.706, 1.0);
uniform vec4 zap_b : source_color = vec4(0.55, 0.9, 1.0, 1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 rgb = base.rgb * mix(vec3(1.0), tint_color.rgb, tint_amount);
	rgb = mix(rgb, flash_color.rgb, flash);
	float n = fract(sin(dot(UV * vec2(37.0, 19.0) + TIME * 22.0, vec2(12.9898, 78.233))) * 43758.5453);
	float veins = abs(sin(UV.y * 34.0 + TIME * 48.0 + UV.x * 10.0));
	float bolt = (smoothstep(0.72, 0.95, n) + (1.0 - smoothstep(0.0, 0.18, veins)) * 0.7) * lightning;
	rgb = mix(rgb, mix(zap_a.rgb, zap_b.rgb, n), clamp(bolt, 0.0, 1.0));
	rgb += zap_b.rgb * bolt * 0.55;
	COLOR = vec4(rgb, base.a);
}
