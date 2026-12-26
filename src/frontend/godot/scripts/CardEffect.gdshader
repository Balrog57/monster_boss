shader_type canvas_item;
// DBMGame.CardEffectpsTexture.frag : gris = 0,3 R + 0,55 G + 0,15 B ; mix(gris, couleur, Amount) ; le tout x outColor (couleur de sommet = teinte x opacite).
// `amt` = Amount de CardMaterial (1 = couleur, 0 = gris). Sans le x outColor, la modulation du noeud (opacite 0,8 d'une carte grisee) serait perdue.
uniform float amt : hint_range(0.0, 1.0) = 1.0;
varying vec4 out_color;
// FlipCardBehavior rotates about Y. The parent supplies cos(angle) on X.
// The signed half-depth is expressed in units of camera distance.
uniform vec2 card_size = vec2(0.0);
uniform float half_depth = 0.0;
varying vec3 projected;

void vertex() {
	out_color = COLOR; // couleur de sommet x modulate (parents compris)
	float reciprocal = 1.0 / (1.0 - (2.0 * UV.x - 1.0) * half_depth);
	if (half_depth != 0.0) {
		vec2 center = card_size * 0.5;
		VERTEX = center + (VERTEX - center) * reciprocal;
	}
	projected = vec3(UV, 1.0) * reciprocal;
}

void fragment() {
	vec4 c = texture(TEXTURE, projected.xy / projected.z);
	float g = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	COLOR = vec4(mix(vec3(g), c.rgb, amt), c.a) * out_color;
}
