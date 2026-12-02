shader_type canvas_item;

uniform sampler2D ground_atlas : filter_nearest, repeat_disable;
uniform vec4 road_segments[6];
uniform vec2 pond;
uniform float pond_radius;
varying vec2 world_point;
varying vec4 tile_tint;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tile_tint = COLOR;
}

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float segment_distance(vec2 p, vec4 segment) {
	vec2 tangent = segment.zw - segment.xy;
	vec2 delta = p - segment.xy;
	return length(delta - tangent * clamp(dot(delta, tangent) / dot(tangent, tangent), 0.0, 1.0));
}

vec3 ground_tile(float column, vec2 pixel) {
	return texture(ground_atlas, (vec2(column * 32.0, 0.0) + mod(pixel, 32.0) + 0.5) / vec2(256.0, 32.0)).rgb;
}

void fragment() {
	vec2 p = floor(world_point);
	float forest = (1.0 - smoothstep(1088.0, 1190.0, p.x)) * (1.0 - smoothstep(946.0, 1059.0, p.y));
	if (forest > 0.0) {
		float variant = hash_cell(floor(p / 32.0));
		float grain = hash_cell(p);
		vec3 grass = ground_tile(floor(variant * 4.0), p);
		float light = 1.0 - smoothstep(80.0, 405.0, length((p - vec2(481.0, 564.0)) * vec2(0.77, 1.0)));
		grass *= vec3(1.03, 1.05, 1.03) + light * vec3(0.22, 0.13, 0.04);

		float road = 10000.0;
		for (int i = 0; i < 6; i++) {
			road = min(road, segment_distance(p, road_segments[i]));
		}
		float road_edge = road - 40.0 + sin(p.x * 0.067 + p.y * 0.023) * 2.7 + sin(p.y * 0.16) * 1.5 + (grain - 0.5) * 3.8;
		vec3 dirt = ground_tile(4.0 + floor(variant * 2.0), p) * vec3(1.15, 1.10, 0.98);
		vec3 border = mix(grass * 0.93, dirt * 0.86, 1.0 - smoothstep(-1.0, 7.0, road_edge));
		vec3 ground_color = mix(grass, border, 1.0 - smoothstep(5.0, 12.0, road_edge));
		ground_color = mix(ground_color, dirt, 1.0 - smoothstep(-4.0, 1.0, road_edge));

		float angle = atan(p.y - pond.y, p.x - pond.x + 0.001);
		float shore = length(p - pond) - pond_radius + sin(angle * 13.0) * 1.7 + (grain - 0.5) * 1.8;
		vec3 water = ground_tile(6.0 + floor(variant * 2.0), p);
		water *= mix(vec3(0.87, 0.99, 1.06), vec3(1.18, 1.23, 1.15), smoothstep(-31.0, -1.0, shore));
		vec3 bank = mix(grass, grass * 0.80 + vec3(0.13, 0.105, 0.04), 1.0 - smoothstep(4.0, 12.0, shore));
		ground_color = mix(ground_color, bank, 1.0 - smoothstep(10.0, 16.0, shore));
		ground_color = mix(ground_color, water, 1.0 - smoothstep(-1.6, 0.7, shore));
		COLOR = mix(COLOR, vec4(ground_color, 1.0) * tile_tint, forest);
	}
}
