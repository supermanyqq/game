shader_type spatial;
render_mode specular_disabled;
uniform sampler2D map_tex : filter_linear,repeat_disable;
uniform vec2 sheet_offset;
uniform vec3 grass : source_color;
uniform vec3 sand : source_color;
uniform vec3 rocks : source_color;
uniform float river;
uniform float theme;
uniform float cycle;
varying vec2 p;
float random(vec2 s) {
	vec3 v=fract(vec3(s.xyx)*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 s) {
	vec2 f=fract(s);
	vec2 i=floor(s);
	f=f*f*(3.-2.*f);
	return mix(mix(random(i),random(i+vec2(1.,0.)),f.x),mix(random(i+vec2(0.,1.)),random(i+vec2(1.,1.)),f.x),f.y);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 uv=(vec2(.5)+p/vec2(24.,15.))*.25+sheet_offset;
	vec2 d=texture(map_tex,uv).rg*1.15;
	float grain=noise(p*17.);
	float patch=noise(p*.77)*.76+noise(p*3.1)*.24;
	float h=d.x+.032*(grain-.5)+.18*(patch-.5);
	float blend=smoothstep(.582,.668,h);
	vec3 soil=sand*mix(1.025,.76,smoothstep(.24,.62,h))*vec3(1.,1.-h*.076,1.-h*.098);
	soil+=(grain-.5)*.046+(patch-.5)*.061;
	soil+=vec3(.033,.023,.023)*(1.-smoothstep(.03,.11,abs(h-.39)));
	vec3 meadow=grass*mix(.865,1.13,patch)+(grain-.5)*.033;
	float line=smoothstep(.60,.714,h)*(1.-smoothstep(.71,.91,h));
	meadow+=line*vec3(.061,.07,.022);
	meadow*=.78+.22*smoothstep(.60,.76,h);
	vec3 color=mix(soil,meadow,blend);
	float speck=random(floor(p*5.6));
	float cut=length(fract(p*5.6)-.5);
	color=mix(color,color*1.08+vec3(.05,.021,.015),step(.965,speck)*(1.-smoothstep(.11,.20,cut)));
	float wave=abs(p.x-river+.155*sin(1.48*p.y)+.098*sin(p.y*3.6));
	vec3 pool=mix(vec3(.05,.59,.71),vec3(.15,.90,.83),smoothstep(.04,.4,wave));
	if(theme==2.) pool=mix(vec3(.18,.49,.81),vec3(.42,.78,.98),wave);
	if(theme==3.) pool=mix(vec3(.07,.51,.61),vec3(.03,.88,.86),wave);
	float bank=wave+grain*.042;
	float ripple=noise(vec2(p.x*2.,p.y*9.-cycle*2.2));
	pool+=smoothstep(.78,.91,ripple)*.28;
	pool+=smoothstep(.34,.46,bank)*.18;
	color=mix(rocks*.82,color,smoothstep(.47,.57,bank));
	color=mix(pool,color,smoothstep(.414,.45,bank));
	color*=.72+.28*smoothstep(.7,1.13,d.y);
	color*=1.-.12*smoothstep(.75,1.0,max(abs(p.x)/11.25,abs(p.y)/6.5));
	ALBEDO=color;
	EMISSION=color*.29;
}
void light(){
	DIFFUSE_LIGHT+=ALBEDO*ATTENUATION*LIGHT_COLOR*.515/PI;
}
