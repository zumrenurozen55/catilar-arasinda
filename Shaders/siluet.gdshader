shader_type canvas_item;

// Çizimi siyah silüete çevirir, kenarına ince bir ışık çizgisi koyar.
// Renkli çizim bozulmaz, sadece ekranda böyle görünür.

uniform vec4 govde : source_color = vec4(0.035, 0.03, 0.06, 1.0);
uniform vec4 kenar : source_color = vec4(0.72, 0.78, 0.95, 0.8);
uniform float kalinlik = 2.5;
uniform float parlama : hint_range(0.0, 1.0) = 0.0; // vurulunca beyaza döner

void fragment() {
	float a = texture(TEXTURE, UV).a;
	float cevre = 0.0;
	for (int i = 0; i < 8; i++) {
		float aci = float(i) * TAU / 8.0;
		cevre = max(cevre, texture(TEXTURE, UV + vec2(cos(aci), sin(aci)) * TEXTURE_PIXEL_SIZE * kalinlik).a);
	}
	vec3 renk = mix(govde.rgb, vec3(1.0), parlama);
	float cizgi = clamp(cevre - a, 0.0, 1.0) * kenar.a;
	float toplam = a + cizgi;
	COLOR = vec4((renk * a + kenar.rgb * cizgi) / max(toplam, 0.001), toplam);
}
