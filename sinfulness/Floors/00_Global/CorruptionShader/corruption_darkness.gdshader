shader_type canvas_item;

// 0 = no darkening. The edges reach this value first, the centre catches up as it grows.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Distance from the centre (0 = centre, 1 = corner) where the edge darkening begins.
uniform float edge_start : hint_range(0.0, 1.0) = 0.25;

group_uniforms cracks;
// 0 = no cracks, 1 = cracks reach crack_reach into the screen from every border.
uniform float cracks : hint_range(0.0, 1.0) = 0.0;
uniform vec4 crack_color : source_color = vec4(0.3, 0.5, 1.0, 0.9);
// How far in from the border the cracks reach at cracks = 1 (0..1 of the half screen).
uniform float crack_reach : hint_range(0.0, 1.0) = 0.28;
// Crack cells across the screen height. Higher = smaller shards.
uniform float crack_scale = 7.0;
// Line thickness in cell units.
uniform float crack_width : hint_range(0.0, 0.3) = 0.025;
// Share of shard borders that are cracked. Lower = fewer, more branch-like cracks.
uniform float crack_density : hint_range(0.0, 1.0) = 0.35;
// The game's pixel grid, so the cracks are drawn in whole game pixels.
uniform vec2 pixel_grid = vec2(640.0, 360.0);
group_uniforms;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// x: distance to the nearest cell border (approximate), y: a random value of the nearest cell,
// z: a random value of that border (the same from both sides), to drop some borders.
vec3 voronoi(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 c1 = vec2(0.0);
	vec2 c2 = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 r = o + hash2(cell + o) - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				c2 = c1;
				d1 = d;
				c1 = cell + o;
			} else if (d < d2) {
				d2 = d;
				c2 = cell + o;
			}
		}
	}
	return vec3(sqrt(d2) - sqrt(d1), hash2(c1 + 7.0).x, hash2(c1 + c2 + 31.0).y);
}

float crack_amount(vec2 uv) {
	if (cracks <= 0.0) {
		return 0.0;
	}
	vec2 snapped = (floor(uv * pixel_grid) + 0.5) / pixel_grid;
	// 0 at the centre, 1 on every border.
	float border = max(abs(snapped.x - 0.5), abs(snapped.y - 0.5)) * 2.0;
	vec3 v = voronoi(snapped * vec2(pixel_grid.x / pixel_grid.y, 1.0) * crack_scale);
	// Each shard has its own reach, so the crack front is jagged.
	float front = 1.0 - cracks * crack_reach * (0.4 + 1.2 * v.y);
	// Fade toward the tips, so the cracks look like they are still growing.
	float tip = smoothstep(front, front + 0.12, border);
	return step(v.x, crack_width) * step(v.z, crack_density) * tip * min(cracks * 4.0, 1.0);
}

void fragment() {
	float dist = length(UV - 0.5) * 1.41421356;
	float edge = smoothstep(edge_start, 1.0, dist);
	// Centre gets intensity², edges get intensity: low values only darken the edges.
	float dark = intensity * mix(intensity, 1.0, edge);
	float crack = crack_amount(UV);
	COLOR = vec4(mix(tint.rgb, crack_color.rgb, crack), max(dark, crack * crack_color.a));
}
