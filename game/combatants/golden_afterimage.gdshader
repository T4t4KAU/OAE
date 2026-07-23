shader_type canvas_item;
render_mode blend_add;

uniform vec3 glow_color : source_color = vec3(1.0, 0.62, 0.08);
uniform float glow_strength = 1.35;

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	float alpha = source.a * COLOR.a;
	COLOR = vec4(glow_color * glow_strength, alpha);
}
