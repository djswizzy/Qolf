shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color;
uniform float clock;
uniform float pulse;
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
	intensity += 1.-smoothstep(0.,.021,min(p.y,1.-p.y));
	intensity += 1.-smoothstep(0.,.009,edge);
	ALBEDO = mix(tint.rgb, vec3(1.), intensity*.8 + pulse*.45);
	ALPHA = opacity * clamp(.49 + stripe*.22 + intensity*.83 + .36*pow(p.y,3.)+.32*pulse,0.,1.);
}
