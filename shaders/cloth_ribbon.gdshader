shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// 布料飘带（Verlet 模拟的 ImmediateMesh 输出）：根→梢渐变 + 透光 + 梢部自发光描边

uniform vec3 col_root : source_color = vec3(0.45, 0.08, 0.08);
uniform vec3 col_tip : source_color = vec3(0.85, 0.22, 0.16);
uniform float emit_energy = 0.22;
uniform float roughness = 0.82;
uniform float backlight = 0.45;

void fragment() {
	float t = smoothstep(0.05, 0.95, UV.y);
	vec3 c = mix(col_root, col_tip, t);
	ALBEDO = c;
	ROUGHNESS = roughness;
	METALLIC = 0.0;
	SPECULAR = 0.25;
	BACKLIGHT = c * backlight;
	EMISSION = col_tip * emit_energy * smoothstep(0.55, 1.0, t);
}
