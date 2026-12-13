shader_type sky;
// The mission sky: a top-to-horizon gradient, the sun with a halo, a baked
// cloud layer (art/sky/clouds.png) and far-off silhouettes on the horizon.
// The silhouettes come from a height profile (built by Horizon): R/G/B = far,
// mid and near layer heights, A = a lit window or beacon, all in degrees / 16.

uniform vec3 top_color : source_color = vec3(0.66, 0.57, 0.43);
uniform vec3 horizon_color : source_color = vec3(0.85, 0.71, 0.54);
uniform vec3 ground_horizon_color : source_color = vec3(0.85, 0.71, 0.54);
uniform vec3 ground_bottom_color : source_color = vec3(0.5, 0.42, 0.3);
uniform float sun_size = 1.6;          // disc radius, degrees
uniform float sun_halo = 0.35;

uniform sampler2D clouds : source_color, filter_linear, repeat_enable;
uniform vec4 cloud_tint : source_color = vec4(1.0, 0.95, 0.88, 0.55);

uniform sampler2D profile : filter_linear, repeat_enable;
uniform bool has_profile = false;
uniform vec3 ink_far : source_color;
uniform vec3 ink_mid : source_color;
uniform vec3 ink_near : source_color;
uniform vec3 light_color : source_color = vec3(1.0, 0.8, 0.5);
// 0 = clear, 1 = the dust (or smoke) has swallowed the silhouettes.
uniform float haze = 0.0;

const float EDGE = 0.04;

void sky() {
	vec3 dir = EYEDIR;
	float elev = degrees(asin(clamp(dir.y, -1.0, 1.0)));
	vec3 col;
	if (dir.y >= 0.0) {
		float c = 1.0 - acos(clamp(dir.y, 0.0, 1.0)) / (PI * 0.5);
		col = mix(horizon_color, top_color, clamp(1.0 - pow(1.0 - c, 1.0 / 0.15), 0.0, 1.0));
	} else {
		float c = 1.0 - acos(clamp(-dir.y, 0.0, 1.0)) / (PI * 0.5);
		col = mix(ground_horizon_color, ground_bottom_color, clamp(1.0 - pow(1.0 - c, 1.0 / 0.02), 0.0, 1.0));
	}
	// The sun: a soft disc and a wide glow.
	if (LIGHT0_ENABLED) {
		float d = degrees(acos(clamp(dot(dir, LIGHT0_DIRECTION), -1.0, 1.0)));
		vec3 sun = LIGHT0_COLOR * LIGHT0_ENERGY;
		col += sun * sun_halo * exp(-d * 0.12) * 0.5;
		col = mix(col, sun * 1.6, 1.0 - smoothstep(sun_size * 0.8, sun_size, d));
	}
	// Clouds, lit a little from the sun's side.
	if (dir.y > 0.0) {
		vec4 cl = texture(clouds, SKY_COORDS);
		col = mix(col, cloud_tint.rgb, cl.a * cloud_tint.a);
	}
	// The far country.
	if (has_profile && elev > -3.0 && elev < 16.0) {
		float u = atan(dir.x, -dir.z) / TAU + 0.5;
		vec4 p = texture(profile, vec2(u, 0.5)) * 16.0;
		vec3 sil = col;
		float cover = 0.0;
		float f = 1.0 - smoothstep(p.r - EDGE, p.r + EDGE, elev);
		sil = mix(sil, ink_far, f);
		cover = max(cover, f);
		f = 1.0 - smoothstep(p.g - EDGE, p.g + EDGE, elev);
		sil = mix(sil, ink_mid, f);
		cover = max(cover, f);
		f = 1.0 - smoothstep(p.b - EDGE, p.b + EDGE, elev);
		sil = mix(sil, ink_near, f);
		cover = max(cover, f);
		// Mist at the foot of the hills.
		sil = mix(sil, ground_horizon_color, (1.0 - smoothstep(-0.8, 0.7, elev)) * 0.6 * cover);
		if (p.a > 0.05 && abs(elev - p.a) < 0.07) {
			sil = light_color * 1.8;
		}
		col = mix(col, sil, 1.0 - haze);
	}
	COLOR = col;
}
