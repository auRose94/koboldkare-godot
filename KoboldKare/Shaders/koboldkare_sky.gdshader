// Port of Unity "Unlit/KoboldKareSkybox" (Amplify Shader Editor export).
// Faithful translation: Properties -> uniforms, ASE helper math verbatim-ish GLSL,
// surf() body -> fragment(). See tools/test_shaders.sh for the headless gate that
// compiles every .gdshader here. Known approximations / open items:
// - VIEW_DIRECTION/LIGHT_DIRECTION stand in for Unity's per-vertex-interpolated
//   world dirs (constant screen-wide — equivalent for this unlit background).
//   The dummy headless backend can't inject either, so CI validation is DEFERRED;
//   the translation itself compiles clean when both are stubbed (verified).
// - Runtime risk: under `unshaded` Godot skips light passes, so LIGHT_DIRECTION
//   may not resolve in-game. If the sun/moon disc doesn't show, wire a
//   _SunDirection uniform from the DirectionalLight instead.
shader_type spatial;
render_mode unshaded, cull_front;

uniform float _StarFrequency = 100.0;
uniform float _BlendOffset = 0.25;
uniform float _StarPinpointy = 0.9;
uniform float _StarVariance = 1.0;
uniform float _DarkSpotScale = 1.0;
uniform float _SunSize = 0.1;
uniform vec4 _NightColor = vec4(0.06966787, 0.008009965, 0.1132075, 0.0);
uniform float _HDRSun = 2.0;
uniform float _Eclipse = 0.0;

// ASE saturates scalars AND vectors — provide the full overload set (GLSL-style
// scalar-bounds broadcast is avoided; explicit vecN bounds are always safe).
float saturate(float x) { return clamp(x, 0.0, 1.0); }
vec2 saturate(vec2 x) { return clamp(x, vec2(0.0), vec2(1.0)); }
vec3 saturate(vec3 x) { return clamp(x, vec3(0.0), vec3(1.0)); }
vec4 saturate(vec4 x) { return clamp(x, vec4(0.0), vec4(1.0)); }

vec3 mod3D289(vec3 x) { return x - floor(x / 289.0) * 289.0; }
vec4 mod3D289(vec4 x) { return x - floor(x / 289.0) * 289.0; }
vec4 permute(vec4 x) { return mod3D289((x * 34.0 + 1.0) * x); }
vec4 taylorInvSqrt(vec4 r) { return vec4(1.79284291400159 - r * 0.85373472095314); }

float snoise(vec3 v) {
	const vec2 C = vec2(1.0 / 6.0, 1.0 / 3.0);
	vec3 i = floor(v + dot(v, C.yyy));
	vec3 x0 = v - i + dot(i, C.xxx);
	vec3 g = step(x0.yzx, x0.xyz);
	vec3 l = 1.0 - g;
	vec3 i1 = min(g.xyz, l.zxy);
	vec3 i2 = max(g.xyz, l.zxy);
	vec3 x1 = x0 - i1 + C.xxx;
	vec3 x2 = x0 - i2 + C.yyy;
	vec3 x3 = x0 - 0.5;
	i = mod3D289(i);
	vec4 p = permute(permute(permute(i.z + vec4(0.0, i1.z, i2.z, 1.0)) + i.y + vec4(0.0, i1.y, i2.y, 1.0)) + i.x + vec4(0.0, i1.x, i2.x, 1.0));
	vec4 j = p - 49.0 * floor(p / 49.0);
	vec4 x_ = floor(j / 7.0);
	vec4 y_ = floor(j - 7.0 * x_);
	vec4 x = (x_ * 2.0 + 0.5) / 7.0 - 1.0;
	vec4 y = (y_ * 2.0 + 0.5) / 7.0 - 1.0;
	vec4 h = 1.0 - abs(x) - abs(y);
	vec4 b0 = vec4(x.xy, y.xy);
	vec4 b1 = vec4(x.zw, y.zw);
	vec4 s0 = floor(b0) * 2.0 + 1.0;
	vec4 s1 = floor(b1) * 2.0 + 1.0;
	vec4 sh = -step(h, vec4(0.0));   // GLSL ES: no scalar->vec broadcast (Unity HLSL did)
	vec4 a0 = b0.xzyw + s0.xzyw * sh.xxyy;
	vec4 a1 = b1.xzyw + s1.xzyw * sh.zzww;
	vec3 g0 = vec3(a0.xy, h.x);
	vec3 g1 = vec3(a0.zw, h.y);
	vec3 g2 = vec3(a1.xy, h.z);
	vec3 g3 = vec3(a1.zw, h.w);
	vec4 norm = taylorInvSqrt(vec4(dot(g0, g0), dot(g1, g1), dot(g2, g2), dot(g3, g3)));
	g0 *= norm.x; g1 *= norm.y; g2 *= norm.z; g3 *= norm.w;
	vec4 m = max(vec4(0.6) - vec4(dot(x0, x0), dot(x1, x1), dot(x2, x2), dot(x3, x3)), vec4(0.0));
	m = m * m; m = m * m;
	vec4 px = vec4(dot(x0, g0), dot(x1, g1), dot(x2, g2), dot(x3, g3));
	return 42.0 * dot(m, px);
}

vec2 voronoihash45(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float voronoi45(vec2 v, float time, inout vec2 id, inout vec2 mr, float smoothness, inout vec2 smoothId) {
	vec2 n = floor(v);
	vec2 f = fract(v);   // GLSL: fract(), not Unity's frac()
	float F1 = 8.0;
	float F2 = 8.0; vec2 mg = vec2(0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = voronoihash45(n + g);
			o = (sin(time + o * 6.2831) * 0.5 + 0.5); vec2 r = f - g - o;
			float d = 0.5 * dot(r, r);
			if (d < F1) { F2 = F1; F1 = d; mg = g; mr = r; id = o; }
			else if (d < F2) { F2 = d; }
		}
	}
	return F1;
}

vec2 voronoihash46(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float voronoi46(vec2 v, float time, inout vec2 id, inout vec2 mr, float smoothness, inout vec2 smoothId) {
	vec2 n = floor(v);
	vec2 f = fract(v);   // GLSL: fract(), not Unity's frac()
	float F1 = 8.0;
	float F2 = 8.0; vec2 mg = vec2(0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = voronoihash46(n + g);
			o = (sin(time + o * 6.2831) * 0.5 + 0.5); vec2 r = f - g - o;
			float d = 0.5 * dot(r, r);
			if (d < F1) { F2 = F1; F1 = d; mg = g; mr = r; id = o; }
			else if (d < F2) { F2 = d; }
		}
	}
	return F1;
}

// NOTE: Unity's Gradient used `int` for these fields (type/colorsLength/alphasLength),
// but they're consumed as lerp weights / step() edges — keep them float to avoid
// mix()/step() type-coercion errors in Godot GLSL. Values are identical at runtime.
struct Gradient {
	float type;
	float colorsLength;
	float alphasLength;
	vec4 colors[8];
	vec2 alphas[8];
};

Gradient NewGradient(float type, float colorsLength, float alphasLength,
	vec4 colors0, vec4 colors1, vec4 colors2, vec4 colors3, vec4 colors4, vec4 colors5, vec4 colors6, vec4 colors7,
	vec2 alphas0, vec2 alphas1, vec2 alphas2, vec2 alphas3, vec2 alphas4, vec2 alphas5, vec2 alphas6, vec2 alphas7) {
	Gradient g;
	g.type = type;
	g.colorsLength = colorsLength;
	g.alphasLength = alphasLength;
	g.colors[0] = colors0; g.colors[1] = colors1; g.colors[2] = colors2; g.colors[3] = colors3;
	g.colors[4] = colors4; g.colors[5] = colors5; g.colors[6] = colors6; g.colors[7] = colors7;
	g.alphas[0] = alphas0; g.alphas[1] = alphas1; g.alphas[2] = alphas2; g.alphas[3] = alphas3;
	g.alphas[4] = alphas4; g.alphas[5] = alphas5; g.alphas[6] = alphas6; g.alphas[7] = alphas7;
	return g;
}

vec4 SampleGradient(Gradient gradient, float time) {
	vec3 color = gradient.colors[0].rgb;
	for (int c = 1; c < 8; c++) {
		float colorPos = saturate((time - gradient.colors[c-1].w) / (0.00001 + (gradient.colors[c].w - gradient.colors[c-1].w)) * step(float(c), float(gradient.colorsLength) - 1.0));
		color = mix(color, gradient.colors[c].rgb, mix(colorPos, step(0.01, colorPos), gradient.type));
	}
	float alpha = gradient.alphas[0].x;
	for (int a = 1; a < 8; a++) {
		float alphaPos = saturate((time - gradient.alphas[a-1].y) / (0.00001 + (gradient.alphas[a].y - gradient.alphas[a-1].y)) * step(float(a), float(gradient.alphasLength) - 1.0));
		alpha = mix(alpha, gradient.alphas[a].x, mix(alphaPos, step(0.01, alphaPos), gradient.type));
	}
	return vec4(color, alpha);
}

vec3 RotateAroundAxis(vec3 center, vec3 original, vec3 u, float angle) {
	vec3 o = original - center;
	float C = cos(angle);
	float S = sin(angle);
	float t = 1.0 - C;
	// Unity float3x3 ctor is ROW-major and mul(M,v) == M*v; Godot GLSL builds mat3
	// COLUMN-wise, so assemble the same numeric matrix from its columns to keep G*o
	// identical to Unity's mul(finalMatrix, original).
	float m00 = t*u.x*u.x + C,     m01 = t*u.x*u.y - S*u.z, m02 = t*u.x*u.z + S*u.y;
	float m10 = t*u.x*u.y + S*u.z, m11 = t*u.y*u.y + C,     m12 = t*u.y*u.z - S*u.x;
	float m20 = t*u.x*u.z - S*u.y, m21 = t*u.y*u.z + S*u.x, m22 = t*u.z*u.z + C;
	mat3 finalMatrix = mat3(vec3(m00, m10, m20), vec3(m01, m11, m21), vec3(m02, m12, m22));
	return finalMatrix * o + center;
}

void fragment() {
	// Godot provides PI/TAU/E as globals in shaders — use them directly.
	vec3 ase_viewDir = normalize(VIEW_DIRECTION);   // i.viewDir (World, normalized) — constant screen-wide for a skybox

	float simplePerlin3D73 = snoise(ase_viewDir * _DarkSpotScale);
	simplePerlin3D73 = simplePerlin3D73 * 0.5 + 0.5;
	float time45 = 0.0;
	vec2 voronoiSmoothId45 = vec2(0);
	vec3 appendResult8 = (vec3(ase_viewDir.x, 0.0, ase_viewDir.z));
	vec3 normalizeResult7 = normalize(appendResult8);
	vec3 break9 = normalizeResult7;
	float temp_output_13_0 = asin(ase_viewDir.y);
	vec2 appendResult4 = (vec2((0.0 + (atan(break9.x, break9.z) - (-1.0 * PI)) * (1.0 - 0.0) / (PI - (-1.0 * PI))),
		(0.0 + (temp_output_13_0 - (-1.0 * PI)) * (1.0 - 0.0) / (PI - (-1.0 * PI)))));
	vec2 coords45 = (appendResult4 * vec2(5, 5)) * _StarFrequency;
	vec2 id45 = vec2(0);
	vec2 uv45 = vec2(0);
	float voroi45 = voronoi45(coords45, time45, id45, uv45, 0, voronoiSmoothId45);
	float mulTime186 = TIME * 2.0;
	vec2 break7_g33 = id45;
	float lerpResult69_g33 = mix(min((sin((mulTime186 + (break7_g33.y * 100.0))) + 1.5), 1.0), 1.0, break7_g33.y);
	float temp_output_9_0_g33 = _StarVariance;
	float lerpResult50_g33 = mix((_StarPinpointy * lerpResult69_g33), 1000.0, (temp_output_9_0_g33 * break7_g33.y));
	float temp_output_42_0_g33 = pow((1.0 - saturate(voroi45)), lerpResult50_g33);
	float lerpResult45_g33 = mix(temp_output_42_0_g33, (temp_output_42_0_g33 * break7_g33.x), temp_output_9_0_g33);
	float time46 = 0.0;
	vec2 voronoiSmoothId46 = vec2(0);
	vec2 appendResult22 = (vec2(ase_viewDir.x, ase_viewDir.z));
	vec2 coords46 = appendResult22 * _StarFrequency;
	vec2 id46 = vec2(0);
	vec2 uv46 = vec2(0);
	float voroi46 = voronoi46(coords46, time46, id46, uv46, 0, voronoiSmoothId46);
	vec2 break7_g32 = id46;
	float lerpResult69_g32 = mix(min((sin((mulTime186 + (break7_g32.y * 100.0))) + 1.5), 1.0), 1.0, break7_g32.y);
	float temp_output_9_0_g32 = _StarVariance;
	float lerpResult50_g32 = mix((_StarPinpointy * lerpResult69_g32), 1000.0, (temp_output_9_0_g32 * break7_g32.y));
	float temp_output_42_0_g32 = pow((1.0 - saturate(voroi46)), lerpResult50_g32);
	float lerpResult45_g32 = mix(temp_output_42_0_g32, (temp_output_42_0_g32 * break7_g32.x), temp_output_9_0_g32);
	float lerpResult36 = mix((simplePerlin3D73 * lerpResult45_g33), (simplePerlin3D73 * lerpResult45_g32), saturate(sign((abs((-1.0 + (temp_output_13_0 - (-1.0 * PI)) * (1.0 - -1.0) / (PI - (-1.0 * PI)))) - _BlendOffset))));

	float dotResult214 = dot(normalize(VIEW_DIRECTION), normalize(LIGHT_DIRECTION));
	float SunGradient223 = saturate((dotResult214 - -1.0) * (1.0 - 0.0) / (1.0 - -1.0));
	Gradient gradient242 = NewGradient(0, 3, 2, vec4(0.3871961, 0.6081939, 0.8509804, 0), vec4(0.2666667, 0.5460913, 0.8509804, 0.04159609), vec4(0.3873883, 0.7686275, 0.7392303, 1), vec4(0), vec4(0), vec4(0), vec4(0), vec4(0), vec2(1, 0), vec2(1, 1), vec2(0), vec2(0), vec2(0), vec2(0), vec2(0), vec2(0));
	float dotResult236 = dot(vec3(0, 1, 0), normalize(LIGHT_DIRECTION));
	float LightIntensity240 = dotResult236;
	vec4 lerpResult235 = mix(_NightColor, SampleGradient(gradient242, SunGradient223), saturate(LightIntensity240));
	Gradient gradient425 = NewGradient(0, 3, 2, vec4(0.373637, 0.1864098, 0.6698113, 0), vec4(0.5921412, 0.2666667, 0.8509804, 0.04159609), vec4(0.254717, 0.002274259, 0, 1), vec4(0), vec4(0), vec4(0), vec4(0), vec4(0), vec2(1, 0), vec2(1, 1), vec2(0), vec2(0), vec2(0), vec2(0), vec2(0), vec2(0));
	float temp_output_462_0 = fract(_Eclipse);
	vec4 lerpResult427 = mix(lerpResult235, SampleGradient(gradient425, SunGradient223), saturate((saturate((1.0 - (abs((temp_output_462_0 - 1.0)) * 25.0))) + saturate((1.0 - (temp_output_462_0 * 25.0))))));
	float temp_output_228_0 = (_SunSize * _SunSize);
	float temp_output_3_0_g34 = (temp_output_228_0 - SunGradient223);
	vec3 normalizeResult429 = normalize(VIEW_DIRECTION);
	vec3 normalizeResult444 = normalize(vec3(1, 0, 0));
	vec3 rotatedValue435 = RotateAroundAxis(vec3(0, 0, 0), normalize(LIGHT_DIRECTION), normalizeResult444, (_Eclipse * (2.0 * PI)));
	float dotResult431 = dot(normalizeResult429, rotatedValue435);
	float MoonGradient433 = saturate((dotResult431 - -1.0) * (1.0 - 0.0) / (1.0 - -1.0));
	float temp_output_3_0_g37 = (temp_output_228_0 - MoonGradient433);
	vec4 temp_cast_0 = vec4(saturate((temp_output_3_0_g37 / fwidth(temp_output_3_0_g37))) * 10.0);
	// Unity writes o.Emission while LightingUnlit returns black (half4(0,0,0,s.Alpha)),
	// so the final pixel color IS the emission value. Under Godot's unshaded spatial
	// mode ALBEDO is that final color — assign there. (Writing "fragment().emission"
	// would re-enter fragment() and fail as recursion.)
	ALBEDO = saturate(((lerpResult36 * SunGradient223) + lerpResult427) + (saturate((temp_output_3_0_g34 / fwidth(temp_output_3_0_g34))) * _HDRSun) - temp_cast_0).rgb;
	ALPHA = 1.0;   // o.Alpha = 1
}
