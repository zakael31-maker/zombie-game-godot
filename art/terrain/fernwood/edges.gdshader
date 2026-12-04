shader_type canvas_item;

uniform sampler2D ground_atlas : filter_nearest, repeat_disable;
uniform sampler2D coverage : filter_linear, repeat_disable;
uniform vec2 world_size;
uniform vec4 districts[12];
uniform vec3 district_tints[12];
uniform vec4 desert_bounds;
uniform vec4 snow_bounds;
uniform vec4 field_bounds;
uniform vec4 jungle_bounds;
varying vec2 world_point;
varying vec4 surface_tint;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	surface_tint = COLOR;
}

float hash_cell(vec2 p) {
	vec3 mixed = fract(p.xyx * 0.1031);
	mixed += dot(mixed, mixed.yzx + 33.33);
	return fract((mixed.x + mixed.y) * mixed.z);
}

float field_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(
		mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), blend.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + vec2(1.0, 1.0)), blend.x),
		blend.y
	);
}

vec2 scatter_offset(vec2 cell) {
	return vec2(hash_cell(cell + vec2(13.0, 9.0)), hash_cell(cell + vec2(28.0, 16.0)));
}

vec3 grass_clumps(vec3 grass, vec2 p, float moss) {
	vec2 cell = floor(p / 24.0);
	vec2 offset = floor(5.0 + scatter_offset(cell) * 13.0);
	vec2 leaf = mod(p, 24.0) - offset;
	float seed = hash_cell(cell + vec2(5.0, 12.0));
	if (seed < 0.34 + moss * 0.20 && leaf.y >= -4.0 && leaf.y <= 1.0) {
		float central = step(abs(leaf.x), 0.25);
		float sides = step(abs(abs(leaf.x) - 1.0 - floor(-leaf.y * 0.48)), 0.35);
		float blade = max(central, sides * step(-3.0, leaf.y));
		grass = mix(grass, grass * 0.84 + vec3(0.075, 0.10, 0.02), blade * 0.65);
	}
	return grass;
}

vec3 road_gravel(vec3 dirt, vec2 p, float edge) {
	vec2 cell = floor(p / 22.0);
	vec2 stone = mod(p, 22.0) - floor(5.0 + scatter_offset(cell + 17.0) * 13.0);
	float seed = hash_cell(cell + vec2(51.0, 33.0));
	if (seed < 0.21 + 0.24 * smoothstep(-21.0, 0.0, edge) && abs(stone.x) + abs(stone.y) * 1.7 < 3.7) {
		if (stone.y < 0.0) {
			dirt += vec3(0.045, 0.034, 0.021);
		} else {
			dirt *= 0.86;
		}
	}
	return dirt;
}

vec3 trail_verge(vec3 color, vec2 p, float edge, float moss, float dry, float snow) {
	vec2 cell = floor(p / 15.0);
	vec2 detail = mod(p, 15.0) - floor(4.0 + scatter_offset(cell + 45.0) * 7.0);
	float seed = hash_cell(cell + vec2(28.0, 91.0));
	float wear = smoothstep(-11.0, 4.0, edge) * (1.0 - smoothstep(11.0, 24.0, edge));
	if (seed < 0.31 * wear) {
		float pebble = step(abs(detail.x) + abs(detail.y) * 1.5, 2.7);
		vec3 stone = mix(vec3(0.51, 0.41, 0.30), vec3(0.66, 0.69, 0.69), snow);
		color = mix(color, stone * (0.72 + 0.25 * step(detail.y, 0.0)), pebble * 0.66);
	} else if (seed > 0.61 && detail.y >= -3.0 && detail.y <= 1.0) {
		float blade = step(abs(detail.x - floor(detail.y * 0.5)), 0.35);
		vec3 tuft = mix(vec3(0.32, 0.44, 0.21), vec3(0.65, 0.49, 0.27), dry);
		color = mix(color, tuft * (0.85 + moss * 0.24), blade * wear * (1.0 - snow) * 0.72);
	}
	return color;
}

vec3 shore_reeds(vec3 bank, vec2 p, float shore, float climate) {
	vec2 cell = floor(p / 20.0);
	vec2 reed = mod(p, 20.0) - floor(5.0 + scatter_offset(cell + 63.0) * 10.0);
	float seed = hash_cell(cell + vec2(32.0, 13.0));
	float patches = smoothstep(0.28, 0.60, field_noise(p / 67.0));
	if (seed < patches * 0.50 && reed.y >= -6.0 && reed.y <= 2.0) {
		float blade = step(abs(reed.x), 0.35);
		blade = max(blade, step(abs(abs(reed.x) - floor(1.0 - reed.y * 0.52)), 0.35));
		float verge = smoothstep(0.0, 4.0, shore) * (1.0 - smoothstep(11.0, 17.0, shore));
		bank = mix(bank, vec3(0.37, 0.48, 0.23) + step(reed.y, -3.5) * vec3(0.10, 0.08, 0.03), blade * verge * climate);
	}
	return bank;
}

float district_weight(vec2 point, vec4 bounds) {
	vec2 edge = min(point - bounds.xy, bounds.zw - point);
	return smoothstep(-90.0, 90.0, min(edge.x, edge.y));
}

vec3 ground_tile(float column, vec2 pixel) {
	return texture(ground_atlas, (vec2(column * 32.0, 0.0) + mod(pixel, 32.0) + 0.5) / vec2(256.0, 32.0)).rgb;
}

void fragment() {
	vec2 p = floor(world_point);
	vec2 distances = texture(coverage, (p + 0.5) / world_size).rg;
	vec2 tile = floor(p / 32.0);
	float variant = hash_cell(tile);
	vec2 texel = p + floor(scatter_offset(tile) * 32.0);
	float grain = hash_cell(p);
	float terrain_tone = field_noise(p / 91.0 + vec2(12.0, 27.0));
	float moss = smoothstep(0.35, 0.77, mix(terrain_tone, field_noise(p / 39.0), 0.28));
	float light = 1.0 - smoothstep(80.0, 405.0, length((p - vec2(481.0, 564.0)) * vec2(0.77, 1.0)));
	vec3 grass = ground_tile(floor(variant * 4.0), texel) * (vec3(1.03, 1.05, 1.03) + light * vec3(0.22, 0.13, 0.04));
	grass *= mix(vec3(0.88, 0.96, 0.98), vec3(1.13, 1.12, 0.98), moss);
	grass = grass_clumps(grass, p, moss);
	float desert = district_weight(p, desert_bounds);
	float snow = district_weight(p, snow_bounds);
	float field = district_weight(p, field_bounds);
	float jungle = district_weight(p, jungle_bounds);
	if (jungle > 0.0) {
		float canopy = field_noise(p / 115.0 + vec2(39.0, 21.0));
		float green = smoothstep(0.36, 0.69, canopy);
		vec3 shaded = grass * mix(vec3(0.72, 0.83, 0.80), vec3(1.23, 1.19, 1.03), green);
		grass = mix(grass, shaded, jungle * 0.78);
	}
	if (field > 0.0) {
		vec3 meadow = grass * vec3(1.63, 1.22, 0.73) + vec3(0.063, 0.036, 0.008) * (0.5 + moss);
		grass = mix(grass, meadow, field);
	}
	if (desert > 0.0) {
		float dunes = sin(p.y * 0.026 + p.x * 0.009 + field_noise(p / 230.0) * 4.0) * 0.5 + 0.5;
		float ripple = sin(p.y * 0.36 + p.x * 0.072 + terrain_tone * 2.7) * 0.5 + 0.5;
		vec3 sand = mix(vec3(0.55, 0.32, 0.21), vec3(0.81, 0.61, 0.38), terrain_tone * 0.52 + dunes * 0.48);
		sand += (grain - 0.5) * 0.048 + pow(ripple, 7.0) * 0.027;
		grass = mix(grass, sand, desert);
	}
	if (snow > 0.0) {
		vec3 powder = mix(vec3(0.57, 0.70, 0.73), vec3(0.87, 0.91, 0.87), terrain_tone);
		powder += (grain - 0.5) * 0.036 + smoothstep(0.96, 1.0, grain) * 0.09;
		grass = mix(grass, powder, snow);
	}
	float road_edge = distances.r * 72.0 - 40.0 + sin(p.x * 0.067 + p.y * 0.023) * 2.7 + sin(p.y * 0.16) * 1.5 + (grain - 0.5) * 3.8;
	vec3 dirt = ground_tile(4.0 + floor(variant * 2.0), texel) * vec3(1.15, 1.10, 0.98);
	dirt *= mix(vec3(0.95, 0.94, 0.96), vec3(1.11, 1.07, 0.98), terrain_tone);
	dirt = mix(dirt, vec3(0.53, 0.34, 0.23) + terrain_tone * 0.08, desert);
	dirt = mix(dirt, vec3(0.49, 0.55, 0.56) + terrain_tone * 0.12, snow);
	if (road_edge < 12.0) {
		dirt = road_gravel(dirt, p, road_edge);
	}
	vec3 border = mix(grass * 0.93, dirt * 0.86, 1.0 - smoothstep(-1.0, 7.0, road_edge));
	vec3 ground_color = mix(grass, border, 1.0 - smoothstep(5.0, 12.0, road_edge));
	ground_color = mix(ground_color, dirt, 1.0 - smoothstep(-4.0, 1.0, road_edge));

	if (road_edge > -12.0 && road_edge < 24.0) {
		ground_color = trail_verge(ground_color, p, road_edge, moss, max(desert, field * 0.66), snow);
	}

	float shore = distances.g * 64.0 - 40.0 + sin(p.x * 0.11 + p.y * 0.17) * 1.2 + (grain - 0.5) * 1.8;
	if (shore < 16.0) {
		vec3 water = ground_tile(6.0 + floor(variant * 2.0), vec2(texel.x, p.y));
		water *= mix(vec3(0.86, 0.93, 1.0), vec3(1.15, 1.08, 0.96), terrain_tone);
		water *= mix(vec3(0.87, 0.99, 1.06), vec3(1.18, 1.23, 1.15), smoothstep(-31.0, -1.0, shore));
		float ripple = (1.0 - smoothstep(0.65, 1.8, abs(shore + 7.0 + sin(TIME * 1.25 + p.x * 0.037) * 2.4)));
		float broken = smoothstep(0.22, 0.82, sin(p.x * 0.055 + p.y * 0.075 - TIME * 0.65));
		water += ripple * broken * vec3(0.08, 0.12, 0.10);
		float shallows = smoothstep(-30.0, -10.0, shore) * (1.0 - smoothstep(-4.0, 0.0, shore));
		float glints = sin(p.y * 0.47 + sin(p.x * 0.11 + TIME * 0.8) * 1.1 - TIME * 1.2);
		float streaks = smoothstep(0.62, 0.88, field_noise((p + vec2(TIME * 5.0, 0.0)) / vec2(35.0, 9.0)));
		water += vec3(0.085, 0.12, 0.11) * shallows * step(0.85, glints) * streaks;
		water = mix(water, water * vec3(0.86, 1.08, 1.37) + vec3(0.021, 0.038, 0.049), snow);
		vec3 wet_bank = grass * mix(vec3(0.78, 0.84, 0.82), vec3(0.90, 0.93, 0.88), moss);
		wet_bank += vec3(0.105, 0.086, 0.028) * (0.65 + 0.45 * terrain_tone);
		vec3 bank = mix(grass, wet_bank, 1.0 - smoothstep(4.0, 12.0, shore));
		if (shore > 0.0 && max(desert, snow) < 0.99) {
			bank = shore_reeds(bank, p, shore, 1.0 - max(desert, snow));
		}
		ground_color = mix(ground_color, bank, 1.0 - smoothstep(10.0, 16.0, shore));
		ground_color = mix(ground_color, water, 1.0 - smoothstep(-1.6, 0.7, shore));
	}

	vec3 tint = vec3(1.0);
	for (int i = 0; i < 12; i++) {
		vec4 box = districts[i];
		vec2 edge = min(p - box.xy, box.zw - p);
		float weight = smoothstep(-60.0, 60.0, min(edge.x, edge.y));
		tint *= mix(vec3(1.0), district_tints[i], weight);
	}
	COLOR = vec4(ground_color * tint, 1.0) * surface_tint;
}
