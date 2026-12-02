shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_sub;

uniform vec3 stamp_position = vec3(0.0);
uniform vec3 stamp_normal = vec3(0.0, 1.0, 0.0);
uniform vec2 stamp_size = vec2(0.5, 0.5);
uniform float stamp_depth = 0.5;
uniform mat4 source_model = mat4(1.0);
uniform bool use_uv0_fallback = false;

varying vec3 world_pos;
varying vec2 v_uv2;

void vertex() {
	world_pos = (source_model * vec4(VERTEX, 1.0)).xyz;
	v_uv2 = use_uv0_fallback ? UV : UV2;
	VERTEX = vec3(v_uv2.x, v_uv2.y, 0.0);
}

void fragment() {
	vec3 rel = world_pos - stamp_position;
	vec3 n = normalize(stamp_normal);
	vec3 t = normalize(cross(n, vec3(0.0, 1.0, 0.0)));
	if (length(t) < 0.001) {
		t = normalize(cross(n, vec3(1.0, 0.0, 0.0)));
	}
	vec3 b = normalize(cross(n, t));
	float u = dot(rel, t) / max(stamp_size.x, 0.0001);
	float v = dot(rel, b) / max(stamp_size.y, 0.0001);
	float d = dot(rel, n);
	if (abs(u) > 1.0 || abs(v) > 1.0 || abs(d) > stamp_depth) {
		discard;
	}
	// Subtractive blending removes the existing decal alpha in this projected area.
	ALBEDO = vec3(0.0);
	ALPHA = 1.0;
}
