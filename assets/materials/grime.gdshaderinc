// Ruido de valor suave en 0..1 para manchas y desgaste.
// Con enteros: el truco habitual de fract(sin()) pierde precisión y deja bordes entre celdas.
float grime_hash(vec2 cell) {
	uvec2 q = uvec2(ivec2(cell) + 32768) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n ^= n >> 15u;
	return float(n & 65535u) / 65535.0;
}

float grime_noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 f = fract(at);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grime_hash(cell), grime_hash(cell + vec2(1.0, 0.0)), f.x),
			mix(grime_hash(cell + vec2(0.0, 1.0)), grime_hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

float grime(vec2 at) {
	// Cada octava gira para que no se adivine la rejilla del ruido.
	const mat2 TURN = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float total = 0.0;
	float weight = 0.5;
	for (int i = 0; i < 4; i++) {
		at = TURN * at * 1.9 + 5.3;
		total += grime_noise(at) * weight;
		weight *= 0.5;
	}
	return total / 0.9375;
}

// 1 sobre las juntas de una rejilla de paso `spacing` y ancho `width`, en metros.
float grime_seam(float coordinate, float spacing, float width) {
	float away = abs(fract(coordinate / spacing + 0.5) - 0.5) * spacing;
	float blur = max(fwidth(coordinate), 0.001);
	return (1.0 - smoothstep(width * 0.5, width * 0.5 + blur, away)) * min(1.0, width / blur);
}
