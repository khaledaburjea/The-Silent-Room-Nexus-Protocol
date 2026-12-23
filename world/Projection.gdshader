shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,blend_add;
uniform sampler2D portrait:source_color,filter_linear_mipmap;
uniform float clock;
uniform float brightness;
uniform bool tank;
uniform bool archive=false;
void fragment(){
	vec2 uv=UV;
	if(archive){
		float stripe=1.-smoothstep(.005,.036,abs(uv.y-fract(clock*.128)));
		float line=floor(uv.y*60.);
		float discontinuity=step(.872,fract(sin(line*31.7)*3241.3));
		float drift=.044*sin(line*.38+clock*.79)*discontinuity;
		vec2 image=vec2((uv.x-.422+drift-.064*stripe)*1.72,uv.y*.82);
		float crop=step(0.,image.x)*step(image.x,1.);
		vec3 c=texture(portrait,image).rgb*crop;
		c*=.81+.13*sin(uv.y*421.);
		ALBEDO=vec3(.053,.099,.22)+vec3(.75,.85,1.)*c+vec3(.22,.27,.4)*stripe;
		ALPHA=brightness;
	}else if(tank){
		float edge=pow(1.-sin(uv.x*3.14159),5.);
		float streak=pow(.5+.5*sin(uv.x*31.2+1.2),16.);
		vec2 fx=vec2(uv.x*31.,uv.y*8.+clock*.16);
		float bubble=1.-smoothstep(.012,.036,length((fract(fx)-.5)*vec2(.5,1.57)));
		bubble*=step(.84,fract(sin(dot(floor(fx),vec2(88.4,121.9)))*301.9));
		ALBEDO=vec3(.12,.74,.95);
		ALPHA=(.062+.34*edge+.083*streak+bubble*.5)*brightness;
	}else{
		uv.y+=sin(clock*2.2)*.009;
		uv.x+=sin(clock*3.+uv.y*141.)*.002;
		float scan=1.-smoothstep(0.,.05,abs(uv.y-fract(clock*.38)));
		vec3 face=texture(portrait,uv).rgb;
		face*=.92+.08*sin(uv.y*650.+clock*5.);
		ALBEDO=face+vec3(.09,.24,.25)*scan;
		ALPHA=brightness*.96;
	}
}
