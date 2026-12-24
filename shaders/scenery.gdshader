shader_type spatial;
render_mode cull_disabled;
uniform vec3 ball;
uniform bool cutaway;
void fragment() {
	// Keep the sight line clear when the chase camera swings outside a rail.
	if (cutaway) {
		vec3 ray = ball - CAMERA_POSITION_WORLD;
		vec3 point = (INV_VIEW_MATRIX * vec4(VERTEX, 1.)).xyz - CAMERA_POSITION_WORLD;
		float t = dot(point,ray)/dot(ray,ray);
		if(t < .96 && length(point-t*ray) < 1.7*(1.-t)+.32) discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.;
}
