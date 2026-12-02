shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_mix;

// Unity-faithful decal projector (the `DrawRenderer(renderer, projector)`
// analogue). The MESH is drawn into a per-surface runtime RenderTexture; its
// vertices are flattened into the UV2 plane (the decal channel), so every
// fragment lands at the texel corresponding to its UV2. The fragment then
// writes a STAMP where its real world position falls inside the stamp box
// oriented by the hit normal — milk/paint stamps and water-erase stamps.
//
// Rendered by DecalSurfaceGPU into a persistent (never-cleared) SubViewport,
// then sampled by the decalable material on UV2.

uniform vec3 stamp_position = vec3(0.0);
uniform vec3 stamp_normal = vec3(0.0, 1.0, 0.0);
uniform vec2 stamp_size = vec2(0.5, 0.5);
uniform float stamp_depth = 0.5;
uniform sampler2D stamp : source_color;
uniform vec4 stamp_color : source_color = vec4(1.0);
uniform bool erase = false;
uniform bool use_uv0_fallback = false;
// The source mesh's world transform — used to compute the REAL world position
// of each vertex (the projector mesh itself sits at the identity transform and
// is flattened into the UV2 plane for the ortho camera).
uniform mat4 source_model = mat4(1.0);

varying vec3 world_pos;
varying vec2 v_uv2;

void vertex() {
	world_pos = (source_model * vec4(VERTEX, 1.0)).xyz;
	// Flatten the mesh into the UV2 plane [0,1]^2; the ortho camera in the
	// SubViewport projects this so UV2 texel == viewport texel.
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
	vec4 c = texture(stamp, vec2(u, v) * 0.5 + 0.5);
	if (erase) {
		// water cleaning: write transparent to clear the stamp area.
		ALBEDO = vec3(0.0);
		ALPHA = 0.0;
	} else {
		ALBEDO = c.rgb * stamp_color.rgb;
		ALPHA = c.a * stamp_color.a;
	}
}
