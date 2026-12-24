shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
void vertex(){POSITION = vec4(VERTEX.xy, CLIP_SPACE_FAR, 1.0);}

uniform int theme_id;
uniform float aspect = 1.6;
uniform vec2 sun = vec2(0.775, 0.23);
uniform float parallax = 0.0;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}
float ridge(float x) {
	float a = floor(x);
	return mix(hash(vec2(a,12.0)), hash(vec2(a+1.0,12.0)), fract(x));
}
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 p = (uv - sun - vec2(0.,theme_id == 3 ? -.052 : 0.)) * vec2(aspect,1.);
	float r = length(p);
	vec3 blue = vec3(0.055,0.125,0.239);
	vec3 peach = vec3(1.0,0.54,0.39);
	vec3 c = mix(blue, vec3(.35,.42,.61), smoothstep(-.04,.25,uv.y));
	c = mix(c, peach, smoothstep(.17,.44,uv.y));
	vec3 mist = vec3(.59,.405,.50);
	vec3 foreground = vec3(.067,.184,.28);
	if (theme_id == 1) {
		mist = vec3(.28,.60,.69);
		c = mix(vec3(.025,.045,.17),mist,smoothstep(0.,.44,uv.y));
		for (int i=0;i<3;i++){
			float x = (uv.x + parallax)*7. + float(i)*.74;
			float h = uv.y - .17 - .046*sin(x) - .035*sin(1.66*x);
			float ray = .52+.055*sin(x*37.)+.038*sin(x*59.)+.14*cos(4.*x);
			c += mix(vec3(.03,.48,.32),vec3(.17,.08,.38),float(i)*.5)
				* ray * exp(-abs(h)*(h<0.?13.:65.));
		}
		c += vec3(.19,.33,.41)*exp(-r*11.);
		c = mix(c,vec3(.91,.99,1.),1.-smoothstep(.048,.049,r));
	} else if (theme_id == 2) {
		mist = vec3(.58,.37,.68);
		foreground = vec3(.12,.09,.25);
		c = mix(vec3(.058,.022,.17),vec3(.87,.46,.67),smoothstep(-.05,.46,uv.y));
		c += vec3(.31,.17,.32)*exp(-r*5.);
		vec2 q = mat2(vec2(.94,.342),vec2(-.342,.94))*p;
		float orbit = length(q*vec2(1.,5.8));
		vec3 planet = mix(vec3(.25,.11,.43),vec3(1.,.77,.75),smoothstep(-.097,.081,-q.y+q.x*.55));
		planet += .026*cos(q.y*300.) + .12*pow(min(1.,r/.105),8.);
		c = mix(c,planet,1.-smoothstep(.104,.105,r));
		if (q.y>0. || r>.105) {
			float bands = smoothstep(.132,.135,orbit)*(1.-smoothstep(.202,.204,orbit));
			c = mix(c,vec3(1.,.83,.94),bands*(.59+.18*cos(orbit*270.)));
		}
	} else if (theme_id == 3) {
		mist = vec3(.8,.44,.34);
		foreground = vec3(.24,.11,.19);
		c = mix(vec3(.22,.056,.18),vec3(1.,.55,.24),smoothstep(-.08,.36,uv.y));
		c += vec3(.97,.68,.30)*exp(-abs(r-.081)*19.);
		c = mix(c,vec3(.21,.059,.16),1.-smoothstep(.078,.079,r));
		c += vec3(1.,.91,.57)*(1.-smoothstep(.003,.006,abs(r-.082)));
	} else {
		c += vec3(.55,.22,.08)*exp(-r*4.7);
		c += vec3(.25,.23,.09)*exp(-r*11.);
		c = mix(c, vec3(1.,.96,.79), 1.-smoothstep(.083,.084,r));
		for(int i=1;i<4;i++) {
			float rr = .084 + float(i*i)*.022;
			c += vec3(.105,.08,.054)*(1.-smoothstep(0.,.0012,abs(r-rr)));
		}
	}
	vec2 grid = uv*vec2(aspect,1.)*62.;
	float star = hash(floor(grid));
	c += smoothstep(.105,.11,r)*vec3(.9,.93,1.)*smoothstep(.925,1.,star)*(1.-smoothstep(0.,.09,length(fract(grid)-.5)))*(1.-smoothstep(.07,.28,uv.y));
	// Narrow ribbons of luminous mist cross the sunset.
	for (int i=0;i<16;i++){
		float id = float(i);
		vec2 q = uv - vec2(hash(vec2(id,8.)),.15+.25*hash(vec2(id,13.)));
		float cloud = length(q*vec2(7.+id,230.-id*5.));
		c = mix(c,vec3(1.,.82,.71),(theme_id==0?.30:.08)*(1.-smoothstep(.3,1.,cloud)));
	}
	for(int i=0;i<5;i++) {
		float id = float(i);
		float x = uv.x*aspect + parallax*(id+1.) + 17.*id;
		float line = .44 + .085*id - (.145*ridge(x*5.) + .057*ridge(x*12.) + .022*ridge(x*38.) + .007*ridge(x*145.));
		vec3 layer = mix(mist, foreground,id*.25);
		layer += vec3(.26,.13,.06)*exp(-abs(p.x)*3.)*(1.-id*.24);
		layer += vec3(.12,.115,.10)*smoothstep(line,line+.17,uv.y);
		c = mix(c,layer,smoothstep(line-.001,line+.001,uv.y));
	}
	c = mix(c,vec3(.029,.091,.151), smoothstep(.65,1.1,uv.y));
	ALBEDO=c;
}
