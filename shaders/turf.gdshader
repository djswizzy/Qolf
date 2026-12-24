shader_type spatial;
render_mode cull_disabled;
varying vec3 world;

void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

float grain(vec2 p){
	vec3 v = fract(vec3(p.xyx) * .1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment(){
	float shade = 1.;
	if (UV.y > .5) {
		float edge = min(UV.x,1.-UV.x);
		shade -= .29*exp(-edge*20.);
		vec2 fiber = world.xz*vec2(29.,53.);
		float fade = 1.-smoothstep(.36,1.8,length(fwidth(fiber)));
		shade += (grain(floor(fiber))-.5)*.062*fade;
		shade += .012*sin(world.x*6. + sin(world.z*.75));
	}
	ALBEDO = COLOR.rgb * shade;
	ROUGHNESS = 1.;
}
