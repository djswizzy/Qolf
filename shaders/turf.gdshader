shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grass : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tuft : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment(){
	// Cross two scales to break up repetition on the long fairways.
	vec2 st = world.xz*.41;
	vec2 detail = mat2(vec2(.8,.6),vec2(-.6,.8))*st*.41;
	vec3 blade = texture(grass,st).rgb;
	vec3 mottling = texture(grass,detail).rgb;
	vec2 bump = texture(tuft,st).rg*2.-1.;
	float edge = min(UV.x,1.-UV.x);
	float shade = UV.y>.5 ? 1.-.46*exp(-edge*17.) : .93;
	float grain = clamp(.29+1.47*blade.g+.39*mottling.g,.41,1.48);
	vec3 tint = mix(COLOR.rgb,vec3(.25,.39,.15),.18);
	ALBEDO = shade * grain * tint * vec3(.96,.89,.82);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(bump.x,0.,-bump.y)*.49);
	ROUGHNESS = .65 + .31*texture(finish,st).r;
	SPECULAR = .21;
}
