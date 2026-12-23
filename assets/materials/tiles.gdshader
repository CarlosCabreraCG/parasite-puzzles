shader_type spatial;
// Losas cuadradas para suelo y techo.

#include "grime.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.4);
uniform vec3 origin = vec3(0.0);
uniform float tile_size = 1.0;

varying vec3 place;

void vertex() {
	place = VERTEX + origin;
}

void fragment() {
	vec2 at = place.xz;
	float seam = max(grime_seam(at.x, tile_size, 0.01), grime_seam(at.y, tile_size, 0.01));
	float stain = grime(at * 0.6);
	float variation = grime_hash(floor(at / tile_size + 0.5));
	ALBEDO = tint * (0.93 + 0.1 * variation) * (1.0 - 0.45 * seam) * (1.0 - 0.35 * smoothstep(0.35, 0.85, stain));
	ROUGHNESS = 0.45 + 0.45 * stain;
	SPECULAR = 0.4;
}
