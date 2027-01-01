shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D grass_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_roughness : filter_linear_mipmap, repeat_enable;
uniform bool detail_enabled = true;
varying vec3 world_position;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
#include "res://graphics/markings.gdshaderinc"
void fragment() {
	vec2 p = world_position.xz;
	vec2 uv = p / 1.6;
	float patch = noise(p * 0.47);
	float stripe = smoothstep(-0.09, 0.09, sin((p.y + 0.04 * patch) * 0.5712));
	float variation = mix(0.78, 1.04, stripe) + 0.11 * patch;
	vec3 turf = texture(grass_color, uv).rgb;
	if (detail_enabled) {
		turf = mix(turf, texture(grass_color, -uv.yx * 0.71).rgb, 0.34);
		variation *= 0.90 + 0.16 * noise(p * 4.0);
		NORMAL_MAP = texture(grass_normal, uv).rgb;
		NORMAL_MAP_DEPTH = 0.42;
		ROUGHNESS = clamp(texture(grass_roughness, uv).r, 0.68, 0.96);
	} else {
		ROUGHNESS = 0.94;
	}
	float wear = 1.0 - smoothstep(0.0, 3.4, length(p * vec2(0.55, 1.0)));
	vec3 leaf = turf * mix(vec3(0.295, 0.46, 0.38), vec3(0.43, 0.49, 0.29), wear * patch);
	float chalk = paint(p) * smoothstep(-0.06, 0.0, p.y);
	ALBEDO = mix(leaf * variation, vec3(0.62, 0.64, 0.59) * (0.73 + turf.g * 0.34), chalk);
}
