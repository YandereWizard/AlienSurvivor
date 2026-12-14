shader_type canvas_item;
render_mode unshaded;

uniform float flash = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (flash > 0.5) {
		// Hard silhouette of this frame. Partial edge pixels stay clear,
		// so the flash does not grow a glow around the sprite.
		COLOR = vec4(1.0, 1.0, 1.0, step(0.5, tex.a));
	} else {
		COLOR = tex;
	}
}
