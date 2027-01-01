shader_type spatial;
render_mode diffuse_burley;
varying vec3 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	// The nearest three icosahedron corners select one of twenty triangular faces.
	// Truncate each corner at 2/3 of its barycentric weight to make the pentagons.
	vec3 p = normalize(local_position);
	float a = -2.0, b = -2.0, c = -2.0, d = -2.0;
	for (int i = 0; i < 12; i++) {
		vec3 v = vec3(0.0, (i % 2 == 0) ? 0.525731 : -0.525731,
			(i % 4 < 2) ? 0.850651 : -0.850651);
		float score = dot(p, i < 4 ? v : (i < 8 ? v.zxy : v.yzx));
		d = max(d, min(c,score));
		c = max(c, min(b,score));
		b = max(b, min(a,score));
		a = max(a,score);
	}
	float cap = a - 0.430367 * (a+b+c);
	float edge = cap > 0.0 ? cap : min(-cap, (c-d)*0.36);
	float aa = max(fwidth(edge)*0.6, 0.0005);
	vec3 leather = mix(vec3(0.65,0.67,0.63),vec3(0.025,0.046,0.08),smoothstep(-aa,aa,cap));
	float piping = 1.0-smoothstep(0.003,0.006+aa,abs(cap+0.019));
	leather = mix(leather, vec3(0.53,0.105,0.044),piping);
	float seam = 1.0-smoothstep(0.001,0.005+aa,edge);
	ALBEDO = leather * (1.0 - 0.72*seam);
	ROUGHNESS = 0.54 + 0.3*seam;
}
