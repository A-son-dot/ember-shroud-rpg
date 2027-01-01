shader_type canvas_item;

uniform vec4 vignette_color : source_color = vec4(0.6, 0.05, 0.05, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float softness : hint_range(0.1, 1.0) = 0.55;

void fragment() {
	float dist = distance(UV, vec2(0.5, 0.5));
	float vig = smoothstep(0.32, 0.32 + softness * 0.68, dist);
	COLOR = vec4(vignette_color.rgb, vig * intensity);
}
