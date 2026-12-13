shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Molten slag (the Slag Run): plates of dark crust drifting on glowing melt,
// bright cracks between them, white-hot where it wells up. World-space, so no
// two pools look alike. The mesh's vertex alpha is 1 in the middle and 0 at the
// shore, where the crust thickens and the melt hides.
// `heat` 1 = molten, 0 = cooled (dropped slag cooling off; cold flows beside
// the road use ~0.15 so only a few cracks still glow).

uniform vec3 melt : source_color = vec3(1.0, 0.42, 0.08);
uniform vec3 white_hot : source_color = vec3(1.0, 0.82, 0.42);
uniform vec3 crust : source_color = vec3(0.11, 0.065, 0.05);
uniform vec3 crust_light : source_color = vec3(0.24, 0.15, 0.11);
uniform float heat : hint_range(0.0, 1.0) = 1.0;
uniform float scale = 0.5;           // crust plates per metre
uniform float flow = 0.06;           // drift speed

varying vec3 wpos;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + 17.31));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

// Distance to the nearest cell border (crack), and the cell's id.
vec2 cells(vec2 p) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 c = o + hash2(g + o) * 0.8 + 0.1 - f;
			float d = dot(c, c);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash(g + o + 3.7);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * flow;
	vec2 p = wpos.xz * scale;
	// The melt churns: slow two-octave noise, drifting.
	float churn = noise(p * 0.9 + vec2(t * 3.0, -t * 2.0)) * 0.65 + noise(p * 2.3 - vec2(t * 5.0, t * 4.0)) * 0.35;
	vec2 c = cells(p + vec2(t, t * 0.6) + (churn - 0.5) * 0.35);
	float shore = 1.0 - COLOR.a;                       // 0 middle, 1 at the edge
	// Crust plates: most cells, more near the shore and as it cools.
	float cover = 0.45 + shore * 0.5 + (1.0 - heat) * 0.6;
	float plate = step(c.y, cover) * smoothstep(0.03, 0.12 + (1.0 - heat) * 0.05, c.x);
	// Open melt: hot, flickering, white where it wells up.
	float pulse = 0.85 + 0.15 * sin(TIME * 2.0 + wpos.x * 0.7 + wpos.z * 0.5);
	vec3 hot = mix(melt, white_hot, smoothstep(0.55, 0.9, churn)) * (1.5 * pulse);
	vec3 molten = mix(crust, hot, heat);
	// Plates: rough, a little lighter on the cell's high side, glowing edges.
	vec3 plate_col = mix(crust, crust_light, noise(p * 6.0 + c.y * 9.0) * 0.6 + c.y * 0.3);
	plate_col += melt * heat * 0.9 * (1.0 - smoothstep(0.0, 0.2, c.x));
	vec3 col = mix(molten, plate_col, plate);
	// The shore: cold crust that fades into the ground.
	col = mix(col, crust, smoothstep(0.75, 1.0, shore));
	ALBEDO = col;
}
