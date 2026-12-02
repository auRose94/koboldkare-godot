shader_type spatial;
// Unity MappedDecalable equivalent: albedo sampled on UV0, the runtime-painted
// decal map (_DecalColorMap) sampled on UV2 (Unity mesh.uv2 -> glTF TEXCOORD_1
// -> Godot UV2). The decal texture is painted per-surface at runtime by
// DecalSurface.gd.

uniform sampler2D albedo : source_color;
uniform sampler2D decal : source_color;
uniform float decal_strength : hint_range(0.0, 1.0) = 1.0;
uniform bool decal_use_uv0 = false;

void fragment() {
	vec4 alb = texture(albedo, UV);
	vec2 decal_uv = decal_use_uv0 ? UV : UV2;
	vec4 dec = texture(decal, decal_uv);
	ALBEDO = mix(alb.rgb, dec.rgb, dec.a * decal_strength);
	ROUGHNESS = 0.9;
}
