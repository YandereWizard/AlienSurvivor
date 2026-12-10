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
	vec3 rgb = mix(base.rgb, tint_color.rgb, tint_amount);
	rgb = mix(rgb, flash_color.rgb, flash * flash);
	float veins = 0.5 + 0.5 * sin(UV.y * 18.0 + TIME * 14.0 + UV.x * 6.0);
	veins *= 0.5 + 0.5 * sin(UV.x * 11.0 - TIME * 9.0);
	float bolt = smoothstep(0.62, 0.92, veins) * lightning;
	rgb = mix(rgb, mix(zap_a.rgb, zap_b.rgb, veins), bolt * 0.85);
	rgb += zap_b.rgb * bolt * 0.35;
	COLOR = vec4(rgb, base.a);
}
