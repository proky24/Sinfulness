shader_type canvas_item;
// Corruption eyes: repaints the knight's visor slit as glowing eyes. The slit uses three dark blues
// found nowhere else on Knight.png, so this works in every frame and facing. intensity is set by
// player_eyes.gd; brightness above 1 blooms with the floor's glow.

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 eye_color : source_color = vec4(0.3, 0.5, 1.0, 1.0);
// High because the screen darkening (CorruptionDarkness) is drawn over the player and dims the
// eyes most at Abyssal; the cubic ramp keeps Tainted a faint tint.
uniform float max_brightness = 24.0;

group_uniforms visor_colors;
uniform vec4 visor_a : source_color = vec4(0.0549, 0.1569, 0.2196, 1.0); // #0e2838
uniform vec4 visor_b : source_color = vec4(0.0392, 0.1294, 0.1843, 1.0); // #0a212f
uniform vec4 visor_c : source_color = vec4(0.0275, 0.0863, 0.1216, 1.0); // #07161f
// Linear distance; the nearest other colour (black outline) is about 0.012 away.
uniform float tolerance = 0.004;

bool is_visor(vec3 c) {
	return distance(c, visor_a.rgb) < tolerance
		|| distance(c, visor_b.rgb) < tolerance
		|| distance(c, visor_c.rgb) < tolerance;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (intensity > 0.0 && tex.a > 0.5 && is_visor(tex.rgb)) {
		float hot = intensity * intensity * intensity;
		// Pure blue cannot look brighter once its channel is maxed, so the hot eyes turn whiter too.
		vec3 glow = mix(eye_color.rgb, vec3(1.0), 0.35 * hot) * (1.0 + (max_brightness - 1.0) * hot);
		COLOR.rgb = mix(COLOR.rgb, glow, min(intensity * 3.0, 1.0));
	}
}
