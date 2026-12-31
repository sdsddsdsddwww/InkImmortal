// Adapted from magic_circle_lite.gdshader — MIT, Dimension Almios
// (https://github.com/dimensionalmios/godot-vfx-shaders-lite).
// Converted from canvas_item to a spatial additive ground seal on QuadMesh (XZ plane).
// Drives by `appear` (0..1 draw-in), `spin` (rune ring rotation), `color`, `glow`.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.55, 0.8, 1.0, 1.0);
uniform float glow : hint_range(0.0, 3.0) = 1.2;
uniform float appear : hint_range(0.0, 1.0) = 1.0;
uniform float spin : hint_range(-2.0, 2.0) = 0.3;
uniform int star_points : hint_range(3, 8) = 3;
uniform float runes : hint_range(8.0, 48.0) = 24.0;
uniform float line_width : hint_range(0.003, 0.03) = 0.009;
uniform float intensity = 1.0;

float mc_hash(float n) {
	float p = fract(n * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float mc_stroke(float d, float w) {
	float aa = fwidth(d) + 1e-4;
	float core = 1.0 - smoothstep(w - aa, w + aa, abs(d));
	return core + glow * 0.35 * exp(-abs(d) * 28.0);
}

float mc_mark(float d, float w, float aa) {
	return 1.0 - smoothstep(w - aa, w + aa, abs(d));
}

float mc_polygon(vec2 p, float n, float rad, float turn) {
	float a = atan(p.y, p.x) + turn;
	float seg = TAU / n;
	return cos(floor(0.5 + a / seg) * seg - a) * length(p) - rad;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * spin;
	float v = 0.0;

	float turn = fract(a / TAU + 0.25);
	float sweep = 1.0 - smoothstep(appear * 1.6 - 0.07, appear * 1.6, turn);
	sweep *= mix(smoothstep(0.0, 0.05, turn), 1.0, smoothstep(0.95, 1.05, appear * 1.6));
	v += mc_stroke(r - 0.92, line_width * 1.4) * sweep;
	v += mc_stroke(r - 0.72, line_width) * sweep;
	v += mc_stroke(r - 0.30, line_width) * smoothstep(0.25, 0.42, appear);

	float count = floor(runes + 0.5);
	float ra = fract((a + t) / TAU) * count;
	float cell = floor(ra);
	vec2 q = vec2(fract(ra) - 0.5, (r - 0.82) / 0.1);
	float kind = mc_hash(cell + 3.0);
	float px = max(fwidth(p.x), fwidth(p.y)) + 1e-4;
	float bar_end = 0.3 + 0.4 * mc_hash(cell + 7.0);
	float bar = mc_mark(q.x * TAU * r / count, line_width * 0.8, px) * (1.0 - smoothstep(bar_end * 0.1 - px, bar_end * 0.1 + px, abs(r - 0.82)));
	float dotm = mc_mark(length(vec2(q.x * TAU * r / count, r - 0.82)) - 0.012, line_width * 0.7, px);
	float show = step(cell / count, appear * 1.3 - 0.3);
	v += (kind < 0.55 ? bar : (kind < 0.8 ? dotm : 0.0)) * show;

	float n = float(star_points);
	float grow = smoothstep(0.35, 1.0, appear);
	float inside = step(r, 0.72);
	v += mc_stroke(mc_polygon(p, n, 0.36 * grow, -t * 0.6), line_width) * inside * grow;
	v += mc_stroke(mc_polygon(p, n, 0.36 * grow, -t * 0.6 + PI / n), line_width) * inside * grow;

	v += mc_stroke(r - 0.08 - 0.01 * sin(TIME * 2.0), line_width) * grow;
	v += glow * 0.25 * exp(-r * 6.0) * grow;
	v *= 1.0 - smoothstep(0.96, 1.0, r);

	vec3 col = mix(color.rgb, vec3(1.0, 1.0, 1.0), clamp(v - 1.0, 0.0, 0.6));
	float lum = clamp(min(v, 1.6) * intensity * color.a, 0.0, 1.0);
	ALBEDO = col * lum;
	ALPHA = lum;
}
