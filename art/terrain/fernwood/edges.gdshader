shader_type canvas_item;

uniform sampler2D ground_atlas : filter_nearest, repeat_disable;
uniform sampler2D coverage : filter_linear, repeat_disable;
uniform vec2 world_size;
uniform vec4 districts[4];
uniform vec3 district_tints[4];
varying vec2 world_point;
varying vec4 surface_tint;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	surface_tint = COLOR;
}

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 ground_tile(float column, vec2 pixel) {
	return texture(ground_atlas, (vec2(column * 32.0, 0.0) + mod(pixel, 32.0) + 0.5) / vec2(256.0, 32.0)).rgb;
}

void fragment() {
	vec2 p = floor(world_point);
	vec2 distances = texture(coverage, (p + 0.5) / world_size).rg;
	float variant = hash_cell(floor(p / 32.0));
	float grain = hash_cell(p);
	float light = 1.0 - smoothstep(80.0, 405.0, length((p - vec2(481.0, 564.0)) * vec2(0.77, 1.0)));
	vec3 grass = ground_tile(floor(variant * 4.0), p) * (vec3(1.03, 1.05, 1.03) + light * vec3(0.22, 0.13, 0.04));
	float road_edge = distances.r * 72.0 - 40.0 + sin(p.x * 0.067 + p.y * 0.023) * 2.7 + sin(p.y * 0.16) * 1.5 + (grain - 0.5) * 3.8;
	vec3 dirt = ground_tile(4.0 + floor(variant * 2.0), p) * vec3(1.15, 1.10, 0.98);
	vec3 border = mix(grass * 0.93, dirt * 0.86, 1.0 - smoothstep(-1.0, 7.0, road_edge));
	vec3 ground_color = mix(grass, border, 1.0 - smoothstep(5.0, 12.0, road_edge));
	ground_color = mix(ground_color, dirt, 1.0 - smoothstep(-4.0, 1.0, road_edge));

	float shore = distances.g * 64.0 - 40.0 + sin(p.x * 0.11 + p.y * 0.17) * 1.2 + (grain - 0.5) * 1.8;
	if (shore < 16.0) {
		vec3 water = ground_tile(6.0 + floor(variant * 2.0), p);
		water *= mix(vec3(0.87, 0.99, 1.06), vec3(1.18, 1.23, 1.15), smoothstep(-31.0, -1.0, shore));
		float ripple = (1.0 - smoothstep(0.65, 1.8, abs(shore + 7.0 + sin(TIME * 1.25 + p.x * 0.037) * 2.4)));
		float broken = smoothstep(0.22, 0.82, sin(p.x * 0.055 + p.y * 0.075 - TIME * 0.65));
		water += ripple * broken * vec3(0.08, 0.12, 0.10);
		vec3 bank = mix(grass, grass * 0.80 + vec3(0.13, 0.105, 0.04), 1.0 - smoothstep(4.0, 12.0, shore));
		ground_color = mix(ground_color, bank, 1.0 - smoothstep(10.0, 16.0, shore));
		ground_color = mix(ground_color, water, 1.0 - smoothstep(-1.6, 0.7, shore));
	}

	vec3 tint = vec3(1.0);
	for (int i = 0; i < 4; i++) {
		vec4 box = districts[i];
		vec2 edge = min(p - box.xy, box.zw - p);
		float weight = smoothstep(-60.0, 60.0, min(edge.x, edge.y));
		tint *= mix(vec3(1.0), district_tints[i], weight);
	}
	COLOR = vec4(ground_color * tint, 1.0) * surface_tint;
}
