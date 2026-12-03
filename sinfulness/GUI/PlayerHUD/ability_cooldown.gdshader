shader_type canvas_item;

// Part of the cooldown that is still left: 1.0 = just used, 0.0 = ready.
uniform float remaining : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	if (remaining > 0.0) {
		COLOR.rgb = vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114)));
		// Angle from the texel centre, so the circle edge follows the pixel art.
		vec2 d = (floor(UV / TEXTURE_PIXEL_SIZE) + 0.5) * TEXTURE_PIXEL_SIZE - 0.5;
		// 0.0 at twelve o'clock, growing clockwise up to 1.0.
		float angle = fract(atan(d.x, -d.y) / TAU);
		if (angle > 1.0 - remaining) {
			COLOR.rgb *= 0.4;
		}
	}
}
