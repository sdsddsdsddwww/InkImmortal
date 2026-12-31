shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
// 旗幡布料（顶点着色器风摆）：顶边钉死、下摆随风起伏；两侧与下摆金边、中轴符纹竖线
uniform vec3 cloth_color : source_color = vec3(0.42, 0.08, 0.08);
uniform vec3 trim_color : source_color = vec3(0.86, 0.68, 0.36);
uniform float wind_amp = 0.16;
uniform float wind_speed = 1.7;
uniform float edge_emit = 0.2;
uniform float top_is_v1 = 1.0;   // 1: UV.y=1 是顶（钉在檐下），0: UV.y=0 是顶

void vertex() {
	float up = mix(UV.y, 1.0 - UV.y, top_is_v1);     // 0 = 顶（钉住），1 = 下摆
	float pin = up * up;
	float ph = TIME * wind_speed + MODEL_MATRIX[3].x * 0.35 + MODEL_MATRIX[3].z * 0.21;
	float w = sin(ph + up * 3.6 + UV.x * 1.4) * 0.62 + sin(ph * 1.9 + UV.x * 4.0 + up * 5.2) * 0.38;
	VERTEX.y += (w * wind_amp + sin(ph * 0.71) * wind_amp * 0.4) * pin;   // 面外摆动（平面法线方向）
	VERTEX.x += sin(ph * 0.83 + up * 2.4) * wind_amp * 0.3 * pin;         // 面内轻摆
}

void fragment() {
	float up = mix(UV.y, 1.0 - UV.y, top_is_v1);
	vec3 c = cloth_color * (0.70 + 0.40 * up);
	float bx = min(UV.x, 1.0 - UV.x);
	float trim = smoothstep(0.06, 0.025, bx) + smoothstep(0.84, 0.965, up) * 0.95;
	float mid = smoothstep(0.026, 0.010, abs(UV.x - 0.5)) * 0.75 * smoothstep(0.08, 0.3, up);
	float band = smoothstep(0.035, 0.012, abs(up - 0.16)) * 0.55;
	float m = clamp(trim + mid + band, 0.0, 1.0);
	c = mix(c, trim_color, m);
	ALBEDO = c;
	ROUGHNESS = 0.86;
	METALLIC = 0.0;
	SPECULAR = 0.2;
	EMISSION = trim_color * edge_emit * m;
	BACKLIGHT = c * 0.4;
}
