shader_type canvas_item;
// Nevoa luminosa em movimento (assinatura do Cemiterio Real)
uniform vec4 cor : source_color = vec4(0.72, 0.76, 0.92, 1.0);
uniform float intensidade = 0.16;
uniform float velocidade = 0.016;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	float n = ruido(uv * vec2(6.0, 2.2) + vec2(TIME * velocidade * 10.0, 0.0)) * 0.65
		+ ruido(uv * vec2(13.0, 4.5) - vec2(TIME * velocidade * 6.0, 0.0)) * 0.35;
	float faixa = smoothstep(0.0, 0.35, uv.y) * smoothstep(1.0, 0.55, uv.y);
	COLOR = vec4(cor.rgb, n * faixa * intensidade);
}
