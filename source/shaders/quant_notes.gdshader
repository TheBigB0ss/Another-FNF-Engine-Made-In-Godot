shader_type canvas_item;

uniform vec4 r_color: source_color = vec4(1.0);
uniform vec4 g_color: source_color = vec4(1.0);
uniform vec4 b_color: source_color = vec4(1.0);

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	
	float white_mask = min(tex.r, min(tex.g, tex.b));
	
	vec3 masks = max(vec3(0.0), tex.rgb - vec3(white_mask));
	vec3 result = masks.r * r_color.rgb + masks.g * g_color.rgb + masks.b * b_color.rgb + vec3(white_mask);
	
	COLOR = vec4(result, tex.a * COLOR.a);
}
