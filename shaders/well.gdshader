shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float clock;
void fragment(){
	vec2 xy=UV*2.-1.;
	float r=length(xy);
	float a=atan(xy.y,xy.x);
	float f=1.-smoothstep(.95,1.,r);
	float shells=pow(.5+.5*cos(43.*r+clock*2.),12.);
	float spiral=pow(max(0.,cos(4.*a-16.*r-clock*1.8)),10.);
	float orbit=pow(max(0.,cos(a*3.-clock*1.6)),20.);
	vec3 col=mix(vec3(.045,.028,.19),vec3(.30,.24,.8),r);
	col+=vec3(.43,.36,.83)*shells*(.28+orbit);
	col+=vec3(.18,.34,.63)*spiral*smoothstep(.1,.75,r);
	col+=vec3(.65,.78,1.)*(1.-smoothstep(0.,.025,abs(r-.947)));
	col+=vec3(.79,.55,1.)*exp(-r*21.);
	ALBEDO=col;
	ALPHA=f*(.94-.18*r);
}
