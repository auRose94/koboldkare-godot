// Godot 4 port of Packages/com.naelstrof.penetrationtech/Shaders/Penetration.cginc
// (PenetrationTech, Naelstrof). Unity-side original is HLSL for URP; this include
// is engine-agnostic Godot shading language: no shader_type/render_mode here, it
// only declares uniforms and functions for consumer shaders to #include.
//
// What this include does, in two halves:
//   1. Penetrator side: ToCatmullRomSpace_float maps a vertex from "dick space"
//      into a Catmull-Rom spline space (used by the penetrator's own deform
//      shader, i.e. the PenetratorDeformation ASE graph).
//   2. Penetrable side: GetDeformationFromPenetrators_float displaces penetrable
//      vertices outward along the penetrator's girth map (used by Kobold.shader's
//      vertex stage; the avatar's hole geometry gets pushed open instead of
//      intersecting). This is the half Kobold uses.
//
// STRUCT/BUFFER FLATTENING
// Unity feeds two StructuredBuffer<T> uniforms (CatmullSplineData and
// PenetratorData, 4 entries each). Godot shading language has no structured
// buffers and no uniform arrays of structs, so each buffer is flattened into
// parallel uniform arrays below, keeping the Unity base names. Field access
// "buffer[i].field" becomes "array[i]". Packing per uniform is documented on
// its declaration; the full runtime contract (who writes what, and how to pack
// it) is in the RUNTIME CONTRACT block below.
//
// MATRIX CONVENTION NOTE
// Unity HLSL mul(M, v) multiplies a column vector by a row-major matrix. Godot
// mat3/mat4 are column-major and constructed from column vectors, so matrices
// that the cginc built from 9/16 scalars are rebuilt here transposed
// (column-wise) so that G * v == Unity mul(M, v). Matrices the cginc filled by
// per-element writes are translated with the same per-element writes swapped
// into [column][row] order. The one place the cginc also called transpose()
// (dickToCatmullBasisTransform) needs no transpose in Godot: the column-wise
// construction already yields the post-transpose matrix.
//
// =============================================================================
// RUNTIME CONTRACT (Unity -> Godot port; runtime side NOT ported yet)
// =============================================================================
//
// UNIFORMS DECLARED BY THIS INCLUDE
//
// _CatmullSplines (Unity: StructuredBuffer<CatmullSplineData>, 4 entries)
//   Flattened into: _CatmullSplinesPointCount[4] (int),
//                   _CatmullSplinesArcLength[4] (float),
//                   _CatmullSplinesWeights[128] (vec4),
//                   _CatmullSplinesDistanceLUT[128] (float),
//                   _CatmullSplinesBinormalLUT[64] (vec3).
//   Unity feeder (penetrable side, the path Kobold consumes):
//     ProceduralDeformation.cs — NotifyPenetration() writes
//     splineData[index] = new CatmullDeformer.CatmullSplineData(penetrable.GetPath())
//     (index = slot of the Penetrable in its penetrableTargets list, 0..3) and
//     LateUpdate() binds the 4-entry ComputeBuffer to "_CatmullSplines" on every
//     target renderer via MaterialPropertyBlock each frame.
//   Unity feeder (penetrator side, for ToCatmullRomSpace_float consumers):
//     CatmullDeformer.cs — LateUpdate() binds a ONE-entry buffer built from its
//     own spline (the shader always samples curve 0 there), plus per-renderer
//     vectors _DickRootWorld/_DickForwardWorld/_DickUpWorld/_DickRightWorld and
//     float _CurveBlend. Those five are declared by the consumer shader (they
//     are NOT part of this include).
//   Raw spline math (weights, distanceLUT, binormalLUT) comes from
//   CatmullSpline.cs, baked in CatmullDeformer.CatmullSplineData's constructor.
//   Packing for the flattened arrays (curveIndex c, 0..3):
//     PointCount[c]        <- CatmullSplineData.pointCount (weights.Count + 1)
//     ArcLength[c]         <- CatmullSplineData.arcLength
//     Weights[c*32 + s*4 + r] <- the Unity float array weights[] grouped as
//         vec4 rows: Unity weights[s*16 + r*4 + k] -> component k. (s = spline
//         segment 0..7, r = matrix row 0..3, k = component 0..3; 32 rows = 8
//         segments * 4 rows per curve.)
//     DistanceLUT[c*32 + i]   <- CatmullSplineData.distanceLUT[i], i in 0..31
//     BinormalLUT[c*16 + i]   <- vec3(CatmullSplineData.binormalLUT[i*3 .. i*3+2])
//
// _PenetratorData* (Unity: StructuredBuffer<PenetratorData>, 4 entries)
//   Flattened into: _PenetratorDataBlend[4] (float),
//                   _PenetratorDataWorldDickLength[4] (float),
//                   _PenetratorDataWorldDistance[4] (float),
//                   _PenetratorDataGirthScaleFactor[4] (float),
//                   _PenetratorDataAngle[4] (float),
//                   _PenetratorDataInitialRight[4] (vec3),
//                   _PenetratorDataInitialUp[4] (vec3),
//                   _PenetratorDataHoleSubCurveCount[4] (int).
//   Unity feeder: ProceduralDeformation.cs — PenetratorData struct (its unsafe
//   C# struct is field-for-field the one kept below), filled in
//   NotifyPenetration() from Penetrator.cs accessors:
//     blend             = worldDistance > worldDickLength ? 0 : 1
//                         (worldDistance is the penetration depth pushed by
//                         Penetrator.cs via Penetrable.SetPenetrationDepth)
//     worldDickLength   = Penetrator.GetWorldLength()
//     worldDistance     = the notify's worldSpaceDistanceToPenisRoot
//     girthScaleFactor  = Penetrator.GetGirthScaleFactor()
//     angle             = Penetrator.GetPenetratorAngleOffset()
//     initialRight      = Penetrator path binormal at t=0 (CatmullSpline.GetBinormalFromT(0))
//     initialUp         = cross(path forward at t=0, initialRight).normalized
//     holeSubCurveCount = Penetrable.GetPath().GetWeights().Count
//   Unused slots are zeroed every LateUpdate (blend = 0 makes the shader skip
//   them — see GetDeformationFromPenetrator). NOTE: holeSubCurveCount is never
//   read by the shader; it is kept only for buffer-layout parity.
//
// _DickGirthMapX / _DickGirthMapY / _DickGirthMapZ / _DickGirthMapW (sampler2D)
//   One per penetrator slot, matching _PenetratorData*/curve slots X=0..W=3.
//   Unity feeder: ProceduralDeformation.cs NotifyPenetration() — SetTexture of
//   Penetrator.GetGirthMap() (or GetDetailMap() when the detailOnly flag is
//   set), cleared to Texture2D.blackTexture (girth mode) or grayTexture
//   (detail mode) when the penetrator fully exits. The textures themselves are
//   generated by Penetrator.cs through GirthData.cs: 64x64, R8, linear, USE
//   MIPMAPS (generated manually, autoGenerateMips = false), wrap U = Clamp,
//   V = Repeat. The mipmap requirement is load-bearing: the shader samples
//   them with an explicit LOD (diffDistance*smoothness*smoothness) to soften
//   compression with distance; without mips the trick degrades to a constant.
//
// PREPROCESSOR SWITCH
//   _PENETRATION_DEFORMATION_DETAIL_ON — Unity material keyword toggled by
//   ProceduralDeformation.cs (detailOnly flag) that switches the entry point
//   between full-girth deformation and detail-only deformation. Godot has no
//   material keywords; consumers #define it before including this file, or
//   duplicate the entry body. _PENETRATION_DEFORMATION_ON (the enable toggle in
//   Unity) gates the CALL SITE in the consumer (Kobold.shader's static switch),
//   not this include.
//
// CONSUMER-SIDE INPUTS (declared by the consumer, listed for porters)
//   uv2 param        — mesh UV2, one holeT per penetrator slot, BAKED into the
//                      mesh by ProceduralDeformation's editor "Bake All..."
//                      (nearest point on each penetrable's spline, per vertex).
//   compressibleDistance / smoothness — Kobold.shader material properties
//                      _CompressibleDistance / _Smoothness.
//   blend mask       — vertex color GREEN channel (Kobold lerps undeformed ->
//                      deformed by v.ase_color.g).
//
// TODO — RUNTIME PORT (not implemented; shader side is complete)
//   1. Port ProceduralDeformation.cs (GDScript or C#): track up to 4
//      Penetrables, pack the flattened _CatmullSplines*/_PenetratorData*
//      arrays per frame with the packing documented above, push the four
//      girth textures. Godot equivalent of MaterialPropertyBlock.SetBuffer /
//      SetTexture (per-instance uniforms or per-renderer ShaderMaterials).
//   2. Port CatmullSpline.cs spline baking (weights basis matrices, distance
//      LUT, binormal LUT) so the arrays above can be filled.
//   3. Port GirthData.cs / the GirthUnwrapRaw shader: render the penetrator
//      into a 64x64 single-channel texture WITH mipmaps, wrap U=Clamp V=Repeat.
//   4. Port ProceduralDeformation's editor UV2 bake (holeT per slot) into the
//      Godot mesh import/runtime path.
//   5. Keyword plumbing: expose _PENETRATION_DEFORMATION_DETAIL_ON to consumer
//      shaders (define-configure or duplicated entry bodies).
//   6. Known upstream rough edges kept faithful here (see TODO comments inline):
//      GetBinormalFromT reads index+1 which is out of the 16-entry LUT at t=1.0
//      (reads the next curve's data / OOB); runtime should keep holeT < 1.0 or
//      clamp upstream. holeSubCurveCount is dead data.
//
// =============================================================================

// Mirrors the cginc's #defines. SUB_SPLINE_COUNT is the max baked control
// points minus one; the buffers hold CURVE_COUNT (4) spline slots.
const int SUB_SPLINE_COUNT = 8;
const int BINORMAL_COUNT = 16;
const int DISTANCE_COUNT = 32;
const int CURVE_COUNT = 4;

// Unity: StructuredBuffer<CatmullSplineData> _CatmullSplines (flattened; packing
// documented in the RUNTIME CONTRACT above).
uniform int _CatmullSplinesPointCount[CURVE_COUNT];
uniform float _CatmullSplinesArcLength[CURVE_COUNT];
// SUB_SPLINE_COUNT*4 weight-matrix rows per curve, one vec4 per row.
uniform vec4 _CatmullSplinesWeights[SUB_SPLINE_COUNT * 4 * CURVE_COUNT];
uniform float _CatmullSplinesDistanceLUT[DISTANCE_COUNT * CURVE_COUNT];
uniform vec3 _CatmullSplinesBinormalLUT[BINORMAL_COUNT * CURVE_COUNT];

// Penetratable stuff down below
// Unity: sampler2D _DickGirthMapX/Y/Z/W — 64x64 R8 mipmapped girth/detail maps
// fed by ProceduralDeformation.cs (generated by GirthData.cs).
uniform sampler2D _DickGirthMapX;
uniform sampler2D _DickGirthMapY;
uniform sampler2D _DickGirthMapZ;
uniform sampler2D _DickGirthMapW;

// Unity: struct PenetratorData (kept identical to ProceduralDeformation.cs's
// unsafe C# struct). Filled from the flattened uniforms by GetPenetratorData().
struct PenetratorData {
	float blend;
	float worldDickLength;
	float worldDistance;
	float girthScaleFactor;
	float angle;
	vec3 initialRight;
	vec3 initialUp;
	int holeSubCurveCount;
};

// Unity: StructuredBuffer<PenetratorData> _PenetratorData (flattened).
uniform float _PenetratorDataBlend[CURVE_COUNT];
uniform float _PenetratorDataWorldDickLength[CURVE_COUNT];
uniform float _PenetratorDataWorldDistance[CURVE_COUNT];
uniform float _PenetratorDataGirthScaleFactor[CURVE_COUNT];
uniform float _PenetratorDataAngle[CURVE_COUNT];
uniform vec3 _PenetratorDataInitialRight[CURVE_COUNT];
uniform vec3 _PenetratorDataInitialUp[CURVE_COUNT];
uniform int _PenetratorDataHoleSubCurveCount[CURVE_COUNT];

// Replaces the cginc's "_PenetratorData[curveIndex]" buffer reads.
PenetratorData GetPenetratorData(int curveIndex) {
	PenetratorData data;
	data.blend = _PenetratorDataBlend[curveIndex];
	data.worldDickLength = _PenetratorDataWorldDickLength[curveIndex];
	data.worldDistance = _PenetratorDataWorldDistance[curveIndex];
	data.girthScaleFactor = _PenetratorDataGirthScaleFactor[curveIndex];
	data.angle = _PenetratorDataAngle[curveIndex];
	data.initialRight = _PenetratorDataInitialRight[curveIndex];
	data.initialUp = _PenetratorDataInitialUp[curveIndex];
	data.holeSubCurveCount = _PenetratorDataHoleSubCurveCount[curveIndex];
	return data;
}

// _CatmullSplines[curveIndex].binormalLUT, as a vec3 per sample.
vec3 GetBinormalFromT(int curveIndex, float t) {
	int count = BINORMAL_COUNT;
	int index = int(floor(t * float(count - 1)));
	float offseted = t - float(index) / float(count - 1);
	float lerpT = offseted * float(count - 1);
	vec3 a = _CatmullSplinesBinormalLUT[curveIndex * BINORMAL_COUNT + index];
	// At t == 1.0 index+1 is out of this curve's LUT block (reads the next
	// curve's first entry / OOB on the last curve) — kept faithful to the cginc;
	// keep holeT below 1.0 on the runtime side.
	vec3 b = _CatmullSplinesBinormalLUT[curveIndex * BINORMAL_COUNT + index + 1];
	return mix(a, b, lerpT);
}
float GetCurveSegment(int curveIndex, float t, out int curveSegmentIndex) {
	curveSegmentIndex = clamp(int(floor(t * float(_CatmullSplinesPointCount[curveIndex] - 1))), 0, _CatmullSplinesPointCount[curveIndex] - 1);
	float offset = t - float(curveSegmentIndex) / float(_CatmullSplinesPointCount[curveIndex] - 1);
	return offset * float(_CatmullSplinesPointCount[curveIndex] - 1);
}

float GetTFromSubT(int curveIndex, int start, int end, float subT) {
	int subSplineCount = _CatmullSplinesPointCount[curveIndex] - 1;
	int subSection = end - start;
	float multi = float(subSection) / float(subSplineCount);
	float startT = float(start) / float(subSplineCount);
	return subT * multi + startT;
}
float TimeToDistance(int curveIndex, float t) {
	t = clamp(t, 0.0, 1.0);
	int index = clamp(int(floor(t * float(DISTANCE_COUNT - 1))), 0, DISTANCE_COUNT - 2);
	float offseted = t - float(index) / float(DISTANCE_COUNT);
	float lerpT = offseted * float(DISTANCE_COUNT - 1);
	return mix(_CatmullSplinesDistanceLUT[curveIndex * DISTANCE_COUNT + index], _CatmullSplinesDistanceLUT[curveIndex * DISTANCE_COUNT + index + 1], lerpT);
}
float DistanceToTime(int curveIndex, float distance) {
	if (distance > 0.0 && distance < _CatmullSplinesArcLength[curveIndex]) {
		for (int i = 0; i < DISTANCE_COUNT - 1; i++) {
			if (distance > _CatmullSplinesDistanceLUT[curveIndex * DISTANCE_COUNT + i] && distance < _CatmullSplinesDistanceLUT[curveIndex * DISTANCE_COUNT + i + 1]) {
				// Remap
				float from1 = _CatmullSplinesDistanceLUT[curveIndex * DISTANCE_COUNT + i];
				float to1 = _CatmullSplinesDistanceLUT[curveIndex * DISTANCE_COUNT + i + 1];
				float from2 = float(i) / float(DISTANCE_COUNT);
				float to2 = float(i + 1) / float(DISTANCE_COUNT);
				return (distance - from1) / (to1 - from1) * (to2 - from2) + from2;
			}
		}
	}
	return distance / _CatmullSplinesArcLength[curveIndex];
}
float GetVectorAngle(vec3 a, vec3 b) {
	return acos(dot(a, b));
}
vec3 RotateAroundAxisPenetration(vec3 original, vec3 axis, float angle) {
	float C = cos(angle);
	float S = sin(angle);
	float t = 1.0 - C;
	float m00 = t * axis.x * axis.x + C;
	float m01 = t * axis.x * axis.y - S * axis.z;
	float m02 = t * axis.x * axis.z + S * axis.y;
	float m10 = t * axis.x * axis.y + S * axis.z;
	float m11 = t * axis.y * axis.y + C;
	float m12 = t * axis.y * axis.z - S * axis.x;
	float m20 = t * axis.x * axis.z - S * axis.y;
	float m21 = t * axis.y * axis.z + S * axis.x;
	float m22 = t * axis.z * axis.z + C;
	// Unity builds this row-major; Godot columns are the transposed rows so
	// that finalMatrix * original == Unity mul(finalMatrix, original).
	mat3 finalMatrix = mat3(vec3(m00, m10, m20), vec3(m01, m11, m21), vec3(m02, m12, m22));
	return finalMatrix * original;
}
// Unity weightArray[index..index+15] held one 4x4 Catmull-Rom basis matrix per
// segment, row-major. Here each matrix row lives in one vec4 at
// curveIndex*SUB_SPLINE_COUNT*4 + curveSegmentIndex*4 + row.
vec3 SampleCurveSegmentPosition(int curveIndex, int curveSegmentIndex, float t) {
	int index = curveIndex * SUB_SPLINE_COUNT * 4 + curveSegmentIndex * 4;
	vec4 row0 = _CatmullSplinesWeights[index];
	vec4 row1 = _CatmullSplinesWeights[index + 1];
	vec4 row2 = _CatmullSplinesWeights[index + 2];
	vec4 row3 = _CatmullSplinesWeights[index + 3];
	// Unity's row-major weight matrix rebuilt column-wise so that
	// mat * v == Unity mul(mat, v).
	mat4 mat = mat4(vec4(row0.x, row1.x, row2.x, row3.x), vec4(row0.y, row1.y, row2.y, row3.y), vec4(row0.z, row1.z, row2.z, row3.z), vec4(row0.w, row1.w, row2.w, row3.w));
	return (mat * vec4(1.0, t, t * t, t * t * t)).xyz;
}
vec3 SampleCurveSegmentVelocity(int curveIndex, int curveSegmentIndex, float t) {
	int index = curveIndex * SUB_SPLINE_COUNT * 4 + curveSegmentIndex * 4;
	vec4 row0 = _CatmullSplinesWeights[index];
	vec4 row1 = _CatmullSplinesWeights[index + 1];
	vec4 row2 = _CatmullSplinesWeights[index + 2];
	vec4 row3 = _CatmullSplinesWeights[index + 3];
	mat4 mat = mat4(vec4(row0.x, row1.x, row2.x, row3.x), vec4(row0.y, row1.y, row2.y, row3.y), vec4(row0.z, row1.z, row2.z, row3.z), vec4(row0.w, row1.w, row2.w, row3.w));
	return (mat * vec4(0.0, 1.0, 2.0 * t, 3.0 * t * t)).xyz;
}
void ToCatmullRomSpace_float(vec3 worldDickRootPos, vec3 worldPosition, vec3 worldDickForward, vec3 worldDickUp, vec3 worldDickRight, vec3 worldNormal, vec4 worldTangent, out vec3 worldPositionOUT, out vec3 worldNormalOUT, out vec4 worldTangentOUT) {
	// We want to work in world space, as everything we're working with is there.

	// Dot product gives us how far along an axis a position is. This is the dick length distance from the dick root to the particular position.
	float preDist = dot(worldDickForward, (worldPosition - worldDickRootPos));
	float dist = max(preDist, 0.0);

	// Convert the distance into an overall t sample value
	float t = DistanceToTime(0, dist);
	float isPenetrator = clamp(sign(preDist), 0.0, 1.0);
	// Since our t sample value is based on a piece-wise curve, we need to figure out which curve weights we're meant to sample.
	int curveSegmentIndex = 0;
	float subT = GetCurveSegment(0, t, curveSegmentIndex);

	vec3 catPosition = SampleCurveSegmentPosition(0, curveSegmentIndex, subT);
	vec3 catTangent = SampleCurveSegmentVelocity(0, curveSegmentIndex, subT);
	vec3 catForward = normalize(catTangent);
	// We sample the Binormal from a lookup-table, to prevent flipping and twisting.
	// https://en.wikipedia.org/wiki/Frenet%E2%80%93Serret_formulas
	// https://janakiev.com/blog/framing-parametric-curves/
	vec3 catRight = GetBinormalFromT(0, t);
	// We can just figure out our normal with a cross product.
	vec3 catUp = normalize(cross(catForward, catRight));

	vec3 initialRight = GetBinormalFromT(0, 0.0);
	vec3 initialForward = normalize(SampleCurveSegmentVelocity(0, 0, 0.0));
	vec3 initialUp = normalize(cross(initialForward, initialRight));

	// Change of basis https://math.stackexchange.com/questions/3540973/change-of-coordinates-and-change-of-basis-matrices
	// It also shows up here: https://docs.unity3d.com/ScriptReference/Vector3.OrthoNormalize.html
	// Goes from dick space into catmull rom space.
	// (The cginc wrote this row-wise then transposed; columns built directly in
	// Godot already give the post-transpose matrix, so no transpose() is used.)
	mat3 dickToCatmullBasisTransform = mat3(catRight, catUp, catForward);

	// Goes from XYZ world space, into dX,dY,dZ space (where dX,dY,dZ are dick orientations.)
	// (cginc element writes translated to Godot's [column][row] indexing.)
	mat3 worldToDickBasisTransform = mat3(vec3(0.0), vec3(0.0), vec3(0.0));
	worldToDickBasisTransform[0][0] = worldDickRight.x;
	worldToDickBasisTransform[1][0] = worldDickRight.y;
	worldToDickBasisTransform[2][0] = worldDickRight.z;
	worldToDickBasisTransform[0][1] = worldDickUp.x;
	worldToDickBasisTransform[1][1] = worldDickUp.y;
	worldToDickBasisTransform[2][1] = worldDickUp.z;
	worldToDickBasisTransform[0][2] = worldDickForward.x;
	worldToDickBasisTransform[1][2] = worldDickForward.y;
	worldToDickBasisTransform[2][2] = worldDickForward.z;

	// Get the rotation around dickforward that we need to do.
	vec2 worldDickUpFlat = vec2(dot(worldDickUp, initialRight), dot(worldDickUp, initialUp));
	float angle = atan(worldDickUpFlat.y, worldDickUpFlat.x) - 1.57079632679;

	// Frame refers to the particular slice of the model we're working on, normals don't really have anything special about them in the frame.
	vec3 worldFrameNormal = worldNormal;
	vec3 localFrameNormal = (worldToDickBasisTransform * worldFrameNormal).xyz;
	vec3 worldFrameNormalRotated = dickToCatmullBasisTransform * localFrameNormal;
	worldFrameNormalRotated = RotateAroundAxisPenetration(worldFrameNormalRotated, catForward, angle);
	worldNormalOUT = mix(worldNormal, normalize(worldFrameNormalRotated), isPenetrator);

	vec3 worldFrameTangent = worldTangent.xyz;
	vec3 localFrameTangent = (worldToDickBasisTransform * worldFrameTangent).xyz;
	vec3 worldFrameTangentRotated = (dickToCatmullBasisTransform * localFrameTangent).xyz;
	worldFrameTangentRotated = RotateAroundAxisPenetration(worldFrameTangentRotated, catForward, angle);
	worldTangentOUT = mix(worldTangent, vec4(normalize(worldFrameTangentRotated), worldTangent.w), isPenetrator);

	// Frame refers to the particular slice of the model we're working on, 0,0,0 being the core of the cylinder.
	vec3 worldFrame = (worldPosition - (worldDickRootPos + worldDickForward * dist));
	// Rotate into dick space, using the basis transform
	vec3 localFrame = (worldToDickBasisTransform * worldFrame).xyz;
	// Then we basis transform it again into catmull rom-space, with another basis transform.
	vec3 worldFrameRotated = dickToCatmullBasisTransform * localFrame;
	// Finally rotate it to face our original updir
	worldFrameRotated = RotateAroundAxisPenetration(worldFrameRotated, catForward, angle);

	// It will still be centered around 0,0,0, so we simply add the curve sample position we made earlier.
	vec3 catmullSpacePosition = catPosition + worldFrameRotated;

	// Bring it back into object space, now that we're done working on it.
	worldPositionOUT = mix(worldPosition, catmullSpacePosition, isPenetrator);
}

void GetDeformationFromPenetrator(inout vec3 worldPosition, float holeT, float compressibleDistance, sampler2D girthMap, PenetratorData data, int curveIndex, float smoothness) {
	// Just skip everything if blend is 0, we might not even have curves to sample.
	if (data.blend == 0.0) {
		return;
	}
	// Since our t sample value is based on a piece-wise curve, we need to figure out which curve weights we're meant to sample.
	int curveSegmentIndex = 0;
	// TODO: This could possibly be a bug! though it seems to work fine at all scales
	// Trigger earlier than baked, only slightly. Otherwise things trigger "perceptively" too late. (in reality they're perfect, but it just doesn't look right).
	float anticipation = 0.012;
	float subT = GetCurveSegment(curveIndex, holeT - anticipation, curveSegmentIndex);

	vec3 catPosition = SampleCurveSegmentPosition(curveIndex, curveSegmentIndex, subT);

	vec3 diff = worldPosition - catPosition;
	vec3 diffNorm = normalize(diff);
	// Get the rotation around the curve that we need to sample.
	vec2 holeFlat = vec2(dot(diffNorm, data.initialRight), dot(diffNorm, data.initialUp));
	float holeAngle = atan(holeFlat.y, holeFlat.x) + 3.14159265359;

	float diffDistance = length(diff);

	float dist = TimeToDistance(curveIndex, holeT) + data.worldDistance;
	vec2 girthSampleUV = vec2(dist / data.worldDickLength, (-holeAngle + data.angle) / 6.28318530718);

	// Unity tex2Dlod's 4th component is the mip level: distance*smoothness^2
	// blurs the girth map with depth (requires the mipmapped girth texture).
	float girthSample = textureLod(girthMap, fract(girthSampleUV), diffDistance * smoothness * smoothness).r * data.girthScaleFactor;

	if (girthSampleUV.x >= 1.0 || girthSampleUV.x <= 0.0) {
		girthSample = 0.0;
	}

	float compressionFactor = clamp((diffDistance - girthSample) / compressibleDistance, 0.0, 1.0);

	worldPosition += diffNorm * (girthSample) * (1.0 - compressionFactor);
}

void GetDetailFromPenetrator(inout vec3 worldPosition, float holeT, float compressibleDistance, sampler2D girthMap, PenetratorData data, int curveIndex, float smoothness) {
	// Just skip everything if blend is 0, we might not even have curves to sample.
	if (data.blend == 0.0) {
		return;
	}
	// Since our t sample value is based on a piece-wise curve, we need to figure out which curve weights we're meant to sample.
	int curveSegmentIndex = 0;
	// TODO: This could possibly be a bug! though it seems to work fine at all scales
	// Trigger earlier than baked, only slightly. Otherwise things trigger "perceptively" too late. (in reality they're perfect, but it just doesn't look right).
	float anticipation = 0.012;
	float subT = GetCurveSegment(curveIndex, holeT - anticipation, curveSegmentIndex);

	vec3 catPosition = SampleCurveSegmentPosition(curveIndex, curveSegmentIndex, subT);

	vec3 diff = worldPosition - catPosition;
	vec3 diffNorm = normalize(diff);
	// Get the rotation around the curve that we need to sample.
	vec2 holeFlat = vec2(dot(diffNorm, data.initialRight), dot(diffNorm, data.initialUp));
	float holeAngle = atan(holeFlat.y, holeFlat.x) + 3.14159265359;

	float diffDistance = length(diff);
	float dist = TimeToDistance(curveIndex, holeT) + data.worldDistance;
	vec2 girthSampleUV = vec2(dist / data.worldDickLength, (-holeAngle + data.angle) / 6.28318530718);

	float girthSample = (textureLod(girthMap, fract(girthSampleUV), diffDistance * smoothness * smoothness).r - 0.5) * data.girthScaleFactor;

	if (girthSampleUV.x >= 1.0 || girthSampleUV.x <= 0.0) {
		girthSample = 0.0;
	}
	worldPosition += diffNorm * (girthSample);
}

void GetDeformationFromPenetrators_float(vec3 worldPosition, vec4 uv2, float compressibleDistance, float smoothness, out vec3 deformedPosition) {
	// Unity keyword _PENETRATION_DEFORMATION_DETAIL_ON was toggled on the
	// material by ProceduralDeformation.cs; in Godot the consumer defines it
	// before including this file.
	#if !defined(_PENETRATION_DEFORMATION_DETAIL_ON)
	GetDeformationFromPenetrator(worldPosition, uv2.x, compressibleDistance, _DickGirthMapX, GetPenetratorData(0), 0, smoothness);
	GetDeformationFromPenetrator(worldPosition, uv2.y, compressibleDistance, _DickGirthMapY, GetPenetratorData(1), 1, smoothness);
	GetDeformationFromPenetrator(worldPosition, uv2.z, compressibleDistance, _DickGirthMapZ, GetPenetratorData(2), 2, smoothness);
	GetDeformationFromPenetrator(worldPosition, uv2.w, compressibleDistance, _DickGirthMapW, GetPenetratorData(3), 3, smoothness);
	#else
	GetDetailFromPenetrator(worldPosition, uv2.x, compressibleDistance, _DickGirthMapX, GetPenetratorData(0), 0, smoothness);
	GetDetailFromPenetrator(worldPosition, uv2.y, compressibleDistance, _DickGirthMapY, GetPenetratorData(1), 1, smoothness);
	GetDetailFromPenetrator(worldPosition, uv2.z, compressibleDistance, _DickGirthMapZ, GetPenetratorData(2), 2, smoothness);
	GetDetailFromPenetrator(worldPosition, uv2.w, compressibleDistance, _DickGirthMapW, GetPenetratorData(3), 3, smoothness);
	#endif
	deformedPosition = worldPosition;
}
