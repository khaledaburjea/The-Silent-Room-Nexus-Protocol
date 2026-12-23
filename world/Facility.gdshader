shader_type spatial;
render_mode unshaded,cull_disabled;
uniform int sector=1;
uniform float progress=0.;
uniform vec3 ruling: source_color=vec3(.15,1.,.81);
uniform float time=0.;
uniform float blackout=0.;
uniform sampler2D skyline : source_color,filter_linear_mipmap;
varying vec3 p;
varying vec3 n;
varying vec4 coat;
varying vec3 eye;

void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	coat=COLOR;
	eye=CAMERA_POSITION_WORLD;
}

float lamp(vec3 center,vec3 scale){
	vec3 v=center-p;
	float facing=.18+.92*max(0.,dot(n,normalize(v)));
	vec3 d=v/scale;
	return facing/(1.+dot(d,d));
}
float band(float x,float c,float d){
	return 1.-smoothstep(0.,d,abs(x-c));
}

void fragment(){
	vec3 v=normalize(eye-p);
	vec3 ice=vec3(.14,.9,1.);
	vec3 amber=vec3(1.,.46,.075);
	vec3 red=vec3(1.,.07,.12);
	vec3 mint=vec3(.15,1.,.81);
	vec3 accent=sector==1?ice:(sector==2?amber:red);
	vec3 live=mix(sector==1?vec3(.57,.17,1.):red,sector==3?ruling:mint,progress);
	vec3 c=coat.rgb;
	if(coat.a<.09){
		c=live;
	}else if(coat.a<.15){
		c=live*(.28+.72*smoothstep(.72,.94,fract((p.x+p.z*.87+p.y)*.282-time*.45)));
	}else if(coat.a>.33){
		float rim=pow(1.-abs(dot(v,n)),2.8);
		vec3 l=vec3(.135,.16,.29)+n.y*.093;
		l+=ice*lamp(vec3(-5.25,2.1,-1.25),vec3(2.,2.,2.35));
		l+=vec3(.7,.38,1.)*lamp(vec3(5.21,2.4,-1.31),vec3(1.7,1.67,2.5));
		l+=amber*lamp(vec3(.0,2.04,5.),vec3(3.,2.,2.8));
		l+=live*lamp(vec3(0.,1.84,-3.94),vec3(1.29,1.26,1.25));
		if(sector==1){
			l+=vec3(.75,1.27,1.29)*lamp(vec3(0.,4.25,-.5),vec3(5.3,1.96,3.3));
			l+=1.32*ice*lamp(vec3(0.,2.,-5.36),vec3(5.,2.4,1.75));
			l+=vec3(1.,.14,.45)*lamp(vec3(4.7,2.2,3.15),vec3(2.,2.1,2.5));
		}else if(sector==2){
			l+=vec3(.63,.55,1.2)*lamp(vec3(0.,3.5,-5.5),vec3(7.,4.,3.9));
			l+=vec3(1.,.6,.22)*lamp(vec3(0.,4.,1.46),vec3(4.,2.,3.8));
			l+=vec3(.78,.68,.82)*smoothstep(6.,8.,-p.z);
		}else{
			l+=live*lamp(vec3(0.,2.,-7.95),vec3(3.5,4.,2.75));
			l+=vec3(1.53,.32,.13)*lamp(vec3(sign(p.x)*4.,2.63,3.8),vec3(2.,3.,3.2));
			l+=vec3(1.,.55,.21)*lamp(vec3(0.,4.5,-1.),vec3(4.,2.,4.8));
			l+=vec3(.2,.15,.2)*smoothstep(7.,12.,length(p));
		}
		c=c*l+(.015+.142*rim)*l;
		if(coat.a<.65){
			// Reflection field for broad strips and main gallery lights.
			vec3 d=reflect(-v,vec3(0.,1.,0.));
			vec3 top=p+d*(4.45/max(.01,d.y));
			vec3 front=p+d*((-5.8-p.z)/min(-.01,d.z));
			float side=abs(top.x);
			float stripe=band(side,3.61,1.58)+band(side,2.77,.8);
			c+=accent*.118*stripe;
			if(d.z<-.01&& abs(front.x)<6.8&&front.y<5.9){
				float w=1.-smoothstep(3.,6.,front.y);
				if(sector==2){
					vec3 hit=p+d*((-27.-p.z)/d.z);
					c+=textureLod(skyline,vec2(hit.x,-hit.y)/vec2(82.,41.)+.5,5.).rgb*.37*w;
				}else if(sector==1){
					c+=ice*.24*band(fract(front.x/3.04+.5),.5,.46)*w;
				}else{
					c+=live*.36*band(front.x,0.,3.25)*w;
				}
			}
			vec2 cell=abs(fract(p.xz*vec2(.66667,.8772))-.5);
			float seam=max(cell.x,cell.y);
			c*=.33+.67*smoothstep(0.,.009,.50-seam);
			c+=.074*band(seam,.486,.003);
			float edge=min(5.86-abs(p.x),5.18-abs(p.z));
			c*=.44+.56*smoothstep(.0,1.8,edge);
			c*=1.-.63*band(p.x,0.,1.6)*band(p.z,-4.25,1.34);
			c*=1.-.68*band(abs(p.x),5.3,1.45)*band(p.z,-.92,2.);
			c*=.977+.023*sin(120.*p.z+sin(p.x));
		}
	}
	vec3 fog=sector==3?vec3(.074,.057,.124):vec3(.025,.086,.172);
	c=mix(c,fog,.47*smoothstep(2.,19.,length(p-eye)));
	ALBEDO=c*(1.-blackout*.77);
}
