shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 ball;
uniform float clock;
uniform bool cutaway;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D varnish : repeat_enable, filter_linear_mipmap;
varying vec3 world;
void vertex(){
	if (UV.x > 4.5 && UV.x < 5.5) {
		float phase = clock*4.8 - UV.y*3.7 + VERTEX.x*2.6;
		VERTEX.z += UV.y * (.14*sin(phase)+.05*sin(phase*2.));
		VERTEX.x += UV.y*(.105+.055*sin(phase*.64));
		VERTEX.y += UV.y*(.032+.023*cos(phase));
		NORMAL = normalize(vec3(.05*cos(phase),.27*cos(phase),1.));
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}
void fragment() {
	if (cutaway) {
		vec3 ray = ball - CAMERA_POSITION_WORLD;
		vec3 point = world - CAMERA_POSITION_WORLD;
		float t = dot(point,ray)/dot(ray,ray);
		if(t < .96 && length(point-t*ray) < 1.7*(1.-t)+.32) discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = .92;
	if (UV.x > 5.5) {
		vec2 uv = vec2(world.x+.8*world.z, world.y)*.55;
		float t = texture(varnish,uv).r;
		ALBEDO *= .91+.26*t;
	} else if (UV.x > 4.5) {
		ROUGHNESS = .82;
		EMISSION = COLOR.rgb*.13;
	} else if (UV.x > 3.5) {
		ROUGHNESS = .21;
		METALLIC = .32;
	} else if (UV.x > 2.5) {
		float tread = sin(world.y*245.);
		ALBEDO *= .78+.12*tread;
		ROUGHNESS = .65+.08*tread;
	} else if (UV.x > 1.5) {
		float brush = sin(world.y*450.+world.z*2.4);
		METALLIC = .82;
		ROUGHNESS = .225+.055*brush;
	} else if (UV.x > .5) {
		vec3 normal = mat3(INV_VIEW_MATRIX)*NORMAL;
		vec2 st = vec2(abs(normal.x)>.54 ? world.z : world.x,world.y)*vec2(.47,1.9);
		vec2 n = texture(grain,st).xy-.5;
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(n.x,n.y,n.x)*.55);
		ALBEDO = texture(wood,st).rgb*vec3(1.13,.94,.76);
		ROUGHNESS = .2+.36*texture(varnish,st).r;
		SPECULAR = .65;
	}
}
