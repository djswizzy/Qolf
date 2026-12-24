shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D dye : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 coord = UV * vec2(.75,.417);
	vec3 base = texture(dye,coord).rgb;
	vec2 fiber = texture(weave,coord).rg - .5;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(n+.66*(normalize(dFdx(VERTEX))*fiber.x+normalize(dFdy(VERTEX))*fiber.y));
	vec2 d = min(UV,1.-UV)*vec2(1.8,1.);
	float edge = min(d.x,d.y);
	float hem = 1.-smoothstep(.021,.024,edge);
	float stitch = (1.-smoothstep(.001,.003,abs(edge-.016))) * step(.35,fract((UV.x*1.8+UV.y)*60.));
	vec2 q = (UV-vec2(.51,.49))*vec2(1.8,1.);
	float ring = abs(length(q)-.206)-.043;
	float tail = max(abs(q.y-q.x)-.05,max(.063-q.x,q.x-.285));
	float aa = max(.002,fwidth(q.x));
	float logo = 1.-smoothstep(-aa,aa,min(ring,tail));
	float tape = 1.-smoothstep(.046,.049,UV.x);
	vec3 pigment = mix(vec3(.89,.095,.047),vec3(1.,.92,.72),max(logo,tape));
	pigment *= 1.-.16*hem;
	pigment += stitch*.29;
	ALBEDO = pigment*(.42+1.16*base.g+.14*fiber.y);
	ROUGHNESS = .48+.46*texture(finish,coord).r;
	SPECULAR = .23;
	RIM = .26;
	RIM_TINT = .85;
	// Soft transmission through the cloth on the unlit face.
	EMISSION = ALBEDO*(.08+.12*max(0.,-dot(NORMAL,normalize(mat3(VIEW_MATRIX)*vec3(.4,.62,-.65)))));
}
