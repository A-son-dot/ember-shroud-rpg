shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_road : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_grass : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_shroud : source_color, filter_linear_mipmap, repeat_enable;
uniform float uv_scale = 0.18;
uniform float shroud_purified : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 xz_uv = v_world_pos.xz * uv_scale;
	vec3 road_col = texture(tex_road, xz_uv * 1.35).rgb;
	vec3 grass_col = texture(tex_grass, xz_uv).rgb;
	vec3 shroud_col = texture(tex_shroud, xz_uv * 0.95).rgb;

	// Fast triplanar sample for rock so steep cliff walls never stretch
	vec3 blend_n = abs(v_world_nrm);
	blend_n = pow(blend_n, vec3(3.0));
	blend_n /= max(blend_n.x + blend_n.y + blend_n.z, 0.0001);
	vec3 rock_x = texture(tex_rock, v_world_pos.zy * uv_scale * 1.1).rgb;
	vec3 rock_y = texture(tex_rock, v_world_pos.xz * uv_scale * 1.1).rgb;
	vec3 rock_z = texture(tex_rock, v_world_pos.xy * uv_scale * 1.1).rgb;
	vec3 rock_col = rock_x * blend_n.x + rock_y * blend_n.y + rock_z * blend_n.z;

	// Vertex color splat weights: r=road, g=grass, b=rock, a=shroud
	vec4 w = COLOR;
	float wsum = max(w.r + w.g + w.b + w.a, 0.0001);
	w /= wsum;

	// Subtle macro color variation across grass so large meadows feel organic
	float macro = 0.92 + 0.14 * sin(v_world_pos.x * 0.11 + v_world_pos.z * 0.07) * cos(v_world_pos.z * 0.13);
	grass_col *= macro;

	// Purify Shroud basalt smoothly into warm moss/grass when boss falls
	vec3 active_shroud = mix(shroud_col, mix(grass_col * 0.92, vec3(0.44, 0.42, 0.34), 0.35), shroud_purified);
	vec3 col = road_col * w.r + grass_col * w.g + rock_col * w.b + active_shroud * w.a;

	ALBEDO = col;
	ROUGHNESS = clamp(0.88 - w.r * 0.08 + w.b * 0.06, 0.72, 0.96);
	METALLIC = w.a * (1.0 - shroud_purified) * 0.08;

	// Subtle pulsing violet corruption veins in the Shroud basin
	float pulse = 0.65 + 0.35 * sin(TIME * 2.1 + v_world_pos.x * 0.35 + v_world_pos.z * 0.25);
	float vein = smoothstep(0.55, 0.88, sin(v_world_pos.x * 0.55) * cos(v_world_pos.z * 0.48));
	EMISSION = vec3(0.42, 0.14, 0.72) * (w.a * vein * pulse * 0.38 * (1.0 - shroud_purified));
}
