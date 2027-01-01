// Metres in the training pitch coordinate system.
float paint(vec2 p) {
	vec2 q = vec2(abs(p.x), p.y);
	float d = min(abs(q.x - 34.0), abs(q.y));
	for (int i = 0; i < 2; i++) {
		vec2 size = i == 0 ? vec2(20.16, 16.5) : vec2(9.16, 5.5);
		d = min(d, abs(max(q.x - size.x, q.y - size.y)));
	}
	float radius = length(p - vec2(0.0, 11.0));
	if (p.y > 16.5) { d = min(d, abs(radius - 9.15)); }
	d = min(d, radius - 0.055);
	return 1.0 - smoothstep(0.04, 0.062, d);
}
