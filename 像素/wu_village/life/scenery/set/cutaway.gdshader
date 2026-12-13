shader_type spatial;
render_mode specular_disabled;

// Keep the silhouette and its full cast shadow while looking through an
// overhanging branch. No per-frame copy of the camera or player transform.
uniform float reach = 3.6;
uniform float surface_roughness = .91;
varying float altitude;
varying float camera_pass;

void vertex() {
	altitude = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	camera_pass = float(distance(INV_VIEW_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz) < 0.01);
}

void fragment() {
	if (camera_pass > 0.5 && altitude > 1.12) {
		bool overview = PROJECTION_MATRIX[3][3] > 0.5;
		if (overview && length(round(VERTEX.xy * 4.0) * 0.25) < 3.3) {
			discard;
		}
		if (!overview && length(round(VERTEX * 5.0) * 0.2) < reach && INV_VIEW_MATRIX[3].y > 1.58) {
			discard;
		}
	}
	// Same sRGB gain as life/people/import_paint.gd on Compatibility.
	ALBEDO = COLOR.rgb * vec3(0.88235, 0.87059, 0.85490);
	ROUGHNESS = surface_roughness;
}
