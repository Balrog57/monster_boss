shader_type canvas_item;
render_mode blend_premul_alpha;

// Les sprites Wave sont extraits en alpha droit. Reconstituer les quatre
// texels premultiplies AVANT de filtrer, pour ne pas melanger les couleurs
// des pixels transparents aux contours. Les fondus agissent aussi sur RGB.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

vec4 atlas_pixel(vec4 pixel) {
	return floor(vec4(pixel.rgb * pixel.a, pixel.a) * 255.0 + 0.5);
}

void fragment() {
	ivec2 dims = textureSize(TEXTURE, 0);
	ivec2 last = dims - ivec2(1);
	vec2 p = UV * vec2(dims) - 0.5;
	ivec2 ij = ivec2(floor(p));
	// Stabiliser les demi-texels sur les deux triangles du rectangle.
	vec2 f = floor(fract(p) * 256.0 + 0.5) / 256.0;
	ivec2 lo = clamp(ij, ivec2(0), last);
	ivec2 hi = clamp(ij + ivec2(1), ivec2(0), last);
	vec4 top = mix(atlas_pixel(texelFetch(TEXTURE, lo, 0)),
		atlas_pixel(texelFetch(TEXTURE, ivec2(hi.x, lo.y), 0)), f.x);
	vec4 bottom = mix(atlas_pixel(texelFetch(TEXTURE, ivec2(lo.x, hi.y), 0)),
		atlas_pixel(texelFetch(TEXTURE, hi, 0)), f.x);
	// Arrondi observe sur les deux gradients RGBA8888 (bougie et torche).
	// Aux demi-unites 15.5, 31.5, ... 111.5, le resultat monte a l'octet
	// suivant. A 127.5 et 191.5 il reste a l'octet inferieur.
	vec4 value = mix(top, bottom, f.y) * vec4(tint.rgb * tint.a, tint.a);
	vec4 tie = vec4(equal(mod(value, 16.0), vec4(15.5)));
	vec4 rounded = ceil(value - 0.5) + tie * (1.0 - step(vec4(112.0), value));
	COLOR = rounded / 255.0;
}
