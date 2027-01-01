shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://graphics/markings.gdshaderinc"
uniform float radius = 7.0;

void vertex() {
	// Wrap metre tiles on a fixed world grid. Only the invisible outer ring jumps.
	vec2 tile = MODEL_MATRIX[3].xz;
	vec2 centre = floor(CAMERA_POSITION_WORLD.xz);
	vec2 offset = mod(tile - centre + radius, 2.0 * radius) - radius + centre - tile;
	VERTEX.xz += offset;
	vec2 p = tile + VERTEX.xz;
	float fade = 1.0 - smoothstep(radius * 0.53, radius - 0.2, distance(p, CAMERA_POSITION_WORLD.xz));
	VERTEX.y = VERTEX.y * fade - 0.001;
	if (abs(p.x) > 37.0 || p.y < -5.0 || p.y > 55.0) { VERTEX.y = -0.1; }
	COLOR.rgb = mix(COLOR.rgb, vec3(0.59, 0.62, 0.56), paint(p));
}
void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.94;
}
