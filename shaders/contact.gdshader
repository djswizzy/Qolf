shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	float d = length(UV - .5)*2.;
	ALBEDO = vec3(.015,.062,.13);
	ALPHA = .68*(1.-smoothstep(.23,1.,d));
}
