shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color;
uniform float clock;
uniform float pulse;
uniform int symbol = 0;
uniform int axis = 0;
uniform int copies = 5;

float line(vec2 p, vec2 a, vec2 b){
	vec2 v=b-a;
	float t=clamp(dot(p-a,v)/dot(v,v),0.,1.);
	return 1.-smoothstep(.038,.065,length(p-a-t*v));
}

uniform float opacity = 1.0;
void fragment() {
	vec2 p = UV;
	float x = p.x*6.2831853;
	float edge = min(p.x,1.-p.x);
	float envelope = sin(p.x*3.14159);
	float wave = .5 + .36*envelope*sin(x*3.-clock*2.);
	float echo = .5 + .29*envelope*sin(x*3.-clock*2.-1.2);
	float stripe = smoothstep(.45,.50,abs(fract(p.x*45.)-.5));
	float intensity = max(1.-smoothstep(.0,.033,abs(wave-p.y)), .56*(1.-smoothstep(.0,.025,abs(echo-p.y))));
	if(symbol>0){
		vec2 q=vec2((fract(p.x*float(copies))-.5)*1.38,p.y-.5);
		if(symbol==1){
			if(!FRONT_FACING) q.x=-q.x;
			float a=float(axis)*1.5707963;
			q=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*q;
			intensity=line(q,vec2(0.,-.27),vec2(0.,.27));
			intensity+=line(vec2(abs(q.x),q.y),vec2(0.,-.27),vec2(.19,-.07));
		} else if(symbol==2){
			float branches=abs(q.y)-.25*abs(sin(q.x*4.56));
			intensity=1.-smoothstep(.025,.055,abs(branches));
		} else {
			intensity=line(q,vec2(-.23,0.),vec2(.23,0.));
			if(symbol==3) intensity+=line(q,vec2(0.,-.23),vec2(0.,.23));
		}
		intensity=clamp(intensity,0.,1.);
	}
	intensity += 1.-smoothstep(0.,.021,min(p.y,1.-p.y));
	intensity += 1.-smoothstep(0.,.009,edge);
	ALBEDO = mix(tint.rgb, vec3(1.), intensity*.8 + pulse*.45);
	ALPHA = opacity * clamp(.49 + stripe*.22 + intensity*.83 + .36*pow(p.y,3.)+.32*pulse,0.,1.);
}
