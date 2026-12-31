shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
// ============================================================================
// 墨仙途 · 混合材质 + 置换贴图（GL Compatibility 可用）
//  - 三向投影（世界空间）铺两层材质：albedo_a（石板）与 albedo_b（青苔泥垢）
//  - disp_tex（floor_disp.png）：R 高度 → 顶点置换（地板）/ 程序化凹凸法线，
//    G 积水洼 → 低粗糙度湿石反光，B 尘垢掩膜 → 混合第二层材质
//  - 墙面：disp_amp=0（不置换），grime_y>0 让青苔从墙脚往上爬
// ============================================================================

uniform sampler2D albedo_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D disp_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint_a : source_color = vec3(1.0);
uniform vec3 tint_b : source_color = vec3(1.0);
uniform vec3 wet_tint : source_color = vec3(0.55, 0.66, 0.86);

uniform float tile = 0.115;          // 材质平铺：1 / 米
uniform float disp_amp = 0.16;       // 置换振幅（米）；墙面设 0
uniform float disp_freq = 0.19;      // 高度图世界频率
uniform float grime_scale = 0.62;    // 尘垢掩膜强度
uniform float grime_y = 99.0;        // >0 时：世界高度低于该值处青苔渐强（墙脚）
uniform float puddle_amount = 1.0;   // 积水强度（0 = 关）
uniform float puddle_rough = 0.46;
uniform float base_rough = 0.84;
uniform float bump_strength = 2.2;
uniform vec3 emission_col : source_color = vec3(0.0);
uniform float emission_energy = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (disp_amp > 0.0001) {
		float h = texture(disp_tex, wpos.xz * disp_freq).r;
		VERTEX.y += (h - 0.80) * disp_amp;
	}
}

void fragment() {
	vec3 an = abs(wnrm);
	vec3 bw = an * an * an * an;
	bw /= max(bw.x + bw.y + bw.z, 0.0001);

	vec2 uX = wpos.zy * tile;
	vec2 uY = wpos.xz * tile;
	vec2 uZ = wpos.xy * tile;
	vec3 ca = texture(albedo_a, uX).rgb * bw.x + texture(albedo_a, uY).rgb * bw.y + texture(albedo_a, uZ).rgb * bw.z;
	vec3 cb = texture(albedo_b, uX).rgb * bw.x + texture(albedo_b, uY).rgb * bw.y + texture(albedo_b, uZ).rgb * bw.z;

	vec2 mX = wpos.zy * disp_freq;
	vec2 mY = wpos.xz * disp_freq;
	vec2 mZ = wpos.xy * disp_freq;
	vec3 md = texture(disp_tex, mX).rgb * bw.x + texture(disp_tex, mY).rgb * bw.y + texture(disp_tex, mZ).rgb * bw.z;

	float grime = clamp(md.b * grime_scale + (1.0 - md.r) * 0.30, 0.0, 1.0);
	if (grime_y < 90.0) {
		grime *= clamp((grime_y - wpos.y) / grime_y, 0.0, 1.0) * 1.35;
	}
	grime = clamp(grime, 0.0, 1.0);
	float pud = smoothstep(0.35, 0.85, md.g) * puddle_amount * clamp(wnrm.y, 0.0, 1.0) * 0.8;

	vec3 col = mix(ca * tint_a, cb * tint_b, grime);
	// 湿石：压暗并向冷色偏移（只留一层柔和反光，不要糊成白块）
	col = mix(col, col * wet_tint * 0.66, pud * 0.9);

	ALBEDO = col;
	ROUGHNESS = mix(mix(base_rough, 0.96, grime), puddle_rough, pud);
	METALLIC = 0.0;
	SPECULAR = mix(0.30, 0.52, pud);

	// 程序化凹凸法线：对高度图求 XZ 梯度加到几何法线上（仅近水平面）
	if (bump_strength > 0.0001 && wnrm.y > 0.6) {
		float e = 0.22;
		float h0 = texture(disp_tex, wpos.xz * disp_freq).r;
		float hx = texture(disp_tex, (wpos.xz + vec2(e, 0.0)) * disp_freq).r;
		float hz = texture(disp_tex, (wpos.xz + vec2(0.0, e)) * disp_freq).r;
		vec3 gn = normalize(cross(dFdy(wpos), dFdx(wpos)));
		if (gn.y < 0.0) {
			gn = -gn;
		}
		vec3 wn = normalize(gn + vec3(-(hx - h0) * bump_strength, 0.0, -(hz - h0) * bump_strength));
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	}
	EMISSION = emission_col * emission_energy;
}
