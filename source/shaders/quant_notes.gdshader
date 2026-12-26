shader_type canvas_item;

uniform vec4 r_color : source_color = vec4(1.0);
uniform vec4 g_color : source_color = vec4(1.0);
uniform vec4 b_color : source_color = vec4(1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;

	vec3 result =
		tex.r * r_color.rgb +
		tex.g * g_color.rgb +
		tex.b * b_color.rgb;

	COLOR = vec4(result, tex.a);
}
