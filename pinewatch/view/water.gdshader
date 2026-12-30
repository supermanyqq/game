shader_type spatial;
render_mode unshaded;
varying vec2 p;
uniform float cycle;
uniform vec3 deep : source_color;
uniform vec3 shore : source_color;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
void fragment(){
	vec2 q=abs(p)/vec2(11.18,6.67);
	float d=pow(pow(q.x,6.)+pow(q.y,6.),.166667);
	float rip=.011*sin(5.*p.y+3.*p.x+cycle*2.)+.006*sin(11.2*p.y-3.*p.x+cycle*3.);
	float h=d+rip;
	vec3 sea=mix(shore,deep,smoothstep(.965,1.48,h));
	sea+=vec3(.05,.055,.054)*sin(12.*p.y+cycle+sin(1.8*p.x+sin(p.y*2.)));
	float w=h-1.027-.023*sin(cycle*2.+p.x+p.y);
	sea+=vec3(.28,.19,.13)*(1.-smoothstep(.006,.012,abs(w)));
	sea+=vec3(.28,.22,.18)*(1.-smoothstep(.003,.009,abs(w-.072)));
	float crest=abs(sin(p.y*8.+cycle*2.)+sin(p.x*2.+cycle*1.3)-1.90);
	sea+=.31*(1.-smoothstep(.03,.11,crest));
	ALBEDO=sea;
}
