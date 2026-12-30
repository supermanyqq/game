shader_type spatial;
render_mode unshaded,cull_disabled;
varying vec2 local;
uniform vec3 glow : source_color;
uniform float cycle;
void vertex(){ local=VERTEX.xy; }
void fragment(){
	float a=atan(local.y,local.x+.0001);
	float r=length(local)*1.85;
	float pattern=.5+.5*cos(r*14.+sin(2.*a+cycle*2.)*2.+cycle*4.);
	float light=smoothstep(.61,1.,r);
	ALBEDO=mix(vec3(.105,.035,.215),glow,r*(.49*pattern+.08)+light*.82)+pow(light,6.)*.5;
}
