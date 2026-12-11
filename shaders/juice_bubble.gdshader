shader_type canvas_item;
render_mode unshaded, blend_mix;

// Shared by every juice-bubble layer. Instance uniforms keep many bubbles cheap.
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

instance uniform vec2 velocity = vec2(0.0, 0.0);
instance uniform float phase = 0.0;
instance uniform float bob_freq = 2.2;
instance uniform float bob_amp = 1.6;
instance uniform float iridescence = 1.0;
instance uniform float refraction = 0.012;
instance uniform float use_screen = 1.0;
instance uniform float cluster_jiggle = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float t = TIME * bob_freq + phase;
	// Tiny visual-only sway. Collision stays on the CharacterBody2D.
	VERTEX += vec2(sin(t * 1.13), cos(t * 0.91)) * bob_amp;
}

void fragment() {
	vec2 uv = UV;
	if (cluster_jiggle > 0.5) {
		// Cheap per-grape wobble: cell-hash so each berry in the bunch drifts off-rhythm.
		vec2 cell = floor(UV * vec2(5.4, 6.2));
		float id = hash21(cell + vec2(phase, 1.7));
		uv += vec2(
			sin(TIME * (3.1 + id * 2.2) + id * 12.0),
			cos(TIME * (2.3 + id * 1.7) + id * 8.0)
		) * 0.0075;
	}
	vec4 jelly = texture(TEXTURE, uv);
	vec3 rgb = jelly.rgb;
	float alpha = jelly.a;
	if (jelly.a >= 0.02) {
		vec2 centered = uv - vec2(0.5);
		float dist = length(centered * vec2(1.0, 1.05));
		float rim = smoothstep(0.28, 0.52, dist);
		float inner = 1.0 - rim;

		float n = noise(uv * 7.0 + vec2(TIME * 0.35 + phase, TIME * 0.22));
		float n2 = noise(uv * 13.0 - vec2(TIME * 0.55, phase * 0.4));
		vec2 wob = vec2(n - 0.5, n2 - 0.5);
		vec2 vel = clamp(velocity * 0.004, vec2(-0.4), vec2(0.4));

		vec3 back = jelly.rgb;
		if (use_screen > 0.5 && refraction > 0.0001) {
			vec2 off = (wob * 1.4 + vel) * refraction * (0.35 + rim * 1.4);
			vec3 sampled = texture(screen_tex, SCREEN_UV + off).rgb;
			// Headless / missing backbuffer reads near-black — skip the mix.
			float lum = dot(sampled, vec3(0.299, 0.587, 0.114));
			float screen_mix = step(0.02, lum) * (0.22 + rim * 0.28);
			back = mix(jelly.rgb, sampled, screen_mix);
		}

		float hue_t = TIME * 0.55 + phase + vel.x * 8.0 + vel.y * 6.0;
		vec3 rainbow = vec3(
			0.55 + 0.45 * sin(hue_t),
			0.55 + 0.45 * sin(hue_t + 2.094),
			0.55 + 0.45 * sin(hue_t + 4.188)
		);
		rgb = mix(back, jelly.rgb, 0.55 + inner * 0.25);
		rgb = mix(rgb, rainbow, rim * iridescence * 0.42);
		rgb += vec3(0.18, 0.22, 0.26) * inner * 0.12;
		alpha = jelly.a * (0.78 + rim * 0.18);
	}
	COLOR = vec4(rgb, alpha);
}
