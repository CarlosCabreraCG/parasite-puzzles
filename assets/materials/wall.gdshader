shader_type spatial;
// Panel de instalación: rodapié, zócalo pintado con el color de la sala y parte alta clara.

#include "grime.gdshaderinc"

uniform vec3 room_color : source_color = vec3(0.5);
// Centro de la pieza en el nivel, para que las juntas casen entre piezas.
uniform vec3 origin = vec3(0.0);

varying vec3 place;
varying vec3 facing;

void vertex() {
	place = VERTEX + origin;
	facing = NORMAL;
}

void fragment() {
	float along = abs(facing.x) > 0.5 ? place.z : place.x;
	float height = place.y;
	vec3 upper = mix(vec3(0.5, 0.53, 0.53), room_color, 0.15);
	vec3 color = mix(room_color * 0.75, upper, step(1.08, height));
	color = mix(color, vec3(0.07, 0.08, 0.1), step(height, 0.12));
	color = mix(color, room_color * 0.35, step(1.03, height) * step(height, 1.08));
	float seam = max(grime_seam(along, 2.0, 0.012), grime_seam(height - 2.35, 10.0, 0.012));
	color *= 1.0 - 0.5 * seam;
	float stain = grime(vec2(along * 0.8, height * 0.5));
	float low = 1.0 - smoothstep(0.1, 0.8, height);
	color *= 1.0 - 0.3 * smoothstep(0.4, 0.9, stain) - 0.25 * low * stain;
	ALBEDO = color;
	ROUGHNESS = 0.6 + 0.3 * stain;
	SPECULAR = 0.35;
}
