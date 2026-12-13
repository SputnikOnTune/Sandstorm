shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// A column of molten slag thrown up by a vent (SlagGeyser). Drawn on a
// cylinder: UV.x around, UV.y top (0) to bottom (1). Streaks rush upward, a
// white-hot core shows through, dark crust tears off at the edges, and the top
// breaks up into the splash.

uniform vec3 melt : source_color = vec3(1.0, 0.42, 0.08);
uniform vec3 white_hot : source_color = vec3(1.0, 0.85, 0.5);
uniform vec3 crust : source_color = vec3(0.14, 0.07, 0.05);
uniform float speed = 3.5;
uniform float core = 1.0;          // 1 = white-hot core, 0 = only melt (outer shell)
uniform float fade = 1.0;          // fades the whole column out

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	float up = 1.0 - UV.y;                         // 0 at the mouth, 1 at the top
	// Wraps round the column seamlessly: 8 cells around.
	vec2 p = vec2(UV.x * 8.0, UV.y * 4.0 + TIME * speed);
	float a = noise(p) * 0.6 + noise(p * vec2(2.0, 2.6) + 4.1) * 0.4;
	float streak = smoothstep(0.35, 0.75, noise(vec2(UV.x * 16.0, UV.y * 1.5 + TIME * speed * 0.6)));
	vec3 col = mix(melt * 1.6, white_hot * 2.2, smoothstep(0.5, 0.85, a) * core);
	// Dark crust tearing off, more of it higher up where it cools.
	float tear = smoothstep(0.62 - up * 0.25, 0.8 - up * 0.25, 1.0 - a) * streak;
	col = mix(col, crust, tear * 0.85);
	// The top breaks up: ragged, see-through.
	float ragged = up - (a - 0.5) * 0.35;
	ALPHA = (1.0 - smoothstep(0.72, 0.95, ragged)) * fade;
	ALBEDO = col;
}
