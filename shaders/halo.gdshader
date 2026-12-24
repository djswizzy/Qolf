shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform bool ball = false;
uniform vec4 hue : source_color;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float d = length(UV-.5)*2.;
	ALBEDO = hue.rgb;
	ALPHA = pow(max(0.,1.-d), 3.)*hue.a;
	if(ball) ALPHA *= 1.-smoothstep(.50,.63,UV.y);
}
