// Shader para eliminar fondos blancos o muy claros de sprites JPG.
// Hace transparentes los píxeles cuyo brillo supera el umbral configurado.
shader_type canvas_item;

// Umbral de brillo: píxeles con brillo mayor a este valor se vuelven transparentes.
// 0.85 funciona bien con fondos blancos puros o casi blancos.
uniform float threshold : hint_range(0.0, 1.0) = 0.85;
// Suavidad del borde de la transparencia (anti-aliasing del corte).
uniform float softness : hint_range(0.0, 0.2) = 0.05;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	// Calcula luminancia perceptual del píxel.
	float lum = dot(col.rgb, vec3(0.299, 0.587, 0.114));
	// También verifica saturación baja (blanco/gris tiene R≈G≈B).
	float max_ch = max(col.r, max(col.g, col.b));
	float min_ch = min(col.r, min(col.g, col.b));
	float sat = (max_ch > 0.0) ? (max_ch - min_ch) / max_ch : 0.0;
	// Píxeles brillantes Y de baja saturación → fondo blanco/gris.
	float is_bg = step(threshold - softness, lum) * step(sat, 0.18);
	// Suavizar el borde usando smoothstep en luminancia.
	float alpha_mask = 1.0 - smoothstep(threshold - softness, threshold + softness, lum) * step(sat, 0.18);
	COLOR = vec4(col.rgb, col.a * alpha_mask);
}
