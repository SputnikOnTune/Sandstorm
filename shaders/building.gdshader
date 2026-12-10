shader_type spatial;
// Buildings and ruins along the road (WallDressing). Drawn as a MultiMesh of
// unit boxes, scaled per instance; the colour comes from the instance colour.
// INSTANCE_CUSTOM: r = windows (0/1), g = seed (0-1), b = lit-window share,
//                  a = grime (0-1).
// Windows, floor bands and grime are painted here, so a building is one box.
//
// See-through: anything between the camera and the car (occlusion_target, set
// by ChaseCamera every frame) is dithered away in a circle around the car, so
// the car never disappears behind a building.

global uniform vec3 occlusion_target;

uniform float fade_radius = 4.5;
uniform vec3 window_color : source_color = vec3(0.05, 0.055, 0.065);
uniform vec3 lit_color : source_color = vec3(1.0, 0.72, 0.38);

const float FLOOR = 3.2;
const float BAY = 3.0;
const float GROUND_FLOOR = 2.4;

varying vec3 local_pos;     // metres from the box's bottom centre, box axes
varying vec3 box_size;
varying vec3 local_normal;
varying vec3 world_pos;
varying vec4 custom;

// Sine-free hash (stable on mobile GPUs at large inputs).
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float bayer4(vec2 frag) {
	ivec2 p = ivec2(mod(frag, 4.0));
	int i = p.x + p.y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void vertex() {
	box_size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local_pos = VERTEX * box_size + vec3(0.0, box_size.y * 0.5, 0.0);
	local_normal = NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	custom = INSTANCE_CUSTOM;
}

void fragment() {
	// See-through around the car: fragments on the camera side of the car,
	// close to the line of sight, are dithered out.
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 target = occlusion_target + vec3(0.0, 1.0, 0.0);
	vec3 sight = target - cam;
	float sight_len = length(sight);
	if (sight_len > 0.5) {
		vec3 dir = sight / sight_len;
		vec3 rel = world_pos - cam;
		float t = dot(rel, dir);
		if (t > 0.0 && t < sight_len - 1.2) {
			float off = length(rel - dir * t);
			// A cone: narrow near the camera, the full radius at the car.
			float radius = fade_radius * mix(0.45, 1.0, t / sight_len);
			float fade = 1.0 - smoothstep(radius * 0.55, radius, off);
			if (fade > bayer4(FRAGCOORD.xy)) {
				discard;
			}
		}
	}

	vec3 base = COLOR.rgb;
	float seed = custom.g;
	bool wall = abs(local_normal.y) < 0.5;
	// Along the facade: z on the long sides, x on the short ends.
	float u = abs(local_normal.x) > 0.5 ? local_pos.z : local_pos.x;
	// Which face (rounded: the interpolated normal wobbles a little per pixel).
	vec2 face = round(local_normal.xz) * 3.0 + vec2(floor(seed * 91.0), floor(seed * 37.0));
	float y = local_pos.y;
	vec3 albedo = base;
	vec3 emission = vec3(0.0);

	if (wall) {
		// Grime: darker at the foot, streaks below the windows.
		float grime = custom.a;
		albedo *= mix(1.0 - 0.35 * grime, 1.0, smoothstep(0.0, 3.0, y));
		albedo *= 1.0 - 0.08 * grime * step(0.5, hash(vec2(floor(u * 0.7 + seed * 13.0), 1.0)));
		if (custom.r > 0.5) {
			// Street level: shop fronts, shutters down or long gone.
			if (y < GROUND_FLOOR) {
				vec2 sid = vec2(floor((u + seed * 5.0) / (BAY * 1.5)), 9.0);
				float sf = fract((u + seed * 5.0) / (BAY * 1.5));
				if (sf > 0.12 && sf < 0.88 && y < GROUND_FLOOR - 0.35) {
					float r = hash(sid + face);
					albedo = r < 0.5 ? window_color * 1.4 : base * 0.5;   // open dark front, or a shutter
					if (r >= 0.5 && fract(y * 4.0) < 0.15) {
						albedo *= 0.75;                                  // shutter ribs
					}
				}
			}
			// Floor bands.
			float band = fract((y - GROUND_FLOOR) / FLOOR);
			if (y > GROUND_FLOOR && band < 0.06) {
				albedo *= 0.72;
			}
			// Windows: a grid of bays above the ground floor, none in the top metre.
			vec2 p = vec2(u + seed * 5.0, y - GROUND_FLOOR);
			vec2 id = floor(p / vec2(BAY, FLOOR));
			vec2 f = fract(p / vec2(BAY, FLOOR));
			float inside = step(0.22, f.x) * step(f.x, 0.78) * step(0.22, f.y) * step(f.y, 0.72);
			inside *= step(GROUND_FLOOR, y) * step(y, box_size.y - 1.0);
			// Keep clear of the box's corners.
			float half_u = abs(local_normal.x) > 0.5 ? box_size.z * 0.5 : box_size.x * 0.5;
			inside *= step(abs(u), half_u - 0.6);
			if (inside > 0.5) {
				float r = hash(id + face);
				if (r < custom.b) {
					albedo = lit_color * 0.3;
					emission = lit_color * (0.8 + 1.2 * hash(id + face + 7.0));
				} else if (r > 0.86) {
					albedo = base * 0.55;          // boarded up
				} else {
					albedo = window_color;         // dark, glass long gone
				}
			}
		}
	} else {
		albedo *= 0.8;                             // roofs and tops
	}

	ALBEDO = albedo;
	EMISSION = emission;
	ROUGHNESS = 0.95;
}
